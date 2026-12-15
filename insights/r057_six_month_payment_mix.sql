-- Six month payment mix
-- Cumulative payment split over the first six months. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(months,6) AS elapsed,
        income_decile AS cohort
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
    sum(paid_interest)/sum(pay*elapsed) AS interest_share,
        sum(principal_paid)/sum(pay*elapsed) AS principal_share,
        sum(pay*elapsed) AS cash,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
