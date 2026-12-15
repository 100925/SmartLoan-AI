-- Confidence abstention sweep
-- Exclude scores closer to 0.5 than the specified distance and evaluate retained predictions. Experimental comparison against held-out synthetic labels only.
WITH RECURSIVE steps(i) AS (
    SELECT 0
    UNION ALL
    SELECT i + 1
    FROM steps
    WHERE i + 1 < 19
),
thresholds AS (
    SELECT
        i,
        round(0 + 0.025 * i, 6) AS value
    FROM steps
),
decisions AS (
    SELECT
        value,
        label,
        (score>=0.5) AS selected,
        score >= 0.5 AS baseline,
        amount
    FROM thresholds
    CROSS JOIN evaluation
    WHERE abs(score-0.5)>=value
),
summary AS (
    SELECT
        value,
        count(*) AS evaluated,
        sum(selected) AS selected_count,
        avg(selected) AS selection_rate,
        avg(selected = label) AS accuracy,
        avg(baseline = label) AS model_accuracy,
        avg(selected != baseline) AS disagreement,
        sum(selected AND label = 1) AS tp,
        sum(selected AND label = 0) AS fp,
        sum(not selected AND label = 1) AS fn,
        sum(not selected AND label = 0) AS tn,
        sum(amount * selected) / sum(amount) AS principal_share
    FROM decisions
    GROUP BY value
),
metrics AS (
    SELECT
        *,
        1.0 * evaluated / (SELECT count(*) FROM evaluation) AS coverage,
        1.0 * tp / nullif(tp + fp, 0) AS precision,
        1.0 * tp / nullif(tp + fn, 0) AS recall,
        1.0 * fp / nullif(fp + tn, 0) AS false_positive_rate,
        2.0 * tp / nullif(2 * tp + fp + fn, 0) AS f1,
        accuracy - model_accuracy AS accuracy_gap
    FROM summary
)
SELECT
    *,
    selection_rate - lag(selection_rate) OVER (ORDER BY value) AS selection_change,
    accuracy - lag(accuracy) OVER (ORDER BY value) AS accuracy_change
FROM metrics
ORDER BY value;
