WITH expected AS (
    SELECT coalesce(sum(p.amount_usd), 0) AS revenue
    FROM lake.shooter.fact_payments p JOIN lake.shooter.dim_users u ON u.user_id = p.user_id
    WHERE NOT p.is_refunded AND NOT u.is_bot AND NOT u.is_test
), observed AS (
    SELECT sum(revenue_usd) AS revenue FROM lake.shooter.agg_user_daily
)
SELECT 'user_day_is_unique' AS check_name, count(*) = 0 AS passed
FROM (SELECT dt, user_id FROM lake.shooter.agg_user_daily GROUP BY 1, 2 HAVING count(*) > 1)
UNION ALL
SELECT 'excluded_accounts_absent', count(*) = 0
FROM lake.shooter.agg_user_daily a JOIN lake.shooter.dim_users u ON a.user_id = u.user_id
WHERE u.is_bot OR u.is_test
UNION ALL
SELECT 'net_revenue_reconciles', expected.revenue = observed.revenue FROM expected CROSS JOIN observed
UNION ALL
SELECT 'sessions_reconcile',
    (SELECT sum(sessions_cnt) FROM lake.shooter.agg_user_daily) = count(*)
FROM lake.shooter.fact_sessions s JOIN lake.shooter.dim_users u ON s.user_id = u.user_id
WHERE NOT u.is_bot AND NOT u.is_test
UNION ALL
SELECT 'match_players_have_match', count(*) = 0
FROM lake.shooter.fact_match_players p LEFT JOIN lake.shooter.fact_matches m ON p.match_id = m.match_id
WHERE m.match_id IS NULL OR p.match_started_at <> m.started_at OR p.mode <> m.mode
UNION ALL
SELECT 'fixture_has_returns_and_open_sessions',
    EXISTS(SELECT 1 FROM lake.shooter.fact_payments WHERE is_refunded)
    AND EXISTS(SELECT 1 FROM lake.shooter.fact_sessions WHERE ended_at IS NULL)
ORDER BY check_name;
