import tempfile
import unittest
from pathlib import Path
from dataset_checks import validate, BOUNDS


class DatasetTests(unittest.TestCase):
    def check_rows(self, last):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "sample.csv"
            lines = [",".join(BOUNDS)]
            lines.extend(f"{income},0,0,500,12,0,{income % 2}" for income in range(1, 6))
            lines.append(last)
            path.write_text("\n".join(lines), encoding="utf-8")
            return validate(path)

    def test_duplicate(self):
        self.assertEqual(self.check_rows("1,0,0,500,12,0,1")["duplicates"], 1)

    def test_invalid(self):
        for row in ("1,0,0,500,12,0,0", "nan,0,0,500,12,0,1",
                    "6,0,0,500,1.5,0,1", "6,0,0,500,12,0,2", "6,0"):
            with self.subTest(row=row), self.assertRaises(ValueError):
                self.check_rows(row)
