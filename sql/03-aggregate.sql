INSERT INTO lake.shooter.agg_user_daily
WITH valid_users AS (
    SELECT user_id FROM lake.shooter.dim_users WHERE NOT is_bot AND NOT is_test
), sessions AS (
    SELECT CAST(started_at AS date) AS dt, user_id, count(*) AS sessions_cnt,
           sum(IF(ended_at >= started_at, date_diff('second', started_at, ended_at), 0)) AS playtime_sec
    FROM lake.shooter.fact_sessions GROUP BY 1, 2
), matches AS (
    SELECT CAST(match_started_at AS date) AS dt, user_id, count(*) AS matches_cnt,
           sum(kills) AS kills, sum(deaths) AS deaths, count_if(is_win) AS wins
    FROM lake.shooter.fact_match_players GROUP BY 1, 2
), payments AS (
    SELECT CAST(paid_at AS date) AS dt, user_id,
           sum(amount_usd) FILTER (WHERE NOT is_refunded) AS revenue_usd
    FROM lake.shooter.fact_payments GROUP BY 1, 2
), user_days AS (
    SELECT dt, user_id FROM sessions
    UNION SELECT dt, user_id FROM matches
    UNION SELECT dt, user_id FROM payments
)
SELECT k.dt, k.user_id, CAST(coalesce(s.sessions_cnt, 0) AS integer), coalesce(s.playtime_sec, 0),
       CAST(coalesce(m.matches_cnt, 0) AS integer), CAST(coalesce(m.kills, 0) AS integer),
       CAST(coalesce(m.deaths, 0) AS integer), CAST(coalesce(m.wins, 0) AS integer),
       coalesce(p.revenue_usd, DECIMAL '0.00')
FROM user_days k JOIN valid_users u ON k.user_id = u.user_id
LEFT JOIN sessions s ON k.dt = s.dt AND k.user_id = s.user_id
LEFT JOIN matches m ON k.dt = m.dt AND k.user_id = m.user_id
LEFT JOIN payments p ON k.dt = p.dt AND k.user_id = p.user_id;
