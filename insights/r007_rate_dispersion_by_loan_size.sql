-- Rate dispersion by loan size
-- Principal weighted annual rate by size decile. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        amount_decile AS cohort,
        count(*) AS records,
        min(rate) AS low_rate,
        max(rate) AS high_rate,
        max(rate)-min(rate) AS spread,
        sum(rate*amount)/sum(amount) AS weighted_rate
    FROM loans
    GROUP BY amount_decile
),
comparison AS (
    SELECT
        *,
        lag(weighted_rate) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    weighted_rate - previous_value AS delta
FROM comparison
ORDER BY cohort;
