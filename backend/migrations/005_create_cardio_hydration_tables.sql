-- Migration 005: recreate cardio + hydration tables
--
-- These four tables were originally created in the Supabase dashboard with no
-- migration file, so they were lost in the 2026-12-15 pause/restore. Schema is
-- reconstructed from how frontend/App.tsx reads and writes them.
-- Safe to re-run — uses IF NOT EXISTS.

-- Workouts logged from the Cardio tab ("Log workout").
CREATE TABLE IF NOT EXISTS cardio_logs (
    id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      VARCHAR          NOT NULL,
    activity     VARCHAR          NOT NULL,          -- run / walk / bike / ...
    distance_km  DOUBLE PRECISION,
    duration_min DOUBLE PRECISION NOT NULL,
    calories     DOUBLE PRECISION,
    logged_at    TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_cardio_logs_user_logged_at ON cardio_logs (user_id, logged_at DESC);

-- Routes saved from the route planner map.
CREATE TABLE IF NOT EXISTS cardio_routes (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     VARCHAR          NOT NULL,
    name        VARCHAR          NOT NULL,
    waypoints   JSONB            NOT NULL,           -- [{latitude, longitude}, ...]
    distance_km DOUBLE PRECISION NOT NULL,
    elev_gain_m DOUBLE PRECISION,
    created_at  TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_cardio_routes_user_created_at ON cardio_routes (user_id, created_at DESC);

-- One row per user: water tracking setup. Upserted with onConflict "user_id".
CREATE TABLE IF NOT EXISTS hydration_preferences (
    user_id        VARCHAR PRIMARY KEY,
    uses_bottle    BOOLEAN          NOT NULL DEFAULT FALSE,
    bottle_size_oz DOUBLE PRECISION,
    daily_goal_oz  DOUBLE PRECISION NOT NULL DEFAULT 64,
    created_at     TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

-- One row per user per day. Upserted with onConflict "user_id,log_date".
CREATE TABLE IF NOT EXISTS hydration_daily_logs (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          VARCHAR          NOT NULL,
    log_date         DATE             NOT NULL,
    bottle_count     INTEGER          NOT NULL DEFAULT 0,
    direct_oz        DOUBLE PRECISION NOT NULL DEFAULT 0,
    total_oz         DOUBLE PRECISION NOT NULL DEFAULT 0,
    goal_oz_snapshot DOUBLE PRECISION,
    created_at       TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, log_date)
);
