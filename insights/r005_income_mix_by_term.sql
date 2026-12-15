-- Income mix by term
-- Average monthly income for each original term. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        avg(income) AS mean_income,
        min(income) AS lowest_income,
        max(income) AS highest_income,
        max(income)-min(income) AS income_spread
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(mean_income) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    mean_income - previous_value AS delta
FROM comparison
ORDER BY cohort;
