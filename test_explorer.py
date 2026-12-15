import csv
import io
import json
import tempfile
import unittest
from contextlib import closing
from pathlib import Path
from sqlite3 import OperationalError

import explorer
import snapshot


class ExplorerTests(unittest.TestCase):
    def test_zero_interest(self):
        self.assertEqual(explorer.payment(1200, 0, 12), 100)

    def test_monthly_rate(self):
        self.assertAlmostEqual(explorer.payment(1000, 12, 1), 1010)

    def test_read_only(self):
        with closing(explorer.connect()) as db:
            with self.assertRaises(OperationalError):
                db.execute("DELETE FROM loans")

    def test_original_cash_identities(self):
        with closing(explorer.connect()) as db:
            count = db.execute("""
                SELECT count(*) FROM loans
                WHERE abs(income - expenses - existing - pay - balance) > 0.00001
                   OR abs(margin + spend + debt - 1) > 0.00001
                   OR interest < -0.00001
            """).fetchone()[0]
            self.assertEqual(count, 0)

    def test_overview(self):
        with closing(explorer.connect()) as db:
            data = explorer.execute(db, explorer.catalogue()["overview"])
            count = db.execute("SELECT count(*) FROM sample").fetchone()[0]
            self.assertEqual(data["rows"][0][0], count)

    def test_csv_escaping(self):
        result = {"columns": ["one", "two"], "rows": [("a,b", 2)]}
        output = explorer.as_csv(result).decode("utf-8-sig")
        rows = list(csv.reader(io.StringIO(output)))
        self.assertEqual(rows[1], ["a,b", "2"])

    def test_report_invariants(self):
        with closing(explorer.connect()) as db:
            total = db.execute("SELECT count(*) FROM loans").fetchone()[0]
            for key, item in explorer.catalogue().items():
                with self.subTest(key=key):
                    data = explorer.execute(db, item)
                    rows = [dict(zip(data["columns"], row)) for row in data["rows"]]
                    self.assertTrue(rows)
                    if "records" in rows[0] and "tp" not in rows[0]:
                        self.assertEqual(sum(row["records"] for row in rows), total)
                    for row in rows:
                        if "entered_deficit" in row:
                            self.assertEqual(
                                row["original_deficits"] + row["entered_deficit"],
                                row["new_deficits"] + row["left_deficit"],
                            )
                        if "tp" in row:
                            actual = sum(row[key] for key in ["tp", "fp", "tn", "fn"])
                            self.assertEqual(actual, row.get("records", row.get("evaluated")))
                        if "q1" in row:
                            self.assertLessEqual(row["q1"], row["median"])
                            self.assertLessEqual(row["median"], row["q3"])


class SnapshotTests(unittest.TestCase):
    def test_median(self):
        result = snapshot.describe([None, 4, 1, 2, 3])
        self.assertEqual(result["median"], 2.5)
        self.assertEqual(result["missing"], 1)

    def test_csv_formula(self):
        self.assertTrue(snapshot.safe_cell("=1+1").startswith("'"))
        self.assertEqual(snapshot.safe_cell(-1), -1)

    def test_new_output(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "sample.json"
            snapshot.write_new(path, lambda out: json.dump({"a": 1}, out))
            with self.assertRaises(FileExistsError):
                snapshot.write_new(path, lambda out: out.write("changed"))
            self.assertEqual(json.loads(path.read_text()), {"a": 1})

    def test_identical(self):
        data = snapshot.capture("overview")
        self.assertEqual(list(snapshot.changes(data, data, 0)), [])
