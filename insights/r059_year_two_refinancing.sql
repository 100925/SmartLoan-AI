-- Year two refinancing
-- Refinance the remaining term at a one point rate reduction without fees. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(months,24) AS elapsed,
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
    sum(months>elapsed) AS remaining_loans,
        sum((months-elapsed)*pay) AS old_cash,
        sum(emi(closing,max(rate-1,0),max(months-elapsed,1))*(months-elapsed)) AS new_cash,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
