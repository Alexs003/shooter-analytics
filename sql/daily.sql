WITH totals AS (
    SELECT c.dt, count(a.user_id) AS dau, coalesce(sum(a.sessions_cnt), 0) AS sessions,
           coalesce(sum(a.playtime_sec), 0) AS playtime_sec, coalesce(sum(a.matches_cnt), 0) AS matches,
           count_if(a.revenue_usd > 0) AS payers, coalesce(sum(a.revenue_usd), 0) AS revenue_usd
    FROM lake.shooter.report_calendar c LEFT JOIN lake.shooter.agg_user_daily a
      ON c.dt = a.dt AND a.sessions_cnt > 0
    GROUP BY c.dt
)
SELECT *, CAST(sessions AS double) / nullif(dau, 0) AS sessions_per_dau,
       CAST(playtime_sec AS double) / nullif(sessions, 0) AS avg_session_length_sec,
       CAST(playtime_sec AS double) / nullif(dau, 0) AS playtime_per_dau_sec,
       CAST(matches AS double) / nullif(dau, 0) AS matches_per_dau,
       CAST(payers AS double) / nullif(dau, 0) AS paying_share,
       CAST(revenue_usd AS double) / nullif(dau, 0) AS arpdau,
       CAST(revenue_usd AS double) / nullif(payers, 0) AS arppu
FROM totals ORDER BY dt;
