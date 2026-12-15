-- Payment versus existing EMI
-- Average change from existing payment size to new EMI. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        sum(pay>existing) AS new_larger,
        sum(pay>2*existing) AS new_twice,
        avg(pay-existing) AS mean_difference,
        avg(pay+existing) AS combined_mean
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(mean_difference) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    mean_difference - previous_value AS delta
FROM comparison
ORDER BY cohort;
