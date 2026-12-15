-- Early balance reduction
-- Estimate remaining EMI after an INR 10000 principal payment in month nine. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(9,months) AS elapsed,
        rate_band AS cohort
    FROM loans
),
balances AS (
    SELECT
        *,
        CASE
            WHEN elapsed >= months THEN 0
            WHEN rate = 0 THEN amount * (months - elapsed) / months
            ELSE pay / emi(1, rate, months - elapsed)
        END AS closing
    FROM checkpoints
),
flows AS (
    SELECT
        *,
        amount - closing AS principal_paid,
        pay * elapsed - amount + closing AS paid_interest
    FROM balances
)
SELECT
    cohort,
    count(*) AS records,
    sum(min(10000,closing)) AS applied,
        sum(months>elapsed) AS eligible,
        sum(emi(max(0,closing-10000),rate,max(1,months-elapsed))) AS recast_payment,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
