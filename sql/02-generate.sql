INSERT INTO lake.shooter.report_calendar
SELECT dt FROM UNNEST(sequence(DATE '2025-01-01', CAST(current_timestamp AT TIME ZONE 'Europe/Moscow' AS date))) AS t(dt);

INSERT INTO lake.shooter.dim_users
WITH registrations AS (
    SELECT id, date_add('day', (id - 1) % 46, DATE '2025-01-01') AS dt
    FROM UNNEST(sequence(1, 336)) AS t(id)
    UNION ALL
    SELECT 336 + date_diff('day', DATE '2025-02-16', dt) * 8 + slot, dt
    FROM lake.shooter.report_calendar
    CROSS JOIN UNNEST(sequence(1, 8)) AS t(slot)
    WHERE dt >= DATE '2025-02-16'
)
SELECT id, CAST(dt AS timestamp(6)) + INTERVAL '8' HOUR,
       element_at(ARRAY['pc', 'ps', 'xbox', 'mobile'], 1 + id % 4),
       element_at(ARRAY['RU', 'US', 'DE'], 1 + id % 3),
       element_at(ARRAY['organic', 'ads', 'referral'], 1 + id % 3),
       IF(id % 3 = 1, 'winter', NULL), id % 41 = 0, id % 53 = 0
FROM registrations;

INSERT INTO lake.shooter.fact_sessions
WITH candidates AS (
    SELECT user_id, platform, date_diff('day', CAST(registered_at AS date), dt) AS age, dt
    FROM lake.shooter.dim_users CROSS JOIN lake.shooter.report_calendar
    WHERE dt BETWEEN CAST(registered_at AS date) AND date_add('day', 90, CAST(registered_at AS date))
      AND dt <> DATE '2025-01-02'
), starts AS (
    SELECT user_id, platform, age, session_number,
           CAST(dt AS timestamp(6)) + (8 + 4 * session_number) * INTERVAL '1' HOUR AS started_at
    FROM candidates CROSS JOIN UNNEST(sequence(1, 1 + (user_id + age) % 3)) AS t(session_number)
    WHERE age = 0 OR (user_id * 13 + age * 11 + user_id * age) % 31 < greatest(3, 18 - age / 2)
)
SELECT format('s-%s-%s-%s', user_id, age, session_number), user_id, started_at,
       IF((user_id + age) % 29 = 0 AND session_number = 1, NULL,
          started_at + (5 + (user_id * 7 + age * 3 + session_number * 11) % 100) * INTERVAL '1' MINUTE),
       platform, IF(started_at >= TIMESTAMP '2025-02-01 00:00:00', '1.1', '1.0')
FROM starts;

INSERT INTO lake.shooter.fact_events
SELECT session_id || '-event', started_at + INTERVAL '1' MINUTE, user_id, session_id,
       IF(session_id LIKE '%-0-%', 'tutorial_step', 'shop_open'), app_version, platform,
       IF(session_id LIKE '%-0-%', MAP(ARRAY['step'], ARRAY['1']), MAP(ARRAY['source'], ARRAY['lobby']))
FROM lake.shooter.fact_sessions;

INSERT INTO lake.shooter.fact_matches
SELECT format('m-%s-%s-%s', dt, slot, room),
       IF(room % 2 = 0, 'ranked', 'casual'), IF(room % 2 = 0, 'harbor', 'station'),
       IF(room < 4, 'eu', 'na'), started_at, started_at + INTERVAL '5' MINUTE
FROM (
    SELECT dt, slot, room, CAST(dt AS timestamp(6)) + (8 + 4 * slot) * INTERVAL '1' HOUR
           + INTERVAL '1' MINUTE AS started_at
    FROM lake.shooter.report_calendar
    CROSS JOIN UNNEST(sequence(1, 3)) AS s(slot)
    CROSS JOIN UNNEST(sequence(0, 7)) AS r(room)
    WHERE dt <> DATE '2025-01-02'
);

INSERT INTO lake.shooter.fact_match_players
SELECT m.match_id, s.user_id, m.started_at, mode,
       CAST((s.user_id + day(m.started_at)) % 16 AS integer),
       CAST((s.user_id * 3 + day(m.started_at)) % 11 AS integer),
       CAST(s.user_id % 7 AS integer), CAST(100 + s.user_id % 2300 AS integer),
       s.user_id % 2 = 0, CAST(8 + s.user_id % 60 AS integer), s.user_id % 19 = 0,
       CAST(900 + s.user_id % 700 AS integer)
FROM lake.shooter.fact_sessions s JOIN lake.shooter.fact_matches m
  ON m.started_at = s.started_at + INTERVAL '1' MINUTE
 AND m.match_id = format('m-%s-%s-%s', CAST(s.started_at AS date), (hour(s.started_at) - 8) / 4, s.user_id % 8)
WHERE s.ended_at >= m.ended_at;

INSERT INTO lake.shooter.fact_payments
WITH candidates AS (
    SELECT session_id, user_id, started_at + INTERVAL '2' MINUTE AS paid_at,
           (user_id + day_of_year(started_at)) % 5 = 0 AS refunded
    FROM lake.shooter.fact_sessions
    WHERE (user_id * 3 + day_of_year(started_at) * 7 + hour(started_at)) % 37 = 0
)
SELECT 'p-' || session_id, user_id, paid_at,
       CAST(3.99 + user_id % 25 AS decimal(12,2)), IF(user_id % 2 = 0, 'pass', 'bundle'),
       refunded AND CAST(paid_at AS date) <= date_add('day', -2, cutoff.last_day),
       IF(refunded AND CAST(paid_at AS date) <= date_add('day', -2, cutoff.last_day), paid_at + INTERVAL '2' DAY, NULL)
FROM candidates CROSS JOIN (SELECT max(dt) AS last_day FROM lake.shooter.report_calendar) cutoff;
