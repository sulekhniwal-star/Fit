-- ==============================================================================
-- FitKarma Database Seed Entrypoint
-- Purpose: Populates local and test environments with synthetic mock fixtures.
-- Strict Guard: Execution strictly blocked in production environments.
-- ==============================================================================

DO $$
BEGIN
  IF current_setting('app.environment', true) = 'production' THEN
    RAISE EXCEPTION 'CRITICAL SECURITY VIOLATION: Database seeding is strictly forbidden in production!';
  END IF;
END $$;

-- Notice of Greenfield State
-- Product table mock data will be added alongside TASK 012B baseline schema.
-- Individual modular seed files reside in `supabase/seeds/`.

SELECT 'FitKarma local database initialized with seed safety guards.' AS status;

