-- Break even income
-- Monthly income required for a zero balance in this simulation. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        size_band AS cohort,
        count(*) AS records,
        avg(expenses+existing+pay) AS required_income,
        avg(max(0,-balance)) AS income_gap,
        max(expenses+existing+pay) AS largest_need,
        sum(expenses+existing+pay) AS aggregate_need
    FROM loans
    GROUP BY size_band
),
comparison AS (
    SELECT
        *,
        lag(required_income) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    required_income - previous_value AS delta
FROM comparison
ORDER BY cohort;
