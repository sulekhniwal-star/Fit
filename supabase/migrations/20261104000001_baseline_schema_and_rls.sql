-- ==============================================================================
-- FitKarma Baseline Relational Schema and Universal RLS (TASK 012B)
-- Description: Establishes the 15 baseline tables for all CONFIRMED entities
--              per Brain/data_model.md with universal default-deny RLS,
--              ownership keys, private storage buckets, and delete_user_data cascade.
-- ==============================================================================

-- 1. Profiles Table (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE UNIQUE,
  display_name text,
  locale text NOT NULL DEFAULT 'en',
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_profiles_user_id ON public.profiles(user_id);
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY profiles_select_own ON public.profiles
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY profiles_insert_own ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY profiles_delete_own ON public.profiles
  FOR DELETE USING (auth.uid() = user_id);

-- 2. Food Catalog (Indian Food Database) (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.food_catalog (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL,
  regional_names jsonb NOT NULL DEFAULT '{}'::jsonb,
  calories_per_100g numeric NOT NULL DEFAULT 0,
  protein_per_100g numeric NOT NULL DEFAULT 0,
  carbs_per_100g numeric NOT NULL DEFAULT 0,
  fat_per_100g numeric NOT NULL DEFAULT 0,
  fiber_per_100g numeric NOT NULL DEFAULT 0,
  is_system boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_food_catalog_user_id ON public.food_catalog(user_id);
CREATE INDEX IF NOT EXISTS idx_food_catalog_is_system ON public.food_catalog(is_system);
ALTER TABLE public.food_catalog ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_food_catalog_updated_at
  BEFORE UPDATE ON public.food_catalog
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY food_catalog_select ON public.food_catalog
  FOR SELECT USING (is_system = true OR auth.uid() = user_id);
CREATE POLICY food_catalog_insert_own ON public.food_catalog
  FOR INSERT WITH CHECK (auth.uid() = user_id AND is_system = false);
CREATE POLICY food_catalog_update_own ON public.food_catalog
  FOR UPDATE USING (auth.uid() = user_id AND is_system = false)
  WITH CHECK (auth.uid() = user_id AND is_system = false);
CREATE POLICY food_catalog_delete_own ON public.food_catalog
  FOR DELETE USING (auth.uid() = user_id AND is_system = false);

-- 3. Recipes (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.recipes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL,
  servings integer NOT NULL DEFAULT 1,
  total_calories numeric NOT NULL DEFAULT 0,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_recipes_user_id ON public.recipes(user_id);
ALTER TABLE public.recipes ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_recipes_updated_at
  BEFORE UPDATE ON public.recipes
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY recipes_select_own ON public.recipes
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY recipes_insert_own ON public.recipes
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY recipes_update_own ON public.recipes
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY recipes_delete_own ON public.recipes
  FOR DELETE USING (auth.uid() = user_id);

-- 4. Cooking Multipliers (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.cooking_multipliers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  food_name text NOT NULL,
  cooking_state text NOT NULL,
  yield_factor numeric NOT NULL DEFAULT 1.0,
  is_system boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_cooking_multipliers_user_id ON public.cooking_multipliers(user_id);
CREATE INDEX IF NOT EXISTS idx_cooking_multipliers_is_system ON public.cooking_multipliers(is_system);
ALTER TABLE public.cooking_multipliers ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_cooking_multipliers_updated_at
  BEFORE UPDATE ON public.cooking_multipliers
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY cooking_multipliers_select ON public.cooking_multipliers
  FOR SELECT USING (is_system = true OR auth.uid() = user_id);
CREATE POLICY cooking_multipliers_insert_own ON public.cooking_multipliers
  FOR INSERT WITH CHECK (auth.uid() = user_id AND is_system = false);
CREATE POLICY cooking_multipliers_update_own ON public.cooking_multipliers
  FOR UPDATE USING (auth.uid() = user_id AND is_system = false)
  WITH CHECK (auth.uid() = user_id AND is_system = false);
CREATE POLICY cooking_multipliers_delete_own ON public.cooking_multipliers
  FOR DELETE USING (auth.uid() = user_id AND is_system = false);

-- 5. Health Observations (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.health_observations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  metric_type text NOT NULL,
  observed_at timestamptz NOT NULL DEFAULT now(),
  source text NOT NULL DEFAULT 'manual',
  value_numeric numeric,
  value_text text,
  unit text,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_health_observations_user_id ON public.health_observations(user_id);
CREATE INDEX IF NOT EXISTS idx_health_observations_metric ON public.health_observations(user_id, metric_type, observed_at DESC);
ALTER TABLE public.health_observations ENABLE ROW LEVEL SECURITY;

CREATE POLICY health_observations_select_own ON public.health_observations
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY health_observations_insert_own ON public.health_observations
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY health_observations_update_own ON public.health_observations
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY health_observations_delete_own ON public.health_observations
  FOR DELETE USING (auth.uid() = user_id);

-- 6. Food Logs (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.food_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  logged_at timestamptz NOT NULL DEFAULT now(),
  meal_slot text NOT NULL,
  food_name text NOT NULL,
  portion_quantity numeric NOT NULL DEFAULT 1.0,
  portion_unit text NOT NULL DEFAULT 'serving',
  calories numeric NOT NULL DEFAULT 0,
  protein_grams numeric NOT NULL DEFAULT 0,
  carbs_grams numeric NOT NULL DEFAULT 0,
  fat_grams numeric NOT NULL DEFAULT 0,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_food_logs_user_id ON public.food_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_food_logs_logged_at ON public.food_logs(user_id, logged_at DESC);
ALTER TABLE public.food_logs ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_food_logs_updated_at
  BEFORE UPDATE ON public.food_logs
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY food_logs_select_own ON public.food_logs
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY food_logs_insert_own ON public.food_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY food_logs_update_own ON public.food_logs
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY food_logs_delete_own ON public.food_logs
  FOR DELETE USING (auth.uid() = user_id);

-- 7. Workouts (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.workouts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title text NOT NULL,
  started_at timestamptz NOT NULL DEFAULT now(),
  ended_at timestamptz,
  calories_burned numeric NOT NULL DEFAULT 0,
  source text NOT NULL DEFAULT 'manual',
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_workouts_user_id ON public.workouts(user_id);
CREATE INDEX IF NOT EXISTS idx_workouts_started_at ON public.workouts(user_id, started_at DESC);
ALTER TABLE public.workouts ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_workouts_updated_at
  BEFORE UPDATE ON public.workouts
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY workouts_select_own ON public.workouts
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY workouts_insert_own ON public.workouts
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY workouts_update_own ON public.workouts
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY workouts_delete_own ON public.workouts
  FOR DELETE USING (auth.uid() = user_id);

-- 8. Sleep & Recovery Logs (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.sleep_recovery_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sleep_date date NOT NULL DEFAULT CURRENT_DATE,
  duration_minutes integer NOT NULL DEFAULT 0,
  sleep_score integer,
  recovery_score integer,
  source text NOT NULL DEFAULT 'manual',
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_sleep_recovery_logs_user_id ON public.sleep_recovery_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_sleep_recovery_logs_date ON public.sleep_recovery_logs(user_id, sleep_date DESC);
ALTER TABLE public.sleep_recovery_logs ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_sleep_recovery_logs_updated_at
  BEFORE UPDATE ON public.sleep_recovery_logs
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY sleep_recovery_logs_select_own ON public.sleep_recovery_logs
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY sleep_recovery_logs_insert_own ON public.sleep_recovery_logs
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY sleep_recovery_logs_update_own ON public.sleep_recovery_logs
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY sleep_recovery_logs_delete_own ON public.sleep_recovery_logs
  FOR DELETE USING (auth.uid() = user_id);

-- 9. Habits (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.habits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title text NOT NULL,
  frequency text NOT NULL DEFAULT 'daily',
  target_value numeric NOT NULL DEFAULT 1,
  target_unit text NOT NULL DEFAULT 'times',
  is_active boolean NOT NULL DEFAULT true,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_habits_user_id ON public.habits(user_id);
ALTER TABLE public.habits ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_habits_updated_at
  BEFORE UPDATE ON public.habits
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY habits_select_own ON public.habits
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY habits_insert_own ON public.habits
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY habits_update_own ON public.habits
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY habits_delete_own ON public.habits
  FOR DELETE USING (auth.uid() = user_id);

-- 10. Medications (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.medications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name text NOT NULL,
  dosage text NOT NULL,
  frequency text NOT NULL DEFAULT 'daily',
  instructions text,
  is_active boolean NOT NULL DEFAULT true,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_medications_user_id ON public.medications(user_id);
ALTER TABLE public.medications ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_medications_updated_at
  BEFORE UPDATE ON public.medications
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY medications_select_own ON public.medications
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY medications_insert_own ON public.medications
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY medications_update_own ON public.medications
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY medications_delete_own ON public.medications
  FOR DELETE USING (auth.uid() = user_id);

-- 11. Family Health Relationships (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.family_health_relationships (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  related_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  relationship_type text NOT NULL,
  consent_status text NOT NULL DEFAULT 'pending',
  consented_at timestamptz,
  revoked_at timestamptz,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_family_relationship UNIQUE (user_id, related_user_id)
);
CREATE INDEX IF NOT EXISTS idx_family_rel_user_id ON public.family_health_relationships(user_id);
CREATE INDEX IF NOT EXISTS idx_family_rel_related_user_id ON public.family_health_relationships(related_user_id);
ALTER TABLE public.family_health_relationships ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_family_health_relationships_updated_at
  BEFORE UPDATE ON public.family_health_relationships
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY family_rel_select_participants ON public.family_health_relationships
  FOR SELECT USING (auth.uid() = user_id OR auth.uid() = related_user_id);
CREATE POLICY family_rel_insert_own ON public.family_health_relationships
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY family_rel_update_participants ON public.family_health_relationships
  FOR UPDATE USING (auth.uid() = user_id OR auth.uid() = related_user_id)
  WITH CHECK (auth.uid() = user_id OR auth.uid() = related_user_id);
CREATE POLICY family_rel_delete_own ON public.family_health_relationships
  FOR DELETE USING (auth.uid() = user_id);

-- 12. Entitlements (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.entitlements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  plan_code text NOT NULL DEFAULT 'free',
  status text NOT NULL DEFAULT 'active',
  starts_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_entitlements_user_id ON public.entitlements(user_id);
ALTER TABLE public.entitlements ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_entitlements_updated_at
  BEFORE UPDATE ON public.entitlements
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY entitlements_select_own ON public.entitlements
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY entitlements_insert_own ON public.entitlements
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY entitlements_update_own ON public.entitlements
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY entitlements_delete_own ON public.entitlements
  FOR DELETE USING (auth.uid() = user_id);

-- 13. Push Tokens (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.push_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  token text NOT NULL,
  platform text NOT NULL,
  device_id text,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_user_push_token UNIQUE (user_id, token)
);
CREATE INDEX IF NOT EXISTS idx_push_tokens_user_id ON public.push_tokens(user_id);
ALTER TABLE public.push_tokens ENABLE ROW LEVEL SECURITY;

CREATE TRIGGER trg_push_tokens_updated_at
  BEFORE UPDATE ON public.push_tokens
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE POLICY push_tokens_select_own ON public.push_tokens
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY push_tokens_insert_own ON public.push_tokens
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY push_tokens_update_own ON public.push_tokens
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY push_tokens_delete_own ON public.push_tokens
  FOR DELETE USING (auth.uid() = user_id);

-- 14. Storage Assets (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.storage_assets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  bucket_id text NOT NULL,
  storage_path text NOT NULL,
  mime_type text NOT NULL,
  file_size_bytes bigint NOT NULL DEFAULT 0,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_storage_assets_user_id ON public.storage_assets(user_id);
CREATE INDEX IF NOT EXISTS idx_storage_assets_path ON public.storage_assets(bucket_id, storage_path);
ALTER TABLE public.storage_assets ENABLE ROW LEVEL SECURITY;

CREATE POLICY storage_assets_select_own ON public.storage_assets
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY storage_assets_insert_own ON public.storage_assets
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY storage_assets_update_own ON public.storage_assets
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY storage_assets_delete_own ON public.storage_assets
  FOR DELETE USING (auth.uid() = user_id);

-- 15. Audit Deletion Operations (CONFIRMED entity)
CREATE TABLE IF NOT EXISTS public.audit_deletion_operations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  operation_type text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  requested_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);
CREATE INDEX IF NOT EXISTS idx_audit_deletion_user_id ON public.audit_deletion_operations(user_id);
ALTER TABLE public.audit_deletion_operations ENABLE ROW LEVEL SECURITY;

CREATE POLICY audit_deletion_select_own ON public.audit_deletion_operations
  FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY audit_deletion_insert_own ON public.audit_deletion_operations
  FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY audit_deletion_update_own ON public.audit_deletion_operations
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- ==============================================================================
-- Private Storage Buckets Configuration & Access Policies
-- ==============================================================================
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'storage') THEN
    -- Insert private storage buckets for sensitive media
    INSERT INTO storage.buckets (id, name, public)
    VALUES 
      ('meal_photos', 'meal_photos', false),
      ('medical_reports', 'medical_reports', false),
      ('voice_notes', 'voice_notes', false),
      ('data_exports', 'data_exports', false)
    ON CONFLICT (id) DO UPDATE SET public = false;

    -- Enable RLS on storage.objects if not already enabled
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

    -- Drop existing FitKarma policies if already created
    DROP POLICY IF EXISTS storage_fitkarma_select_own ON storage.objects;
    DROP POLICY IF EXISTS storage_fitkarma_insert_own ON storage.objects;
    DROP POLICY IF EXISTS storage_fitkarma_update_own ON storage.objects;
    DROP POLICY IF EXISTS storage_fitkarma_delete_own ON storage.objects;

    -- Create private owner-isolated policies
    CREATE POLICY storage_fitkarma_select_own ON storage.objects FOR SELECT
      USING (
        bucket_id IN ('meal_photos', 'medical_reports', 'voice_notes', 'data_exports')
        AND auth.uid()::text = (storage.foldername(name))[1]
      );

    CREATE POLICY storage_fitkarma_insert_own ON storage.objects FOR INSERT
      WITH CHECK (
        bucket_id IN ('meal_photos', 'medical_reports', 'voice_notes', 'data_exports')
        AND auth.uid()::text = (storage.foldername(name))[1]
      );

    CREATE POLICY storage_fitkarma_update_own ON storage.objects FOR UPDATE
      USING (
        bucket_id IN ('meal_photos', 'medical_reports', 'voice_notes', 'data_exports')
        AND auth.uid()::text = (storage.foldername(name))[1]
      );

    CREATE POLICY storage_fitkarma_delete_own ON storage.objects FOR DELETE
      USING (
        bucket_id IN ('meal_photos', 'medical_reports', 'voice_notes', 'data_exports')
        AND auth.uid()::text = (storage.foldername(name))[1]
      );
  END IF;
END $$;

-- ==============================================================================
-- Cascading Erasure Foundation: delete_user_data(target_user_id)
-- ==============================================================================
CREATE OR REPLACE FUNCTION public.delete_user_data(target_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, storage, pg_temp
AS $$
DECLARE
  v_caller_role text;
BEGIN
  -- Determine caller role from JWT claim
  BEGIN
    v_caller_role := current_setting('request.jwt.claims', true)::jsonb->>'role';
  EXCEPTION WHEN OTHERS THEN
    v_caller_role := NULL;
  END;

  -- Security check: caller must be target user OR service_role
  IF auth.uid() IS NOT NULL AND auth.uid() <> target_user_id AND v_caller_role <> 'service_role' THEN
    RAISE EXCEPTION 'Unauthorized: cannot delete data of another user';
  END IF;

  -- 1. Log erasure request in audit_deletion_operations
  INSERT INTO public.audit_deletion_operations (
    user_id,
    operation_type,
    status,
    details,
    requested_at
  )
  VALUES (
    target_user_id,
    'erasure_request',
    'processing',
    jsonb_build_object('initiated_by', coalesce(auth.uid()::text, v_caller_role, 'system')),
    now()
  );

  -- 2. Delete user data across all user-owned product tables
  DELETE FROM public.food_logs WHERE user_id = target_user_id;
  DELETE FROM public.workouts WHERE user_id = target_user_id;
  DELETE FROM public.sleep_recovery_logs WHERE user_id = target_user_id;
  DELETE FROM public.health_observations WHERE user_id = target_user_id;
  DELETE FROM public.habits WHERE user_id = target_user_id;
  DELETE FROM public.medications WHERE user_id = target_user_id;
  DELETE FROM public.recipes WHERE user_id = target_user_id;
  DELETE FROM public.cooking_multipliers WHERE user_id = target_user_id AND is_system = false;
  DELETE FROM public.food_catalog WHERE user_id = target_user_id AND is_system = false;
  DELETE FROM public.family_health_relationships WHERE user_id = target_user_id OR related_user_id = target_user_id;
  DELETE FROM public.entitlements WHERE user_id = target_user_id;
  DELETE FROM public.push_tokens WHERE user_id = target_user_id;
  DELETE FROM public.storage_assets WHERE user_id = target_user_id;
  DELETE FROM public.profiles WHERE user_id = target_user_id;

  -- 3. Delete files from private storage buckets if storage schema is mounted
  IF EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'storage') THEN
    DELETE FROM storage.objects
    WHERE bucket_id IN ('meal_photos', 'medical_reports', 'voice_notes', 'data_exports')
      AND (storage.foldername(name))[1] = target_user_id::text;
  END IF;

  -- 4. Mark audit deletion operation as completed
  UPDATE public.audit_deletion_operations
  SET status = 'completed', completed_at = now()
  WHERE user_id = target_user_id
    AND operation_type = 'erasure_request'
    AND status = 'processing';

END;
$$;
