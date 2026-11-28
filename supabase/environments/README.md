# FitKarma Multi-Environment Separation Architecture

FitKarma enforces strict separation of environments to guarantee user privacy, prevent production data contamination, and eliminate credential leakage.

## Environments

| Environment | Purpose | Database Host | Credentials & Secrets | Client Access |
|---|---|---|---|---|
| **Local / Dev** | Developer workstation & local emulator | Docker (`supabase start`) on localhost:54322 | Dummy well-known keys (`supabase/.env.local.example`) | Full access to local emulator |
| **CI** | Automated pull request validation & pgTAP tests | Ephemeral GitHub Actions container | Temporary runner secrets | Runner-only access |
| **Staging** | Pre-release QA, testing, & smoke verification | Dedicated cloud Supabase project (`fitkarma-staging`) | Managed via GitHub Secrets | QA builds only |
| **Production** | Live end-user system | Dedicated high-availability Supabase project (`fitkarma-prod`) | Hardware KMS / Vault protected | Public Anon key only |

## Secret Isolation Rules

1. **Client Isolation**:
   The Flutter client mobile application bundle (`fitkarma`) must NEVER contain or receive the `SUPABASE_SERVICE_ROLE_KEY`, `RAZORPAY_KEY_SECRET`, or `GROQ_API_KEY`.
2. **Database Permissions**:
   The service role key bypasses Row Level Security (RLS) entirely. It is restricted strictly to server-side Edge Functions and automated cron maintenance jobs.
3. **Seed Restrictions**:
   Seed data fixtures (`supabase/seed.sql`) are hard-blocked from running against any database reporting `app.environment = 'production'`.

