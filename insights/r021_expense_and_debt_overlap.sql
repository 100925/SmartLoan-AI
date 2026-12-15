-- Expense and debt overlap
-- Combined payment burden within twenty point expense bands. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        cast(spend*5 as integer)*20 AS cohort,
        count(*) AS records,
        sum(debt>0.4) AS high_debt,
        sum(margin<0) AS negative_margin,
        avg(debt) AS mean_debt,
        max(debt) AS peak_debt
    FROM loans
    GROUP BY cast(spend*5 as integer)*20
),
comparison AS (
    SELECT
        *,
        lag(mean_debt) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    mean_debt - previous_value AS delta
FROM comparison
ORDER BY cohort;
