WITH cohorts AS (
    SELECT user_id, CAST(registered_at AS date) AS cohort_date
    FROM lake.shooter.dim_users WHERE NOT is_bot AND NOT is_test
), cutoff AS (
    SELECT max(dt) AS last_day FROM lake.shooter.report_calendar
), totals AS (
    SELECT c.cohort_date, n AS window_days, count(DISTINCT c.user_id) AS cohort_size,
           count(DISTINCT a.user_id) FILTER (WHERE a.revenue_usd > 0) AS payers,
           coalesce(sum(a.revenue_usd), 0) AS revenue_usd
    FROM cohorts c CROSS JOIN cutoff CROSS JOIN UNNEST(sequence(1, 30)) AS t(n)
    LEFT JOIN lake.shooter.agg_user_daily a ON a.user_id = c.user_id
      AND a.dt >= c.cohort_date AND a.dt < date_add('day', n, c.cohort_date)
    WHERE date_add('day', n - 1, c.cohort_date) <= last_day
    GROUP BY c.cohort_date, n
)
SELECT *, CAST(revenue_usd AS double) / cohort_size AS ltv,
       CAST(payers AS double) / cohort_size AS conversion,
       CAST(revenue_usd AS double) / nullif(payers, 0) AS arppu
FROM totals ORDER BY cohort_date, window_days;
