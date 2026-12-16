-- Brier skill by repayment term
-- Compare squared errors with a constant held-out prevalence benchmark. Negative skill means higher error than the benchmark.
WITH reference AS (
    SELECT months, score, label, AVG(label) OVER () AS prevalence
    FROM evaluation
),
errors AS (
    SELECT months, prevalence,
           (score-label)*(score-label) AS model_loss,
           (prevalence-label)*(prevalence-label) AS reference_loss
    FROM reference
),
summary AS (
    SELECT months, COUNT(*) AS records, AVG(prevalence) AS benchmark,
           AVG(model_loss) AS brier, AVG(reference_loss) AS baseline_brier
    FROM errors
    GROUP BY months
)
SELECT months, records, benchmark, brier, baseline_brier,
       1.0 - brier / NULLIF(baseline_brier,0) AS skill,
       records * (baseline_brier-brier) / SUM(records) OVER () AS contribution_to_loss_reduction
FROM summary
ORDER BY months;
