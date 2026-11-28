# FitKarma Seed Data Conventions

The `supabase/seeds/` directory holds modular seed data fixtures for local development, integration testing, and CI verification.

## Conventions

1. **Synthetic Data Only**:
   All seed data must be 100% synthetically generated. Under zero circumstances may real user emails, phone numbers, health records, or biometric data be committed.
2. **Standard Identifiers**:
   - Mock User IDs must use fixed, predictable UUIDs (e.g. `00000000-0000-0000-0000-000000000001`).
   - Mock test names and usernames must carry the prefix `TEST_` or `MOCK_` (e.g. `TEST_Arjun_Sharma`).
   - Test phone numbers must use dummy ranges (e.g. `+919999900001`).
3. **Modular Organization**:
   - `00_auth_users.sql`: Mock auth accounts.
   - `01_food_catalog.sql`: Standard Indian food recipes and portion multipliers.
   - `02_sample_vitals.sql`: Sample heart rate, steps, and glucose logs for local UI verification.
4. **Production Protection**:
   `supabase/seed.sql` checks the PostgreSQL `app.environment` setting. Attempting to run seeds in production halts execution immediately with an exception.

