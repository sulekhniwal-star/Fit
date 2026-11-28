#!/usr/bin/env node

/**
 * FitKarma Database Migration Linter (DB-001)
 *
 * Validates Supabase migrations and configuration for CI and pre-commit checks:
 * 1. Checks that supabase/config.toml exists and has valid project_id.
 * 2. Checks migration file naming: <YYYYMMDDHHMMSS>_<snake_case>.sql.
 * 3. Verifies migration timestamps are strictly monotonically increasing.
 * 4. Checks migration contents for non-emptiness and security anti-patterns:
 *    - No un-guarded DROP TABLE without IF EXISTS.
 *    - No hardcoded secrets or service role tokens.
 *    - No DISABLE ROW LEVEL SECURITY.
 * 5. Checks that supabase/seed.sql exists and contains production execution guards.
 */

const fs = require('fs');
const path = require('path');

const ROOT_DIR = path.resolve(__dirname, '..');
const SUPABASE_DIR = path.join(ROOT_DIR, 'supabase');
const MIGRATIONS_DIR = path.join(SUPABASE_DIR, 'migrations');
const CONFIG_FILE = path.join(SUPABASE_DIR, 'config.toml');
const SEED_FILE = path.join(SUPABASE_DIR, 'seed.sql');

let errors = 0;
let warnings = 0;

function logError(msg) {
  console.error(`  [ERROR] ${msg}`);
  errors++;
}

function logWarning(msg) {
  console.warn(`  [WARN] ${msg}`);
  warnings++;
}

function logOk(msg) {
  console.log(`  [OK] ${msg}`);
}

console.log('=== FitKarma Database Migration Linter (DB-001) ===\n');

// 1. Verify Supabase config.toml
if (!fs.existsSync(CONFIG_FILE)) {
  logError(`Missing configuration file: ${CONFIG_FILE}`);
} else {
  const configContent = fs.readFileSync(CONFIG_FILE, 'utf8');
  if (!configContent.includes('project_id = "fitkarma"')) {
    logError('supabase/config.toml must define project_id = "fitkarma"');
  } else {
    logOk('supabase/config.toml exists and specifies project_id = "fitkarma".');
  }
}

// 2. Verify Migrations Directory
if (!fs.existsSync(MIGRATIONS_DIR)) {
  logError(`Missing migrations directory: ${MIGRATIONS_DIR}`);
} else {
  const files = fs.readdirSync(MIGRATIONS_DIR)
    .filter(f => f.endsWith('.sql'));

  if (files.length === 0) {
    logError('No SQL migration files found in supabase/migrations/');
  } else {
    logOk(`Found ${files.length} migration file(s) in supabase/migrations/.`);

    const timestampRegex = /^(\d{14})_([a-z0-9_]+)\.sql$/;
    let lastTimestamp = '';

    files.forEach((file) => {
      const match = file.match(timestampRegex);
      if (!match) {
        logError(`Invalid migration filename format: "${file}". Expected <YYYYMMDDHHMMSS>_<snake_case>.sql`);
        return;
      }

      const timestamp = match[1];

      // Verify monotonic ordering
      if (timestamp <= lastTimestamp) {
        logError(`Migration "${file}" timestamp (${timestamp}) is not strictly greater than previous (${lastTimestamp}).`);
      }
      lastTimestamp = timestamp;

      // Verify file contents
      const filePath = path.join(MIGRATIONS_DIR, file);
      const content = fs.readFileSync(filePath, 'utf8').trim();

      if (content.length === 0) {
        logError(`Migration file "${file}" is empty.`);
        return;
      }

      // Security check: No DISABLE ROW LEVEL SECURITY
      if (/DISABLE\s+ROW\s+LEVEL\s+SECURITY/i.test(content)) {
        logError(`Migration "${file}" contains forbidden DISABLE ROW LEVEL SECURITY.`);
      }

      // Security check: No unguarded DROP TABLE
      const dropTableMatch = content.match(/DROP\s+TABLE\s+(?!IF\s+EXISTS)/i);
      if (dropTableMatch) {
        logError(`Migration "${file}" contains unguarded DROP TABLE without IF EXISTS.`);
      }

      // Security check: No hardcoded secret tokens
      if (/(?:eyJ[A-Za-z0-9-_]{20,}\.[A-Za-z0-9-_]{20,}|service_role_key|secret_key)/i.test(content)) {
        logError(`Migration "${file}" appears to contain hardcoded secret or JWT tokens.`);
      }
    });

    if (errors === 0) {
      logOk('All migration files follow timestamp format and pass security linting.');
    }
  }
}

// 3. Verify Seed File and Production Guard
if (!fs.existsSync(SEED_FILE)) {
  logError(`Missing seed entrypoint file: ${SEED_FILE}`);
} else {
  const seedContent = fs.readFileSync(SEED_FILE, 'utf8');
  if (!seedContent.includes('production')) {
    logWarning('supabase/seed.sql should explicitly check for production environment guard.');
  } else {
    logOk('supabase/seed.sql exists and includes production environment safety guard.');
  }
}

// 4. Verify Universal RLS and Schema Completeness
const TESTS_DIR = path.join(SUPABASE_DIR, 'tests');
const confirmedTables = [
  'profiles',
  'food_catalog',
  'recipes',
  'cooking_multipliers',
  'health_observations',
  'food_logs',
  'workouts',
  'sleep_recovery_logs',
  'habits',
  'medications',
  'family_health_relationships',
  'entitlements',
  'push_tokens',
  'storage_assets',
  'audit_deletion_operations',
];

const allMigrationSql = fs.readdirSync(MIGRATIONS_DIR)
  .filter(f => f.endsWith('.sql'))
  .map(f => fs.readFileSync(path.join(MIGRATIONS_DIR, f), 'utf8'))
  .join('\n');

// Check all confirmed tables are created and have RLS enabled
confirmedTables.forEach(tableName => {
  const tableCreateRegex = new RegExp(`CREATE\\s+TABLE\\s+(?:IF\\s+NOT\\s+EXISTS\\s+)?public\\.${tableName}\\b`, 'i');
  const rlsEnableRegex = new RegExp(`ALTER\\s+TABLE\\s+public\\.${tableName}\\s+ENABLE\\s+ROW\\s+LEVEL\\s+SECURITY`, 'i');

  if (!tableCreateRegex.test(allMigrationSql)) {
    logError(`Missing CREATE TABLE for confirmed entity: public.${tableName}`);
  }
  if (!rlsEnableRegex.test(allMigrationSql)) {
    logError(`Missing ENABLE ROW LEVEL SECURITY for: public.${tableName}`);
  }
});

if (errors === 0) {
  logOk(`Verified all ${confirmedTables.length} confirmed entities have RLS enabled.`);
}

// 5. Verify pgTAP Test Suite
if (!fs.existsSync(TESTS_DIR)) {
  logError(`Missing tests directory: ${TESTS_DIR}`);
} else {
  const testFiles = fs.readdirSync(TESTS_DIR).filter(f => f.endsWith('.sql'));
  if (testFiles.length === 0) {
    logError('No pgTAP test files found in supabase/tests/');
  } else {
    logOk(`Found ${testFiles.length} pgTAP test file(s) in supabase/tests/.`);
    testFiles.forEach(tf => {
      const content = fs.readFileSync(path.join(TESTS_DIR, tf), 'utf8');
      if (!content.includes('plan(') || !content.includes('finish()')) {
        logError(`Test file "${tf}" is missing standard pgTAP plan() or finish() blocks.`);
      }
    });
  }
}

// Summary
console.log(`\nDB-001 completed with ${errors} error(s) and ${warnings} warning(s).`);

if (errors > 0) {
  console.error('\nFAILED: Database migration validation checks failed.');
  process.exit(1);
} else {
  console.log('\nSUCCESS: Database migration validation passed.');
  process.exit(0);
}

