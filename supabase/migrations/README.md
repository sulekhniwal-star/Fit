# FitKarma Database Migrations Convention

All database changes in FitKarma are strictly managed through versioned SQL migrations.
Manual database schema mutations in remote environments are strictly forbidden.

## Migration File Naming Convention

Migration files reside in `supabase/migrations/` and must follow the format:

```text
<YYYYMMDDHHMMSS>_<snake_case_description>.sql
```

Example:
- `20261104000000_init_supabase_workspace.sql`
- `20261104000001_baseline_schema_and_rls.sql`

Timestamps must be monotonically increasing and reflect UTC time.

## Rules & Security Standards

1. **Universal Row Level Security (RLS)**:
   Every newly created table in the `public` schema must explicitly enable RLS:
   ```sql
   ALTER TABLE public.<table_name> ENABLE ROW LEVEL SECURITY;
   ALTER TABLE public.<table_name> FORCE ROW LEVEL SECURITY;
   ```
2. **Owner-Only Isolation**:
   Every user-owned table must reference `auth.users(id)` with `ON DELETE CASCADE` and declare owner policies:
   ```sql
   CREATE POLICY "<table_name>_owner_all"
     ON public.<table_name>
     FOR ALL
     TO authenticated
     USING (auth.uid() = user_id)
     WITH CHECK (auth.uid() = user_id);
   ```
3. **Default-Deny Anonymous Access**:
   Zero permissive anonymous (`anon`) policies are permitted unless explicitly documented as a public catalog (e.g. read-only standard Indian food recipes).
4. **Non-Destructive Deployments**:
   Avoid un-guarded `DROP TABLE` or `DROP COLUMN` statements without prior migration deprecation phases.
5. **CI Automated Linting**:
   Every PR executes `node scripts/db_migration_lint.js` to validate timestamp monotonicity, schema syntax, and RLS requirements.

