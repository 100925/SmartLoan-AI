-- Interest cost calibration
-- Lifetime interest in tenths of principal. Held-out logistic regression only. Small groups are unstable.
WITH scored AS (
    SELECT
        cast(interest/amount*10 as integer) AS cohort,
        label,
        score,
        score >= 0.5 AS predicted,
        amount,
        (score - label) * (score - label) AS squared_error
    FROM evaluation
),
counts AS (
    SELECT
        cohort,
        count(*) AS records,
        sum(predicted = 1 AND label = 1) AS tp,
        sum(predicted = 1 AND label = 0) AS fp,
        sum(predicted = 0 AND label = 0) AS tn,
        sum(predicted = 0 AND label = 1) AS fn,
        avg(label) AS observed_share,
        avg(score) AS average_score,
        avg(squared_error) AS brier_score,
        sum(amount * (label != predicted)) / sum(amount) AS misclassified_amount_share
    FROM scored
    GROUP BY cohort
),
rates AS (
    SELECT
        *,
        1.0 * tp / nullif(tp + fp, 0) AS precision,
        1.0 * tp / nullif(tp + fn, 0) AS recall,
        1.0 * tn / nullif(tn + fp, 0) AS specificity,
        2.0 * tp / nullif(2 * tp + fp + fn, 0) AS f1,
        average_score - observed_share AS calibration_gap
    FROM counts
)
SELECT
    *,
    (recall + specificity) / 2 AS balanced_accuracy,
    abs(calibration_gap) * records / sum(records) OVER () AS weighted_absolute_gap,
    1.0 * (fp + fn) / records AS error_rate
FROM rates
ORDER BY cohort;
