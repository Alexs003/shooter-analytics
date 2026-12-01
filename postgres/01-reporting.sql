CREATE ROLE grafana_reader LOGIN PASSWORD 'lab_reader';
CREATE SCHEMA reporting;
GRANT USAGE ON SCHEMA reporting TO grafana_reader;
ALTER DEFAULT PRIVILEGES IN SCHEMA reporting GRANT SELECT ON TABLES TO grafana_reader;

CREATE TABLE reporting.audience (
    dt date PRIMARY KEY, dau bigint, wau bigint, mau bigint, new_active bigint,
    returning_active bigint, new_users bigint, stickiness double precision, stickiness_avg7 double precision
);

CREATE TABLE reporting.daily (
    dt date PRIMARY KEY, dau bigint, sessions bigint, playtime_sec bigint, matches bigint, payers bigint,
    revenue_usd numeric(38,2), sessions_per_dau double precision, avg_session_length_sec double precision,
    playtime_per_dau_sec double precision, matches_per_dau double precision, paying_share double precision,
    arpdau double precision, arppu double precision
);

CREATE TABLE reporting.retention (
    cohort_date date, age_day integer, cohort_size bigint, classic_users bigint, rolling_users bigint,
    classic_retention double precision, rolling_retention double precision, classic_churn double precision,
    rolling_churn double precision, rolling_churn_through_d45 double precision,
    PRIMARY KEY (cohort_date, age_day)
);

CREATE TABLE reporting.cohort_monetization (
    cohort_date date, window_days integer, cohort_size bigint, payers bigint,
    revenue_usd numeric(38,2), ltv double precision, conversion double precision, arppu double precision,
    PRIMARY KEY (cohort_date, window_days)
);

CREATE TABLE reporting.playtime_histogram (
    dt date, from_minutes integer, to_minutes integer, players bigint,
    PRIMARY KEY (dt, from_minutes)
);
