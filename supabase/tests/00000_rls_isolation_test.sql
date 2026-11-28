-- ==============================================================================
-- FitKarma pgTAP RLS Isolation Test Suite (TASK 012B)
-- Description: Validates universal default-deny Row Level Security,
--              user isolation (User A cannot read User B), anon rejection,
--              system catalog visibility, and cascading erasure authorization.
-- ==============================================================================

BEGIN;

-- pgTAP plan: 22 assertions
SELECT plan(22);

-- ------------------------------------------------------------------------------
-- 1. Verify RLS is enabled on all 15 baseline tables
-- ------------------------------------------------------------------------------
SELECT table_has_rls('public', 'profiles', 'public.profiles must have RLS enabled');
SELECT table_has_rls('public', 'food_catalog', 'public.food_catalog must have RLS enabled');
SELECT table_has_rls('public', 'recipes', 'public.recipes must have RLS enabled');
SELECT table_has_rls('public', 'cooking_multipliers', 'public.cooking_multipliers must have RLS enabled');
SELECT table_has_rls('public', 'health_observations', 'public.health_observations must have RLS enabled');
SELECT table_has_rls('public', 'food_logs', 'public.food_logs must have RLS enabled');
SELECT table_has_rls('public', 'workouts', 'public.workouts must have RLS enabled');
SELECT table_has_rls('public', 'sleep_recovery_logs', 'public.sleep_recovery_logs must have RLS enabled');
SELECT table_has_rls('public', 'habits', 'public.habits must have RLS enabled');
SELECT table_has_rls('public', 'medications', 'public.medications must have RLS enabled');
SELECT table_has_rls('public', 'family_health_relationships', 'public.family_health_relationships must have RLS enabled');
SELECT table_has_rls('public', 'entitlements', 'public.entitlements must have RLS enabled');
SELECT table_has_rls('public', 'push_tokens', 'public.push_tokens must have RLS enabled');
SELECT table_has_rls('public', 'storage_assets', 'public.storage_assets must have RLS enabled');
SELECT table_has_rls('public', 'audit_deletion_operations', 'public.audit_deletion_operations must have RLS enabled');

-- ------------------------------------------------------------------------------
-- 2. Verify functions exist
-- ------------------------------------------------------------------------------
SELECT has_function('public', 'delete_user_data', ARRAY['uuid'], 'public.delete_user_data(uuid) must exist');

-- ------------------------------------------------------------------------------
-- 3. Setup test fixtures: Mock users in auth.users
-- ------------------------------------------------------------------------------
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES 
  ('00000000-0000-0000-0000-000000000001'::uuid, 'usera@fitkarma.in', '{"name":"User A"}'::jsonb),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'userb@fitkarma.in', '{"name":"User B"}'::jsonb)
ON CONFLICT (id) DO NOTHING;

-- Populate data as service_role / superuser for User A
INSERT INTO public.profiles (user_id, display_name, locale)
VALUES ('00000000-0000-0000-0000-000000000001'::uuid, 'Aarav Sharma', 'hi')
ON CONFLICT (user_id) DO NOTHING;

INSERT INTO public.health_observations (user_id, metric_type, value_numeric, unit)
VALUES ('00000000-0000-0000-0000-000000000001'::uuid, 'glucose', 95.0, 'mg/dL');

INSERT INTO public.food_catalog (id, user_id, name, is_system)
VALUES 
  ('11111111-1111-1111-1111-111111111111'::uuid, NULL, 'Moong Dal Khichdi (System)', true),
  ('22222222-2222-2222-2222-222222222222'::uuid, '00000000-0000-0000-0000-000000000001'::uuid, 'Aarav Homemade Paneer', false)
ON CONFLICT (id) DO NOTHING;

-- ------------------------------------------------------------------------------
-- 4. Test Anonymous Access Rejection (anon role cannot read profiles)
-- ------------------------------------------------------------------------------
SET LOCAL ROLE anon;
SET LOCAL "request.jwt.claims" = '{"role": "anon"}';

SELECT is_empty(
  'SELECT * FROM public.profiles',
  'Anonymous role cannot read any profile records'
);

SELECT is_empty(
  'SELECT * FROM public.health_observations',
  'Anonymous role cannot read health observations'
);

-- ------------------------------------------------------------------------------
-- 5. Test Authenticated User B isolation from User A
-- ------------------------------------------------------------------------------
SET LOCAL ROLE authenticated;
SET LOCAL "request.jwt.claims" = '{"sub": "00000000-0000-0000-0000-000000000002", "role": "authenticated"}';

SELECT is_empty(
  'SELECT * FROM public.profiles WHERE user_id = ''00000000-0000-0000-0000-000000000001''::uuid',
  'User B cannot select User A profile'
);

SELECT is_empty(
  'SELECT * FROM public.health_observations WHERE user_id = ''00000000-0000-0000-0000-000000000001''::uuid',
  'User B cannot select User A health observations'
);

-- ------------------------------------------------------------------------------
-- 6. Test System Food Catalog visibility vs Personal items
-- ------------------------------------------------------------------------------
SELECT results_eq(
  'SELECT name FROM public.food_catalog WHERE is_system = true',
  ARRAY['Moong Dal Khichdi (System)'::text],
  'Authenticated users can read system food catalog entries'
);

SELECT is_empty(
  'SELECT * FROM public.food_catalog WHERE user_id = ''00000000-0000-0000-0000-000000000001''::uuid',
  'User B cannot see User A custom food catalog entries'
);

-- ------------------------------------------------------------------------------
-- 7. Test delete_user_data authorization check
-- ------------------------------------------------------------------------------
SELECT throws_ok(
  'SELECT public.delete_user_data(''00000000-0000-0000-0000-000000000001''::uuid)',
  'Unauthorized: cannot delete data of another user',
  'User B cannot invoke delete_user_data on User A'
);

-- ------------------------------------------------------------------------------
-- Finish test plan & rollback test fixtures
-- ------------------------------------------------------------------------------
SELECT * FROM finish();
ROLLBACK;
