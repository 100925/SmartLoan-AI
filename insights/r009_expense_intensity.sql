-- Expense intensity
-- Mean individual expense share versus pooled share by INR 25000 income band. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        income_band AS cohort,
        count(*) AS records,
        avg(spend) AS expense_ratio,
        sum(expenses)/sum(income) AS aggregate_ratio,
        sum(spend>0.5) AS above_half,
        sum(expenses) AS expense_total
    FROM loans
    GROUP BY income_band
),
comparison AS (
    SELECT
        *,
        lag(expense_ratio) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    expense_ratio - previous_value AS delta
FROM comparison
ORDER BY cohort;
