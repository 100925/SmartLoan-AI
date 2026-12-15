-- Last instalment split
-- Final EMI principal component and final interest for each original term. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        months-1 AS elapsed,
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
    sum(pay-closing) AS last_interest,
        sum(closing) AS last_principal,
        sum(pay-closing)/sum(pay) AS final_interest_share,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
