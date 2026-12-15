-- Migration 006: Row Level Security — each user can only touch their own rows
--
-- Applies to every public table. user_id columns are VARCHAR, so compare
-- against auth.uid()::text. (select auth.uid()) is wrapped so Postgres
-- evaluates it once per query instead of once per row.
--
-- The FastAPI backend connects as the `postgres` role via DATABASE_URL, which
-- bypasses RLS, so backend routes (food_logs, user_profiles, ...) keep working.
-- These policies govern the frontend's direct supabase-js calls (anon key + user JWT).
-- No policies are granted to `anon`, so logged-out clients see nothing.
-- Safe to re-run — drops each policy before recreating it.

DO $$
DECLARE
    t TEXT;
BEGIN
    FOREACH t IN ARRAY ARRAY[
        'weight_logs', 'food_logs', 'user_profiles',
        'cardio_logs', 'cardio_routes',
        'hydration_preferences', 'hydration_daily_logs'
    ]
    LOOP
        EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
        EXECUTE format('DROP POLICY IF EXISTS "own rows" ON public.%I', t);
        EXECUTE format(
            'CREATE POLICY "own rows" ON public.%I
                 FOR ALL TO authenticated
                 USING      (user_id = (select auth.uid())::text)
                 WITH CHECK (user_id = (select auth.uid())::text)',
            t
        );
    END LOOP;
END $$;
