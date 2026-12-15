-- Dataset overview
-- Check record counts and aggregate cash flows before exploring the other reports.
WITH totals AS (
    SELECT
        count(*) AS records,
        count(DISTINCT months) AS terms,
        min(rate) AS minimum_rate,
        max(rate) AS maximum_rate,
        avg(label) AS positive_share,
        sum(amount) AS principal,
        sum(interest) AS scheduled_interest,
        sum(pay) AS monthly_payments,
        sum(balance < 0) AS deficit_count,
        sum(max(-balance, 0)) AS monthly_shortfall
    FROM loans
)
SELECT
    *,
    principal + scheduled_interest AS total_repayment,
    scheduled_interest / principal AS interest_per_rupee,
    1.0 * deficit_count / records AS deficit_share
FROM totals;
