-- Payment holiday capitalization
-- Capitalize three months of unpaid interest then resume full original term. Crossings count changes in the sign of monthly cash.
WITH assumptions AS (
    SELECT
        rate_band AS cohort,
        id,
        balance,
        pay,
        amount,
        interest,
        amount*(1+rate/1200)*(1+rate/1200)*(1+rate/1200) AS revised_amount,
        months AS revised_months,
        rate AS revised_rate,
        income AS revised_income,
        expenses AS revised_expenses,
        existing AS revised_existing
    FROM loans
),
payments AS (
    SELECT
        *,
        emi(revised_amount, revised_rate, revised_months) AS revised_pay
    FROM assumptions
),
outcomes AS (
    SELECT
        *,
        revised_income - revised_expenses - revised_existing - revised_pay AS revised_balance,
        revised_pay * revised_months - revised_amount AS revised_interest
    FROM payments
),
summary AS (
    SELECT
        cohort,
        count(*) AS records,
        sum(balance < 0) AS original_deficits,
        sum(revised_balance < 0) AS new_deficits,
        sum(balance >= 0 AND revised_balance < 0) AS entered_deficit,
        sum(balance < 0 AND revised_balance >= 0) AS left_deficit,
        avg(balance) AS original_margin_inr,
        avg(revised_balance) AS revised_margin_inr,
        avg(revised_pay - pay) AS payment_change,
        avg(revised_interest - interest) AS interest_change,
        avg(revised_amount - amount) AS principal_change,
        sum(max(0, -revised_balance)) AS cash_shortfall
    FROM outcomes
    GROUP BY cohort
)
SELECT
    *,
    revised_margin_inr - original_margin_inr AS cash_change,
    1.0 * (new_deficits - original_deficits) / records AS deficit_rate_change
FROM summary
ORDER BY cohort;
