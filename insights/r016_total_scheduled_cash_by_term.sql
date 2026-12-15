-- Total scheduled cash by term
-- Contractual cash flows assuming all loans start together. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        sum(pay*months) AS cash_total,
        sum(pay*min(months,12)) AS annualized_flow,
        sum(interest)/sum(amount) AS cost_per_rupee,
        sum(interest) AS interest_paid
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(cash_total) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    cash_total - previous_value AS delta
FROM comparison
ORDER BY cohort;
