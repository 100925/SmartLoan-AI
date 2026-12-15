-- Cash buffer in EMI units
-- Remaining monthly cash expressed as additional EMI units. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        amount_decile AS cohort,
        count(*) AS records,
        avg(balance/pay) AS buffer_units,
        sum(balance<=0) AS no_buffer,
        sum(balance>0 and balance<pay) AS below_one,
        sum(balance>=3*pay) AS above_three
    FROM loans
    GROUP BY amount_decile
),
comparison AS (
    SELECT
        *,
        lag(buffer_units) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    buffer_units - previous_value AS delta
FROM comparison
ORDER BY cohort;
