-- Five year residual
-- Measure the duration and size of commitments beyond five years. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(60,months) AS elapsed,
        size_band AS cohort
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
    avg(months>60) AS active_share,
        sum(pay*(months-elapsed)) AS future_payments,
        sum(months-elapsed) AS remaining_months,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
