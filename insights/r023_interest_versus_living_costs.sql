-- Interest versus living costs
-- Interest expressed in months of living expenses excluding zero denominators. Delta compares adjacent groups.
WITH grouped AS (
    SELECT
        months AS cohort,
        count(*) AS records,
        avg(interest/nullif(expenses,0)) AS cost_months,
        sum(interest>expenses*12) AS cost_above_year,
        sum(interest>expenses) AS cost_above_month,
        sum(interest<pay) AS cost_below_pay
    FROM loans
    GROUP BY months
),
comparison AS (
    SELECT
        *,
        lag(cost_months) OVER (ORDER BY cohort) AS previous_value,
        sum(records) OVER () AS population
    FROM grouped
)
SELECT
    *,
    1.0 * records / population AS cohort_share,
    cost_months - previous_value AS delta
FROM comparison
ORDER BY cohort;
