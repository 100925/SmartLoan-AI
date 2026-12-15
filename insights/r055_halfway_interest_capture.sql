-- Halfway interest capture
-- Share of total interest already paid by the midpoint. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        cast((months+1)/2 as integer) AS elapsed,
        months AS cohort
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
    sum(paid_interest)/nullif(sum(interest),0) AS interest_capture,
        sum(interest-paid_interest) AS interest_remaining,
        sum(closing) AS principal_remaining,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
