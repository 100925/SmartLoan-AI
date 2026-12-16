-- Precision recall curve and average precision
-- Uses the positive synthetic label. Average precision weights precision by the increase in recall at each distinct score.
WITH groups_by_score AS (
    SELECT score, COUNT(*) AS samples, SUM(label) AS hits
    FROM evaluation
    GROUP BY score
),
cumulative AS (
    SELECT score, hits,
           SUM(samples) OVER w AS selected,
           SUM(hits) OVER w AS true_positives,
           SUM(hits) OVER () AS total_positives,
           SUM(samples) OVER () AS population
    FROM groups_by_score
    WINDOW w AS (ORDER BY score DESC ROWS UNBOUNDED PRECEDING)
),
points AS (
    SELECT score, selected, true_positives,
           1.0 * true_positives / selected AS precision,
           1.0 * true_positives / NULLIF(total_positives,0) AS recall,
           1.0 * hits / NULLIF(total_positives,0) AS recall_step,
           1.0 * total_positives / population AS prevalence
    FROM cumulative
)
SELECT score, selected, true_positives, precision, recall, prevalence,
       SUM(precision * recall_step) OVER () AS average_precision
FROM points
ORDER BY score DESC;
