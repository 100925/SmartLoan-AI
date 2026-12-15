-- Principal concentration
-- Aggregate principal in INR 250000 bands. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        size_band AS cohort,
        count(*) AS records,
        sum(amount) AS total_amount,
        avg(amount) AS average_ticket,
        max(amount) AS largest_ticket,
        min(amount) AS smallest_ticket
    FROM loans
    GROUP BY size_band
),
comparison AS (
    SELECT
        *,
        lag(total_amount) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    total_amount - previous_value AS delta
FROM comparison
ORDER BY cohort;
