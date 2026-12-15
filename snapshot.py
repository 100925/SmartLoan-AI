"""Export and compare local SmartLoan report snapshots without changing training data."""
import argparse
import csv
import hashlib
import json
import math
import os
import tempfile
from contextlib import closing
from datetime import datetime, timezone
from pathlib import Path

from explorer import ROOT, catalogue, connect, execute


def checksum(data):
    return hashlib.sha256(data).hexdigest()


def digest(path):
    with path.open("rb") as source:
        hasher = hashlib.sha256()
        for block in iter(lambda: source.read(65536), b""):
            hasher.update(block)
        return hasher.hexdigest()


def describe(values):
    missing = sum(value is None for value in values)
    numbers = [
        float(value) for value in values
        if isinstance(value, (int, float)) and math.isfinite(value)
    ]
    result = {
        "missing": missing,
        "numeric": len(numbers),
        "distinct": len(set(values)),
    }
    if not numbers:
        return result
    numbers.sort()
    mid = len(numbers) // 2
    if len(numbers) % 2:
        median = numbers[mid]
    else:
        median = (numbers[mid - 1] + numbers[mid]) / 2
    result.update(
        minimum=numbers[0],
        maximum=numbers[-1],
        mean=math.fsum(numbers) / len(numbers),
        median=median,
    )
    return result


def summarize(item, result):
    columns = result["columns"]
    rows = result["rows"]
    encoded = json.dumps(
        result, ensure_ascii=False, allow_nan=False, separators=(",", ":")
    ).encode("utf8")
    return {
        "title": item["title"],
        "query_hash": checksum(item["sql"].encode("utf8")),
        "result_hash": checksum(encoded),
        "row_count": len(rows),
        "columns": {
            name: describe([row[index] for row in rows])
            for index, name in enumerate(columns)
        },
    }


def capture(pattern):
    items = catalogue()
    chosen = {
        key: item for key, item in items.items()
        if pattern.casefold() in (key + " " + item["title"]).casefold()
    }
    if not chosen:
        raise ValueError("No matching reports")
    data = ROOT / "data" / "demo_loans.csv"
    before = digest(data)
    reports = {}
    with closing(connect()) as db:
        for key, item in chosen.items():
            reports[key] = summarize(item, execute(db, item))
    if before != digest(data):
        raise RuntimeError("The dataset changed during export. Repeat the export.")
    return {
        "format": 1,
        "created": datetime.now(timezone.utc).isoformat(),
        "data_hash": before,
        "model_hash": digest(ROOT / "model.py"),
        "filter": pattern,
        "reports": reports,
    }


def load(path):
    with path.open(encoding="utf8") as source:
        value = json.load(source)
    if not isinstance(value, dict) or value.get("format") != 1:
        raise ValueError("Unsupported snapshot format")
    if not isinstance(value.get("reports"), dict):
        raise ValueError("Expected a report mapping")
    for name, item in value["reports"].items():
        if not isinstance(item, dict):
            raise ValueError(f"Malformed report {name}")
        needed = {"columns", "row_count", "query_hash", "result_hash"}
        if not needed.issubset(item):
            raise ValueError(f"Missing snapshot fields in {name}")
    return value


def changes(old, new, tolerance):
    previous = old["reports"]
    current = new["reports"]
    for key in sorted(set(previous) | set(current)):
        if key not in previous:
            yield key, "report added", "", "", ""
            continue
        if key not in current:
            yield key, "report removed", "", "", ""
            continue
        left = previous[key]
        right = current[key]
        for field in ("query_hash", "row_count", "result_hash"):
            if left[field] != right[field]:
                yield key, field, "", left[field], right[field]
        a = left["columns"]
        b = right["columns"]
        for column in sorted(set(a) | set(b)):
            if column not in a:
                yield key, "column added", column, "", ""
                continue
            if column not in b:
                yield key, "column removed", column, "", ""
                continue
            for stat in sorted(set(a[column]) | set(b[column])):
                x = a[column].get(stat)
                y = b[column].get(stat)
                if x == y:
                    continue
                if x is not None and y is not None:
                    if math.isclose(x, y, rel_tol=0, abs_tol=tolerance):
                        continue
                yield key, stat, column, x, y


def write_new(path, callback):
    if path.exists():
        raise FileExistsError(f"Choose a new output file. {path} exists.")
    with tempfile.NamedTemporaryFile(
        mode="w", encoding="utf8", newline="", delete=False, dir=path.parent
    ) as temp:
        temporary = Path(temp.name)
        try:
            callback(temp)
            temp.flush()
            os.fsync(temp.fileno())
        except BaseException:
            temp.close()
            temporary.unlink(missing_ok=True)
            raise
    try:
        os.link(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)


def safe_cell(value):
    if isinstance(value, str) and value.lstrip().startswith(("=", "+", "-", "@")):
        return "'" + value
    return value


def export_changes(handle, rows):
    out = csv.writer(handle)
    out.writerow(["report", "change", "column", "before", "after"])
    for row in rows:
        out.writerow([safe_cell(value) for value in row])


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    save = commands.add_parser("save", help="Create a new JSON snapshot")
    save.add_argument("output", type=Path)
    save.add_argument("--match", default="")
    compare = commands.add_parser("compare", help="Compare existing snapshots")
    compare.add_argument("before", type=Path)
    compare.add_argument("after", type=Path)
    compare.add_argument("--csv", type=Path)
    compare.add_argument("--tolerance", type=float, default=1e-8)
    args = parser.parse_args()
    if args.command == "save":
        snapshot = capture(args.match)
        write_new(args.output, lambda out: json.dump(snapshot, out, indent=2, allow_nan=False))
        print(len(snapshot["reports"]), "reports saved to", args.output)
        return
    if not math.isfinite(args.tolerance) or args.tolerance < 0:
        parser.error("Tolerance must be finite and nonnegative")
    old = load(args.before)
    new = load(args.after)
    for key in ("data_hash", "model_hash", "filter"):
        if old.get(key) != new.get(key):
            print("Changed input:", key)
    rows = list(changes(old, new, args.tolerance))
    if args.csv:
        write_new(args.csv, lambda out: export_changes(out, rows))
    else:
        for row in rows:
            print(*row, sep=" | ")
    print(len(rows), "differences, including exact hash changes")


if __name__ == "__main__":
    run()
