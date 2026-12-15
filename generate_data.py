"""Generate reproducible fictional records for an educational ML demonstration."""
from pathlib import Path
import numpy as np
import pandas as pd


def generate(path=Path(__file__).parent / 'data' / 'demo_loans.csv', n=2400):
    rng = np.random.default_rng(42)
    income = rng.integers(15000, 180001, n)
    expenses = np.round(income * rng.uniform(.18, .72, n)).astype(int)
    existing_emi = np.round(income * rng.uniform(0, .25, n)).astype(int)
    loan = rng.integers(25000, 1800001, n)
    months = rng.choice([12, 24, 36, 48, 60, 84], n)
    interest = np.round(rng.uniform(8, 19, n), 2)
    r = interest / 1200
    payment = loan * r / (1 - (1 + r) ** -months)
    # Fictional rule plus noise, not an actual lender policy.
    ratio = (existing_emi + payment) / income
    remaining = (income - expenses - existing_emi - payment) / income
    score = 3.0 - 5.5 * ratio + 3 * remaining + rng.normal(0, .9, n)
    label = (score > 0).astype(int)
    df = pd.DataFrame(dict(monthly_income=income, monthly_expenses=expenses,
        existing_emi=existing_emi, loan_amount=loan, tenure_months=months,
        annual_rate=interest, demo_approval=label))
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(path, index=False)
    return df


if __name__ == '__main__':
    print(f'Generated {len(generate())} fictional loan records.')
