"""Loan arithmetic and a model trained only on simulated records."""
from pathlib import Path
import math
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, balanced_accuracy_score, confusion_matrix, f1_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

ROOT = Path(__file__).resolve().parent
FIELDS = ['monthly_income', 'monthly_expenses', 'existing_emi', 'loan_amount', 'tenure_months', 'annual_rate']


def emi(amount, annual_rate, months):
    rate = annual_rate / 1200
    return amount / months if rate == 0 else amount * rate / -math.expm1(-months * math.log1p(rate))


def features(frame):
    x = frame[FIELDS].copy()
    rate = x.annual_rate / 1200
    # Vectorized calculation with a safe zero-interest branch.
    safe_rate = rate.where(rate != 0, 1)
    payment = (x.loan_amount * safe_rate / (-np.expm1(-x.tenure_months * np.log1p(safe_rate)))).where(rate != 0, x.loan_amount / x.tenure_months)
    x['debt_ratio'] = (x.existing_emi + payment) / x.monthly_income
    x['remaining_ratio'] = (x.monthly_income - x.monthly_expenses - x.existing_emi - payment) / x.monthly_income
    return x


def train():
    from dataset_checks import validate
    validate(ROOT / 'data' / 'demo_loans.csv')
    data = pd.read_csv(ROOT / 'data' / 'demo_loans.csv')
    x = features(data)
    y = data.demo_approval
    x_train, x_test, y_train, y_test = train_test_split(x, y, test_size=.25, random_state=42, stratify=y)
    estimators = {
        'Logistic Regression': make_pipeline(StandardScaler(), LogisticRegression(max_iter=1000, random_state=42)),
        'Random Forest': RandomForestClassifier(n_estimators=120, max_depth=7, min_samples_leaf=8, random_state=42),
    }
    metrics = []
    for name, estimator in estimators.items():
        estimator.fit(x_train, y_train)
        pred = estimator.predict(x_test)
        metrics.append(dict(model=name, accuracy=round(float(accuracy_score(y_test, pred)), 4),
            balanced_accuracy=round(float(balanced_accuracy_score(y_test, pred)), 4),
            f1=round(float(f1_score(y_test, pred)), 4), confusion_matrix=confusion_matrix(y_test, pred, labels=[0,1]).tolist()))
    # Use a preselected interpretable baseline; held-out data is for evaluation only.
    return estimators['Logistic Regression'], dict(records=len(data), train_records=len(x_train), test_records=len(x_test), active_model='Logistic Regression', metrics=metrics, synthetic=True)


def predict(model, values):
    payment = emi(values['loan_amount'], values['annual_rate'], values['tenure_months'])
    remaining = values['monthly_income'] - values['monthly_expenses'] - values['existing_emi'] - payment
    debt_ratio = (values['existing_emi'] + payment) / values['monthly_income']
    probability = float(model.predict_proba(features(pd.DataFrame([values])))[0, 1])
    return dict(demo_label='Matches simulated approval pattern' if probability >= .5 else 'Does not match simulated approval pattern',
        demo_score=round(probability * 100, 1), monthly_emi=round(payment, 2),
        total_repayment=round(payment * values['tenure_months'], 2),
        total_interest=round(max(0, payment * values['tenure_months'] - values['loan_amount']), 2),
        remaining_monthly=round(remaining, 2), debt_ratio=round(debt_ratio * 100, 1),
        notice='Educational simulation only. Not a real eligibility decision, lending recommendation or approval probability.')
