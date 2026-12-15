-- Combined debt bands
-- Combined debt payments grouped in ten percentage point bands. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        cast(debt*10 as integer)*10 AS cohort,
        count(*) AS records,
        avg(existing) AS existing_average,
        avg(pay) AS new_average,
        sum(existing+pay) AS total_payments,
        avg(balance<0) AS share_negative
    FROM loans
    GROUP BY cast(debt*10 as integer)*10
),
comparison AS (
    SELECT
        *,
        lag(share_negative) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    share_negative - previous_value AS delta
FROM comparison
ORDER BY cohort;
