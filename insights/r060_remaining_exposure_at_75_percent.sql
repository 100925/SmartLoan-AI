-- Remaining exposure at 75 percent
-- Outstanding principal relative to annual gross income after three quarters. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        cast((months*3+3)/4 as integer) AS elapsed,
        label AS cohort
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
    sum(closing)/sum(12*income) AS exposure,
        sum(closing>income*3) AS over_three_months,
        avg(closing) AS mean_outstanding,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
