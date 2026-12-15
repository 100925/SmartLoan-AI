-- Term mix by annual rate
-- Amount weighted duration by three percentage point band. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        rate_band AS cohort,
        count(*) AS records,
        sum(months<=24) AS short_terms,
        sum(months between 25 and 60) AS medium_terms,
        sum(months>60) AS long_terms,
        sum(amount*months)/sum(amount) AS weighted_term
    FROM loans
    GROUP BY rate_band
),
comparison AS (
    SELECT
        *,
        lag(weighted_term) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    weighted_term - previous_value AS delta
FROM comparison
ORDER BY cohort;
