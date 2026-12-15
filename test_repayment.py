from random import Random
from unittest import TestCase

from fastapi.testclient import TestClient

from app import app
from repayment import Scenario, compare, paise, schedule


class RepaymentTests(TestCase):
    def setUp(self):
        self.values = dict(loan_amount=1000, tenure_months=3, annual_rate=0)
        self.client = TestClient(app)

    def test_last_payment_clears_rounding(self):
        result = schedule(Scenario(**self.values))
        self.assertEqual([r["payment"] for r in result["rows"]], [33333, 33333, 33334])

    def test_known_interest(self):
        result = schedule(Scenario(loan_amount=1000, tenure_months=1, annual_rate=12))
        self.assertEqual(result["interest"], 1000)
        self.assertEqual(result["repaid"], 101000)

    def test_lump_sum_capped(self):
        response = self.client.post("/api/repayment", json=dict(self.values, lump_sum=5000))
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data["months_saved"], 2)
        self.assertEqual(data["revised"]["extra"], 66667)

    def test_invalid_inputs(self):
        for changes in (dict(lump_sum=10, lump_month=4), dict(extra_monthly=-1),
                        dict(annual_rate=61), dict(tenure_months=0), dict(unknown=1)):
            response = self.client.post("/api/repayment", json=dict(self.values, **changes))
            self.assertEqual(response.status_code, 422)

    def test_balances_reconcile(self):
        rng = Random(27)
        for _ in range(150):
            terms = Scenario(
                loan_amount=rng.uniform(1, 1e8),
                annual_rate=rng.choice([0, 60, 1e-30, rng.random() * 20]),
                tenure_months=rng.randint(1, 360),
                extra_monthly=rng.uniform(0, 100000),
            )
            result = compare(terms)
            self.assertGreaterEqual(result["interest_saved"], 0)
            for plan in (result["baseline"], result["revised"]):
                balance = paise(terms.loan_amount)
                for row in plan["rows"]:
                    self.assertEqual(row["opening"], balance)
                    self.assertEqual(row["payment"], row["principal"] + row["interest"])
                    balance -= row["principal"]
                    self.assertEqual(row["balance"], balance)
                    self.assertGreaterEqual(balance, 0)
                self.assertEqual(balance, 0)
                self.assertEqual(sum(r["payment"] for r in plan["rows"]), plan["repaid"])
