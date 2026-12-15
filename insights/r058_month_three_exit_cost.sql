-- Month three exit cost
-- Illustrative full payoff with a one percent charge on outstanding principal. Uses unrounded fixed monthly payments.
WITH checkpoints AS (
    SELECT
        *,
        min(3,months) AS elapsed,
        amount_decile AS cohort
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
    sum(closing*0.01) AS exit_fee,
        sum(closing*1.01) AS exit_total,
        sum(interest-paid_interest-closing*0.01) AS net_interest_avoided,
    avg(elapsed * 1.0 / months) AS term_fraction,
    sum(amount) AS original_principal
FROM flows
GROUP BY cohort
ORDER BY cohort;
