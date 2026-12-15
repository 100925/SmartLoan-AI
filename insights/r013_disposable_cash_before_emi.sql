-- Disposable cash before EMI
-- Monthly cash after living costs and existing payments. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        income_decile AS cohort,
        count(*) AS records,
        avg(free) AS average_free,
        sum(free<0) AS negative_free,
        sum(free)/sum(income) AS free_fraction,
        min(free) AS smallest_free
    FROM loans
    GROUP BY income_decile
),
comparison AS (
    SELECT
        *,
        lag(average_free) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    average_free - previous_value AS delta
FROM comparison
ORDER BY cohort;
