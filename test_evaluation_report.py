import unittest
from evaluation_report import summarize, report


class EvaluationTests(unittest.TestCase):
    def test_rates(self):
        data = summarize([[8, 2], [1, 4]])
        self.assertEqual(data["recall"], .8)
        self.assertEqual(data["precision"], 4 / 6)
        self.assertEqual(data["false_positive_rate"], .2)
        lower, upper = data["accuracy_95_percent_wilson"]
        self.assertLess(lower, .8)
        self.assertGreater(upper, .8)

    def test_missing_class(self):
        self.assertIsNone(summarize([[2, 0], [0, 0]])["recall"])

    def test_invalid_counts(self):
        with self.assertRaises(ValueError):
            summarize([[0, -1], [2, 3]])

    def test_wrong_total(self):
        with self.assertRaises(ValueError):
            report({"metrics": [{"confusion_matrix": [[1, 2], [3, 4]]}], "test_records": 12})
