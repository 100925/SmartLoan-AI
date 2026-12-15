-- Final year principal
-- Balance at the beginning of the final twelve payments. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        max(0,months-12) AS elapsed,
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
    sum(closing) AS last_year_principal,
        sum(interest-paid_interest) AS last_year_interest,
        sum((months-elapsed)*pay) AS last_year_cash,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
