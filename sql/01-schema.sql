CREATE SCHEMA IF NOT EXISTS lake.shooter;
DROP TABLE IF EXISTS lake.shooter.agg_user_daily;
DROP TABLE IF EXISTS lake.shooter.report_calendar;
DROP TABLE IF EXISTS lake.shooter.fact_payments;
DROP TABLE IF EXISTS lake.shooter.fact_match_players;
DROP TABLE IF EXISTS lake.shooter.fact_matches;
DROP TABLE IF EXISTS lake.shooter.fact_events;
DROP TABLE IF EXISTS lake.shooter.fact_sessions;
DROP TABLE IF EXISTS lake.shooter.dim_users;

CREATE TABLE lake.shooter.dim_users (
    user_id bigint,
    registered_at timestamp(6),
    platform varchar,
    country varchar,
    install_source varchar,
    campaign_id varchar,
    is_bot boolean,
    is_test boolean
) WITH (format = 'PARQUET');

CREATE TABLE lake.shooter.fact_sessions (
    session_id varchar,
    user_id bigint,
    started_at timestamp(6),
    ended_at timestamp(6),
    platform varchar,
    app_version varchar
) WITH (format = 'PARQUET', partitioning = ARRAY['month(started_at)']);

CREATE TABLE lake.shooter.fact_events (
    event_id varchar,
    event_ts timestamp(6),
    user_id bigint,
    session_id varchar,
    event_name varchar,
    app_version varchar,
    platform varchar,
    props map(varchar, varchar)
) WITH (format = 'PARQUET', partitioning = ARRAY['month(event_ts)']);

CREATE TABLE lake.shooter.fact_matches (
    match_id varchar,
    mode varchar,
    map varchar,
    region varchar,
    started_at timestamp(6),
    ended_at timestamp(6)
) WITH (format = 'PARQUET', partitioning = ARRAY['month(started_at)']);

CREATE TABLE lake.shooter.fact_match_players (
    match_id varchar,
    user_id bigint,
    match_started_at timestamp(6),
    mode varchar,
    kills integer,
    deaths integer,
    assists integer,
    damage integer,
    is_win boolean,
    queue_time_sec integer,
    left_early boolean,
    skill_rating integer
) WITH (format = 'PARQUET', partitioning = ARRAY['month(match_started_at)']);

CREATE TABLE lake.shooter.fact_payments (
    payment_id varchar,
    user_id bigint,
    paid_at timestamp(6),
    amount_usd decimal(12,2),
    product_id varchar,
    is_refunded boolean,
    refunded_at timestamp(6)
) WITH (format = 'PARQUET', partitioning = ARRAY['month(paid_at)']);

CREATE TABLE lake.shooter.report_calendar (
    dt date
) WITH (format = 'PARQUET');

CREATE TABLE lake.shooter.agg_user_daily (
    dt date,
    user_id bigint,
    sessions_cnt integer,
    playtime_sec bigint,
    matches_cnt integer,
    kills integer,
    deaths integer,
    wins integer,
    revenue_usd decimal(12,2)
) WITH (format = 'PARQUET', partitioning = ARRAY['month(dt)']);
