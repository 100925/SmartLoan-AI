-- Cumulative gains and lift
-- Compare the share of positive synthetic labels captured by each score cutoff with the share of held-out records selected. Equal scores stay together.
WITH buckets AS (
    SELECT score, COUNT(*) AS records, SUM(label) AS positives
    FROM evaluation
    GROUP BY score
),
totals AS (
    SELECT score AS minimum_score,
           SUM(records) OVER ranked AS selected,
           SUM(positives) OVER ranked AS captured,
           SUM(records) OVER () AS population,
           SUM(positives) OVER () AS all_positives
    FROM buckets
    WINDOW ranked AS (ORDER BY score DESC ROWS UNBOUNDED PRECEDING)
),
shares AS (
    SELECT minimum_score, selected, captured,
           1.0 * selected / population AS population_share,
           1.0 * captured / NULLIF(all_positives, 0) AS cumulative_gain
    FROM totals
)
SELECT minimum_score, selected, captured, population_share, cumulative_gain,
       cumulative_gain / population_share AS lift,
       cumulative_gain - population_share AS gain_above_random
FROM shares
ORDER BY minimum_score DESC;
