-- ROC curve and area under the curve
-- Each distinct held-out score contributes one threshold. Tied scores move together. AUC uses trapezoids.
WITH buckets AS (
    SELECT score, SUM(label) AS positives, SUM(1-label) AS negatives
    FROM evaluation
    GROUP BY score
),
curve AS (
    SELECT score AS threshold,
           1.0 * SUM(positives) OVER w / NULLIF(SUM(positives) OVER (),0) AS tpr,
           1.0 * SUM(negatives) OVER w / NULLIF(SUM(negatives) OVER (),0) AS fpr
    FROM buckets
    WINDOW w AS (ORDER BY score DESC ROWS UNBOUNDED PRECEDING)
),
segments AS (
    SELECT *,
           LAG(tpr,1,0) OVER (ORDER BY threshold DESC) AS previous_tpr,
           LAG(fpr,1,0) OVER (ORDER BY threshold DESC) AS previous_fpr
    FROM curve
)
SELECT threshold, fpr, tpr,
       SUM((fpr-previous_fpr)*(tpr+previous_tpr)/2.0) OVER () AS roc_auc
FROM segments
ORDER BY threshold DESC;
