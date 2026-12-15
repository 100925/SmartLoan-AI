-- Outstanding after first year
-- Principal still outstanding after twelve payments or maturity if sooner. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(12,months) AS elapsed,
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
    sum(closing) AS outstanding,
        sum(closing)/sum(amount) AS remaining_fraction,
        sum(closing<0.01) AS fully_paid,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
