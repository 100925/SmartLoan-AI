-- Income multiples
-- Requested amount expressed in months of gross income. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        avg(multiple) AS average_multiple,
        sum(multiple>12) AS over_one_year,
        sum(multiple>24) AS over_two_years,
        max(multiple) AS largest_multiple
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(average_multiple) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    average_multiple - previous_value AS delta
FROM comparison
ORDER BY cohort;
