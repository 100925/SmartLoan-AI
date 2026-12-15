-- Monthly deficit distribution
-- Frequency of negative balances and total shortfall. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        income_band AS cohort,
        count(*) AS records,
        sum(balance<0) AS deficits,
        avg(balance<0) AS deficit_rate,
        sum(max(-balance,0)) AS monthly_gap,
        max(-balance) AS deepest_gap
    FROM loans
    GROUP BY income_band
),
comparison AS (
    SELECT
        *,
        lag(deficit_rate) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    deficit_rate - previous_value AS delta
FROM comparison
ORDER BY cohort;
