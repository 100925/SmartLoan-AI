# SmartLoan AI – Loan Eligibility Prediction (educational simulation)

A B.Tech machine learning mini/major-project prototype. It compares a fictional loan scenario with patterns learned from a synthetic dataset, and calculates repayment estimates in INR. It is **not a real lending, underwriting, eligibility or financial recommendation system**. Do not enter personal information or use results to make decisions about real applicants.

## Features

- Responsive HTML/CSS/JavaScript web application and FastAPI backend.
- Logistic Regression classifier and Random Forest comparison.
- 2,400 reproducible synthetic records, with a stratified 75/25 train/test split.
- Accuracy, balanced accuracy, F1 score and confusion matrices in the metrics API.
- Monthly EMI, total repayment, interest, remaining monthly income and debt-payment ratio.
- CSV export, sample input, server-side validation and interactive API documentation.
- Automated tests and GitHub Actions workflow.

## Run on Windows

Install Python 3.11–3.13 (3.14 may also work if compatible dependency wheels are available). Extract the ZIP. Double-click `run_windows.bat`, or open Command Prompt in the extracted SmartLoan-AI folder and run:

```bat
python -m venv .venv
.venv\Scripts\activate.bat
python -m pip install -r requirements.txt
python app.py
```

Open http://127.0.0.1:8000 . API docs: http://127.0.0.1:8000/docs . Stop with Ctrl+C. No database, API key or cloud account is required. The model is trained during server startup. The first dependency installation requires internet access.

## How it works

```text
HTML form -> POST /api/predict -> Pydantic validation
          -> feature engineering -> Logistic Regression
          -> synthetic score + EMI arithmetic -> result dashboard -> CSV export
```

The generator uses random fictional incomes, expenses, current EMI, principal, tenure and interest rate. It creates labels using an invented affordability formula plus random noise. The model uses the six inputs and two derived ratios. Logistic Regression is the preselected baseline; Random Forest is evaluated for comparison. The train/test split is seeded, and scaling is fitted only on training data. No actual bank records, identity attributes, credit bureau data or protected traits are included. Performance on these labels is not evidence of external validity, calibration, fairness or real-world eligibility. A real-world research project would need an ethically sourced dataset, independent validation and appropriate safeguards. This demo does not persist submitted values; exports are generated in the browser.

EMI = P × r × (1+r)^n / ((1+r)^n − 1), with monthly interest r = annual percentage / 1200. At zero interest, EMI = P/n. Fees and other lender charges are not modeled. Remaining income = monthly income − monthly expenses − existing EMI − new EMI.

## Project structure

```text
SmartLoan-AI/
  app.py                 FastAPI server and validation
  model.py               Feature engineering, training, evaluation, prediction
  generate_data.py       Reproducible synthetic data generator
  data/demo_loans.csv     2,400 fictional records
  static/                Web interface (HTML/CSS/JS)
  tests/test_app.py       API and calculation tests
  .github/workflows/     Continuous integration
  requirements.txt       Runtime dependencies
  requirements-dev.txt   Test dependencies
  run_windows.bat        Local startup helper
  push_to_github.bat     Private repository creation and push helper
```

## API endpoints

| Method | Path | Purpose |
|---|---|---|
| GET | `/` | Web interface |
| GET | `/api/health` | Server status |
| GET | `/api/metrics` | Held-out synthetic model metrics |
| POST | `/api/predict` | Simulate a fictional loan |

Example JSON for `/api/predict`:

```json
{"monthly_income":60000,"monthly_expenses":20000,"existing_emi":5000,"loan_amount":400000,"tenure_months":36,"annual_rate":11}
```

## Run tests

```bat
python -m pip install -r requirements-dev.txt
python -m pytest -q
```

Regenerate the same synthetic dataset with `python generate_data.py`.

## Publish to GitHub

The ZIP does not contain credentials or a Git history. No remote has been created yet. Install Git for Windows and GitHub CLI (in Command Prompt: `winget install --id GitHub.cli -e`). Open a new terminal after installing. Double-click `push_to_github.bat` and authenticate in your browser. The script asks for confirmation, creates a **private** repository called `SmartLoan-AI` under your authenticated account and pushes the first commit. It refuses to overwrite existing repositories. If Git requests your name/email, configure your own identity using `git config --global user.name "Your Name"` and `git config --global user.email "Your GitHub email"` and use the manual steps below if Git has already initialized.

Alternatively, visit https://github.com/new, create a private repository named `SmartLoan-AI` without a README, .gitignore or license, then run the following commands in the project folder (replace `100925` if using another account):

```bat
git init -b main
git add .
git -c commit.gpgsign=false commit -m "Build SmartLoan AI educational loan prediction demo"
git remote add origin https://github.com/100925/SmartLoan-AI.git
git push -u origin main
```

Authenticate through Git Credential Manager if requested. If an existing remote or repository is present, inspect `git remote -v` and `git status` before continuing; do not force-push. If GitHub CLI creation succeeded but the push failed, fix authentication and run `git push -u origin main`.

## Academic presentation outline

Problem: understand loan repayment and demonstrate binary classification. Method: synthetic data generation, preprocessing, feature engineering, supervised learning, evaluation and web deployment. Result: reproducible educational classifier and repayment calculations. Future scope: ethically sourced research data, documented fairness and calibration analysis, improved accessibility and additional financial literacy tools. Limitations: synthetic labels, no real approvals, no lender integration.
