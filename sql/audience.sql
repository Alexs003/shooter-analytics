WITH active AS (
    SELECT a.dt, a.user_id, CAST(u.registered_at AS date) AS registered_on
    FROM lake.shooter.agg_user_daily a JOIN lake.shooter.dim_users u ON a.user_id = u.user_id
    WHERE a.sessions_cnt > 0
), registrations AS (
    SELECT CAST(registered_at AS date) AS dt, count(*) AS new_users
    FROM lake.shooter.dim_users WHERE NOT is_bot AND NOT is_test GROUP BY 1
), audience AS (
    SELECT c.dt, count(DISTINCT a.user_id) FILTER (WHERE a.dt = c.dt) AS dau,
           count(DISTINCT a.user_id) FILTER (WHERE a.dt >= date_add('day', -6, c.dt)) AS wau,
           count(DISTINCT a.user_id) AS mau,
           count(DISTINCT a.user_id) FILTER (WHERE a.dt = c.dt AND a.registered_on = c.dt) AS new_active,
           count(DISTINCT a.user_id) FILTER (WHERE a.dt = c.dt AND a.registered_on < c.dt) AS returning_active
    FROM lake.shooter.report_calendar c LEFT JOIN active a
      ON a.dt BETWEEN date_add('day', -29, c.dt) AND c.dt
    GROUP BY c.dt
), daily AS (
    SELECT a.*, coalesce(r.new_users, 0) AS new_users,
           CAST(dau AS double) / nullif(mau, 0) AS stickiness
    FROM audience a LEFT JOIN registrations r ON r.dt = a.dt
)
SELECT *, avg(stickiness) OVER (ORDER BY dt ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS stickiness_avg7
FROM daily ORDER BY dt;
