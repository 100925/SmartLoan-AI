-- Payment coverage by rate
-- Available cash divided by the new monthly payment. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        rate_band AS cohort,
        count(*) AS records,
        sum(free>=pay) AS covered,
        avg(free/pay) AS mean_cover,
        sum(free<pay/2) AS below_half,
        sum(free>=2*pay) AS double_cover
    FROM loans
    GROUP BY rate_band
),
comparison AS (
    SELECT
        *,
        lag(mean_cover) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    mean_cover - previous_value AS delta
FROM comparison
ORDER BY cohort;
