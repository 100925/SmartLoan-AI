-- Principal concentration curve
-- Months of income needed to equal principal. Nearest-rank percentiles and 1.5 IQR outlier fences within each cohort.
WITH observations AS (
    SELECT
        id,
        multiple AS measure,
        income_decile AS cohort
    FROM loans
),
ranked AS (
    SELECT
        *,
        row_number() OVER (PARTITION BY cohort ORDER BY measure, id) AS position,
        count(*) OVER (PARTITION BY cohort) AS n
    FROM observations
),
quantiles AS (
    SELECT
        cohort,
        min(CASE WHEN position * 10 >= n THEN measure END) AS p10,
        min(CASE WHEN position * 4 >= n THEN measure END) AS q1,
        min(CASE WHEN position * 2 >= n THEN measure END) AS median,
        min(CASE WHEN position * 4 >= n * 3 THEN measure END) AS q3,
        min(CASE WHEN position * 10 >= n * 9 THEN measure END) AS p90
    FROM ranked
    GROUP BY cohort
),
fences AS (
    SELECT
        *,
        q3 - q1 AS iqr,
        q1 - 1.5 * (q3 - q1) AS low_fence,
        q3 + 1.5 * (q3 - q1) AS high_fence
    FROM quantiles
)
SELECT
    f.cohort,
    count(*) AS records,
    min(o.measure) AS minimum,
    f.p10,
    f.q1,
    f.median,
    f.q3,
    f.p90,
    max(o.measure) AS maximum,
    f.iqr,
    sum(o.measure < f.low_fence) AS lower_outliers,
    sum(o.measure > f.high_fence) AS upper_outliers
FROM fences AS f
JOIN observations AS o ON o.cohort = f.cohort
GROUP BY f.cohort
ORDER BY f.cohort;
