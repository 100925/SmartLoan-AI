-- Positive margin depth
-- Counts exceeding nested remaining income thresholds. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        sum(margin>0) AS above_zero,
        sum(margin>0.1) AS above_tenth,
        sum(margin>0.25) AS above_quarter,
        avg(margin) AS mean_margin
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(above_quarter) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    above_quarter - previous_value AS delta
FROM comparison
ORDER BY cohort;
