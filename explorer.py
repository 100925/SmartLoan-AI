"""Local explorer for the SmartLoan synthetic dataset. Run python explorer.py."""
import argparse
import csv
import io
import json
import math
import re
import sqlite3
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent
REPORTS = ROOT / "insights"


def catalogue():
    items = {}
    for file in sorted(REPORTS.glob("*.sql")):
        if not re.fullmatch(r"[a-z0-9_]+", file.stem):
            continue
        heading, note, sql = file.read_text(encoding="utf8").split("\n", 2)
        items[file.stem] = {
            "title": heading.removeprefix("-- "),
            "note": note.removeprefix("-- "),
            "sql": sql,
        }
    return items


def payment(amount, rate, months):
    if rate == 0:
        return amount / months
    monthly = rate / 1200
    return amount * monthly / -math.expm1(-months * math.log1p(monthly))


def connect():
    db = sqlite3.connect(":memory:")
    db.create_function("emi", 3, payment, deterministic=True)
    db.execute("""
        CREATE TABLE sample (
            id INTEGER PRIMARY KEY,
            income REAL NOT NULL CHECK (income > 0),
            expenses REAL NOT NULL CHECK (expenses >= 0),
            existing REAL NOT NULL CHECK (existing >= 0),
            amount REAL NOT NULL CHECK (amount > 0),
            months INTEGER NOT NULL CHECK (months BETWEEN 1 AND 360),
            rate REAL NOT NULL CHECK (rate BETWEEN 0 AND 60),
            label INTEGER NOT NULL CHECK (label IN (0, 1))
        )
    """)
    with (ROOT / "data" / "demo_loans.csv").open(encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        for i, row in enumerate(reader, 1):
            numbers = [
                float(row[key]) for key in (
                    "monthly_income", "monthly_expenses", "existing_emi",
                    "loan_amount", "tenure_months", "annual_rate", "demo_approval"
                )
            ]
            if not all(map(math.isfinite, numbers)) or not numbers[4].is_integer():
                raise ValueError(f"Invalid synthetic record {i}")
            db.execute("INSERT INTO sample VALUES (?,?,?,?,?,?,?,?)", (i, *numbers))
    db.executescript("""
        CREATE TABLE loans AS
        WITH base AS (
            SELECT *,
                   emi(amount, rate, months) AS pay,
                   income - expenses - existing AS free,
                   expenses / income AS spend,
                   existing / income AS old,
                   amount / income AS multiple,
                   CAST(income / 25000 AS INTEGER) * 25000 AS income_band,
                   CAST(amount / 250000 AS INTEGER) * 250000 AS size_band,
                   CAST(rate / 3 AS INTEGER) * 3 AS rate_band
            FROM sample
        )
        SELECT *,
               pay * months - amount AS interest,
               (existing + pay) / income AS debt,
               free - pay AS balance,
               (free - pay) / income AS margin,
               pay / income AS load,
               NTILE(10) OVER (ORDER BY income, id) AS income_decile,
               NTILE(10) OVER (ORDER BY amount, id) AS amount_decile
        FROM base;
        CREATE INDEX term_idx ON loans(months);
        CREATE INDEX income_idx ON loans(income);
        PRAGMA query_only=ON;
    """)
    return db


def add_scores(db):
    """Mirror the project's stratified split, retaining only held-out rows."""
    from model import features, train
    import pandas as pd
    from sklearn.model_selection import train_test_split

    frame = pd.read_csv(ROOT / "data" / "demo_loans.csv")
    _, test = train_test_split(
        frame, test_size=0.25, random_state=42, stratify=frame.demo_approval
    )
    estimator, metrics = train()
    probabilities = estimator.predict_proba(features(test))[:, 1]
    if len(test) != metrics["test_records"]:
        raise ValueError("The project split has changed")
    db.execute("PRAGMA query_only=OFF")
    try:
        db.execute("CREATE TABLE predictions (id INTEGER PRIMARY KEY, score REAL)")
        db.executemany(
            "INSERT INTO predictions VALUES (?,?)",
            [(int(index) + 1, float(score)) for index, score in zip(test.index, probabilities)],
        )
        db.execute("""
            CREATE VIEW evaluation AS
            SELECT loans.*, predictions.score
            FROM loans JOIN predictions USING (id)
        """)
        db.commit()
    finally:
        db.execute("PRAGMA query_only=ON")


def execute(db, item):
    if "FROM evaluation" in item["sql"] or "JOIN evaluation" in item["sql"]:
        if not db.execute("SELECT 1 FROM sqlite_master WHERE name='evaluation'").fetchone():
            add_scores(db)
    cursor = db.execute(item["sql"])
    names = [col[0] for col in cursor.description]
    rows = cursor.fetchmany(10001)
    if len(rows) > 10000:
        raise ValueError("Report exceeds the local display limit")
    return {"columns": names, "rows": rows}


def as_csv(result):
    buffer = io.StringIO(newline="")
    writer = csv.writer(buffer)
    writer.writerow(result["columns"])
    writer.writerows(result["rows"])
    return buffer.getvalue().encode("utf-8-sig")


class Handler(BaseHTTPRequestHandler):
    def reply(self, data, mime):
        self.send_response(200)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = urlsplit(self.path).path
        if path == "/":
            self.reply((ROOT / "explorer.html").read_bytes(), "text/html; charset=utf-8")
            return
        items = catalogue()
        if path == "/catalog":
            self.reply(json.dumps(items).encode(), "application/json")
            return
        match = re.fullmatch(r"/report/([a-z0-9_]+)\.(json|csv)", path)
        if not match or match[1] not in items:
            self.send_error(404)
            return
        db = connect()
        try:
            result = execute(db, items[match[1]])
            if match[2] == "csv":
                self.send_header_download(result, match[1])
            else:
                self.reply(json.dumps(result, allow_nan=False).encode(), "application/json")
        except (ValueError, sqlite3.Error):
            self.send_error(500, "Check the query with python explorer.py --check")
        finally:
            db.close()

    def send_header_download(self, result, key):
        data = as_csv(result)
        self.send_response(200)
        self.send_header("Content-Type", "text/csv; charset=utf-8")
        self.send_header("Content-Disposition", f'attachment; filename="{key}.csv"')
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def check():
    db = connect()
    try:
        items = catalogue()
        for key, item in items.items():
            result = execute(db, item)
            json.dumps(result, allow_nan=False)
            if not result["rows"] or len(set(result["columns"])) != len(result["columns"]):
                raise ValueError(f"Check report {key}")
            if not as_csv(result):
                raise ValueError(f"Empty CSV for {key}")
        print(f"Checked {len(items)} reports")
    finally:
        db.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--port", type=int, default=8060)
    options = parser.parse_args()
    if options.check:
        check()
    else:
        with ThreadingHTTPServer(("127.0.0.1", options.port), Handler) as server:
            address = f"http://127.0.0.1:{server.server_port}/"
            print(address)
            webbrowser.open(address)
            try:
                server.serve_forever()
            except KeyboardInterrupt:
                pass
