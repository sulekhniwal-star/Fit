# FitKarma Supabase Backend Workspace

This directory contains the complete backend infrastructure configuration, versioned database migrations, seed fixtures, and environment guidelines for FitKarma.

## Directory Structure

```text
supabase/
├── config.toml           # Supabase CLI configuration (ports, auth, storage, studio)
├── migrations/           # Versioned, monotonically ascending migration scripts
│   ├── README.md         # Migration rules, naming format, and RLS requirements
│   └── 20261104000000_init_supabase_workspace.sql
├── seeds/                # Modular synthetic mock test data
│   └── README.md         # Synthetic data rules and naming conventions
├── seed.sql              # Entrypoint seed file with production safety guard
├── environments/         # Multi-environment separation guidelines
│   └── README.md
├── .env.local.example    # Local development environment template
├── .env.staging.example  # Staging environment template
└── .env.production.example # Production environment template
```

## Local Development Quickstart

1. Ensure Docker Desktop is running on your workstation.
2. Install the Supabase CLI:
   ```bash
   npm install -g supabase
   ```
3. Start the local stack:
   ```bash
   supabase start
   ```
4. Check running services:
   - Supabase Studio: `http://localhost:54323`
   - API URL: `http://localhost:54321`
   - Inbucket (Email): `http://localhost:54324`
5. Apply migrations and seed data:
   ```bash
   supabase db reset
   ```
6. Validate migrations in CI:
   ```bash
   node scripts/db_migration_lint.js
   ```

