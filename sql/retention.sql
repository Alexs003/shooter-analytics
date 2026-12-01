WITH cohorts AS (
    SELECT user_id, CAST(registered_at AS date) AS cohort_date
    FROM lake.shooter.dim_users WHERE NOT is_bot AND NOT is_test
), cutoff AS (
    SELECT max(dt) AS last_day FROM lake.shooter.report_calendar
), counts AS (
    SELECT c.cohort_date, n AS age_day, count(DISTINCT c.user_id) AS cohort_size,
           count(DISTINCT a.user_id) FILTER (WHERE a.dt = date_add('day', n, c.cohort_date)) AS classic_users,
           count(DISTINCT a.user_id) AS rolling_users,
           CASE WHEN date_add('day', 45, c.cohort_date) <= last_day THEN
               count(DISTINCT a.user_id) FILTER (WHERE a.dt <= date_add('day', 45, c.cohort_date))
           END AS rolling_users_through_d45
    FROM cohorts c CROSS JOIN cutoff CROSS JOIN UNNEST(sequence(0, 30)) AS t(n)
    LEFT JOIN lake.shooter.agg_user_daily a ON a.user_id = c.user_id AND a.sessions_cnt > 0
      AND a.dt BETWEEN date_add('day', n, c.cohort_date) AND last_day
    WHERE date_add('day', n, c.cohort_date) <= last_day
    GROUP BY c.cohort_date, n, last_day
)
SELECT cohort_date, age_day, cohort_size, classic_users, rolling_users,
       CAST(classic_users AS double) / cohort_size AS classic_retention,
       CAST(rolling_users AS double) / cohort_size AS rolling_retention,
       1.0 - CAST(classic_users AS double) / cohort_size AS classic_churn,
       1.0 - CAST(rolling_users AS double) / cohort_size AS rolling_churn,
       1.0 - CAST(rolling_users_through_d45 AS double) / cohort_size AS rolling_churn_through_d45
FROM counts ORDER BY cohort_date, age_day;
