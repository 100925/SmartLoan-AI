-- Existing debt participation
-- Share with a nonzero existing payment by income decile. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        income_decile AS cohort,
        count(*) AS records,
        sum(existing>0) AS with_debt,
        avg(existing>0) AS share_with_debt,
        avg(existing) AS existing_payment,
        avg(old) AS existing_share
    FROM loans
    GROUP BY income_decile
),
comparison AS (
    SELECT
        *,
        lag(share_with_debt) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    share_with_debt - previous_value AS delta
FROM comparison
ORDER BY cohort;
