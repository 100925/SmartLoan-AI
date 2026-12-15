-- Income dependence of costs
-- Aggregate monthly income allocation by fictional label. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        label AS cohort,
        count(*) AS records,
        sum(expenses)/sum(income) AS pooled_spend,
        sum(existing)/sum(income) AS pooled_old,
        sum(pay)/sum(income) AS pooled_new,
        sum(balance)/sum(income) AS pooled_margin
    FROM loans
    GROUP BY label
),
comparison AS (
    SELECT
        *,
        lag(pooled_margin) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    pooled_margin - previous_value AS delta
FROM comparison
ORDER BY cohort;
