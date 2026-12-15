-- New payment burden
-- Average share of income consumed by the simulated EMI. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        size_band AS cohort,
        count(*) AS records,
        avg(pay) AS average_payment,
        avg(load) AS payment_fraction,
        sum(load>0.25) AS over_quarter,
        sum(pay) AS payments_total
    FROM loans
    GROUP BY size_band
),
comparison AS (
    SELECT
        *,
        lag(payment_fraction) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    payment_fraction - previous_value AS delta
FROM comparison
ORDER BY cohort;
