-- ==============================================================================
-- Migration: 20261104000000_init_supabase_workspace.sql
-- Description: Initialize FitKarma Supabase extensions and helper functions.
-- Scope: Workspace foundation only (product tables deferred to TASK 012B).
-- ==============================================================================

-- 1. Essential PostgreSQL Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA extensions;

-- 2. Generic Trigger Function for Auto-Updating updated_at Timestamps
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.update_updated_at_column() IS
  'Universal trigger function to update updated_at timestamp on row mutations.';

