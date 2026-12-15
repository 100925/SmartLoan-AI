-- Interest share of repayment
-- Interest as a fraction of total scheduled payments. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        rate_band AS cohort,
        count(*) AS records,
        sum(interest) AS interest_total,
        sum(amount+interest) AS repaid_total,
        sum(interest)/sum(amount+interest) AS interest_fraction,
        sum(rate=0) AS zero_rate_count
    FROM loans
    GROUP BY rate_band
),
comparison AS (
    SELECT
        *,
        lag(interest_fraction) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    interest_fraction - previous_value AS delta
FROM comparison
ORDER BY cohort;
