-- Quarter term progress
-- Principal fraction repaid near the first quarter of each term. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        max(1,cast(months/4 as integer)) AS elapsed,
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
    avg(principal_paid/amount) AS fraction_repaid,
        avg(elapsed) AS average_elapsed,
        sum(principal_paid) AS principal_retired,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
