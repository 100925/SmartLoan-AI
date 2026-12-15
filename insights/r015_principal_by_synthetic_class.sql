-- Principal by synthetic class
-- Principal split between the two fictional labels. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        label AS cohort,
        count(*) AS records,
        sum(amount) AS principal,
        avg(rate) AS mean_rate,
        avg(months) AS mean_term,
        avg(amount) AS mean_amount
    FROM loans
    GROUP BY label
),
comparison AS (
    SELECT
        *,
        lag(principal) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    principal - previous_value AS delta
FROM comparison
ORDER BY cohort;
