-- Annual payment commitments
-- First year commitments assuming unchanged existing payments. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        income_decile AS cohort,
        count(*) AS records,
        sum(pay*min(12,months)) AS new_year,
        sum(existing*12) AS existing_year,
        sum(income*12) AS year_income,
        sum(pay*min(12,months)+existing*12)/sum(income*12) AS commitment
    FROM loans
    GROUP BY income_decile
),
comparison AS (
    SELECT
        *,
        lag(commitment) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    commitment - previous_value AS delta
FROM comparison
ORDER BY cohort;
