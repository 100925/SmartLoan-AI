"""Build a portable ZIP of synthetic reports for offline review."""
import argparse
import hashlib
import io
import json
import os
import tempfile
import zipfile
from contextlib import closing
from datetime import datetime, timezone
from html import escape
from pathlib import Path

from explorer import ROOT, as_csv, catalogue, connect, execute


def select(items, filters):
    if not filters:
        return items
    matches = {}
    for word in filters:
        found = {
            key: item for key, item in items.items()
            if word.casefold() in (key + " " + item["title"]).casefold()
        }
        if not found:
            raise ValueError(f"No report matches {word}")
        matches.update(found)
    return dict(sorted(matches.items()))


def format_value(value):
    if value is None:
        return '<span aria-label="undefined">—</span>'
    if isinstance(value, float):
        return f"{value:,.6f}".rstrip("0").rstrip(".")
    return escape(str(value))


def render_table(result):
    output = io.StringIO()
    output.write("<div><table><thead><tr>")
    for field in result["columns"]:
        label = escape(field.replace("_", " "))
        output.write(f'<th scope="col">{label}</th>')
    output.write("</tr></thead><tbody>")
    for row in result["rows"]:
        output.write("<tr>")
        for value in row:
            output.write(f"<td>{format_value(value)}</td>")
        output.write("</tr>")
    output.write("</tbody></table></div>")
    return output.getvalue()


def html_report(output, items, results):
    output.write("""<!doctype html>
<html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>SmartLoan | Offline review</title>
<style>
body{margin:4%;font:16px/1.6 system-ui;color:#173e32}
section{border-top:1px solid #bad1cc;padding:24px 0}
div{overflow:auto}
table{border-collapse:collapse;white-space:nowrap}
td,th{padding:6px 12px;text-align:right;border-bottom:1px solid #dbece7}
th{background:#ecf6f2}
a{color:#05665c}
nav{columns:2}
pre{white-space:pre-wrap}
@media print{section{break-before:page}div{overflow:visible}table{white-space:normal}}
@media(max-width:650px){nav{columns:1}}
</style>
<h1 id="top">SmartLoan | Offline review</h1>
<p>Synthetic records only. Amounts in INR. Undefined values appear as dashes.
Band labels are lower bounds. Ratios are decimal fractions.
CSV exports retain full numeric precision.</p><nav><ol>""")
    for key, item in items.items():
        title = escape(item["title"])
        output.write(f'<li><a href="#{key}">{title}</a></li>')
    output.write("</ol></nav>")
    for key, item in items.items():
        output.write(f'<section id="{key}">')
        output.write("<h2>" + escape(item["title"]) + "</h2>")
        output.write("<p>" + escape(item["note"]) + "</p>")
        output.write(render_table(results[key]))
        output.write(f'<p><a href="csv/{key}.csv">Open CSV</a></p>')
        output.write("<details><summary>Query</summary><pre>")
        output.write(escape(item["sql"]))
        output.write("</pre></details>")
        output.write('<a href="#top">Return to contents</a></section>')
    output.write("</html>")


def build(file, items):
    digest = hashlib.sha256((ROOT / "data" / "demo_loans.csv").read_bytes())
    manifest = {
        "format": 1,
        "synthetic": True,
        "created": datetime.now(timezone.utc).isoformat(),
        "dataset_sha256": digest.hexdigest(),
        "entries": {},
    }
    with closing(connect()) as db:
        results = {name: execute(db, item) for name, item in items.items()}
    with zipfile.ZipFile(file, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        def add(name, data):
            manifest["entries"][name] = hashlib.sha256(data).hexdigest()
            archive.writestr(name, data)

        for key, result in results.items():
            add(f"csv/{key}.csv", as_csv(result))
            add(f"sql/{key}.sql", items[key]["sql"].encode("utf8"))
        page = io.StringIO()
        html_report(page, items, results)
        add("index.html", page.getvalue().encode("utf8"))
        archive.writestr("manifest.json", json.dumps(manifest, indent=2))


def verify(path):
    with zipfile.ZipFile(path) as archive:
        entries = archive.infolist()
        if sum(entry.file_size for entry in entries) > 100_000_000:
            raise ValueError("Unexpected uncompressed size")
        names = [entry.filename for entry in entries]
        if len(names) != len(set(names)):
            raise ValueError("Duplicate archive paths")
        manifest = json.loads(archive.read("manifest.json"))
        if manifest["format"] != 1 or manifest["synthetic"] is not True:
            raise ValueError("Unexpected manifest")
        if set(names) != set(manifest["entries"]) | {"manifest.json"}:
            raise ValueError("Archive inventory differs from manifest")
        for key, expected in manifest["entries"].items():
            actual = hashlib.sha256(archive.read(key)).hexdigest()
            if actual != expected:
                raise ValueError(f"Checksum mismatch for {key}")
        return len(names)


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--match", action="append", default=[])
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    if args.verify:
        print(verify(args.output), "entries verified")
        return
    if args.output.suffix.lower() != ".zip":
        parser.error("Choose a ZIP file")
    if args.output.exists():
        parser.error("Choose a new filename")
    chosen = select(catalogue(), args.match)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as folder:
        temp = Path(folder) / "report.zip"
        build(temp, chosen)
        verify(temp)
        os.link(temp, args.output)
    print(len(chosen), "reports written to", args.output)


if __name__ == "__main__":
    run()
