-- Wilson intervals for synthetic label frequency
-- Approximate 95 percent intervals for the positive label share by repayment term. These describe fictional data only.
WITH RECURSIVE totals AS (
    SELECT months, COUNT(*) AS n, SUM(label) AS positives
    FROM loans
    GROUP BY months
),
shares AS (
    SELECT *, 1.0 * positives / n AS p, 1.95996398454 AS z
    FROM totals
),
bounds AS (
    SELECT *,
           (p + z*z/(2*n)) / (1 + z*z/n) AS center,
           z*z*(p*(1-p)/n + z*z/(4*n*n))/((1+z*z/n)*(1+z*z/n)) AS variance_term
    FROM shares
),
-- Newton iteration also works in SQLite builds without the optional math functions.
roots(months, radius, iteration) AS (
    SELECT months, 1.0, 0 FROM bounds
    UNION ALL
    SELECT roots.months, (radius + variance_term/radius)/2, iteration+1
    FROM roots JOIN bounds USING(months)
    WHERE iteration < 20
)
SELECT months, n AS records, positives, p AS observed_share,
       MAX(0,center-radius) AS lower_95,
       MIN(1,center+radius) AS upper_95
FROM bounds JOIN roots USING(months)
WHERE iteration=20
ORDER BY months;
