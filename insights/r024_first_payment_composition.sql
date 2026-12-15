-- First payment composition
-- First month interest as a share of the scheduled payment. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        rate_band AS cohort,
        count(*) AS records,
        sum(amount*rate/1200) AS first_interest,
        sum(pay-amount*rate/1200) AS first_principal,
        sum(amount*rate/1200)/sum(pay) AS interest_share,
        sum(amount*rate/1200>pay/2) AS mostly_interest
    FROM loans
    GROUP BY rate_band
),
comparison AS (
    SELECT
        *,
        lag(interest_share) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    interest_share - previous_value AS delta
FROM comparison
ORDER BY cohort;
