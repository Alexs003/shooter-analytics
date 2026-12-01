WITH buckets AS (
    SELECT bucket FROM UNNEST(sequence(0, 12)) AS t(bucket)
), totals AS (
    SELECT dt, least(playtime_sec / 900, 12) AS bucket, count(*) AS players
    FROM lake.shooter.agg_user_daily
    WHERE sessions_cnt > 0 GROUP BY 1, 2
)
SELECT c.dt, b.bucket * 15 AS from_minutes,
       IF(b.bucket = 12, NULL, (b.bucket + 1) * 15) AS to_minutes,
       coalesce(t.players, 0) AS players
FROM lake.shooter.report_calendar c CROSS JOIN buckets b
LEFT JOIN totals t ON t.dt = c.dt AND t.bucket = b.bucket
ORDER BY c.dt, b.bucket;
