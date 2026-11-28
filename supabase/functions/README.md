# FitKarma Supabase Edge Functions

Shared Deno/TypeScript foundation for FitKarma Edge Functions per `Brain/api_contract.md`, `Brain/error_handling.md`, and `Brain/security.md`.

## Shared Modules (`_shared/`)

- `errors.ts`: `FK-xxxx` error taxonomy, `FitKarmaError`, and safe `ErrorEnvelope` serialization.
- `envelope.ts`: Standard `RequestEnvelope` (`request_id`, `idempotency_key`, `payload`) parser and `ResponseEnvelope` (`request_id`, `data`, `warnings`, `error`) builders.
- `credentials.ts`: Least-privilege `ScopedCredentialProvider` and secret redaction utilities.
- `auth.ts`: Bearer JWT extraction, Supabase Auth verification, and `app_metadata` role enforcement.
- `idempotency.ts`: Idempotency-key storage/replay helper with payload hash conflict detection (`FK-3003`).
- `webhook.ts`: Provider-agnostic HMAC-SHA256/SHA-512 signed-webhook verification with constant-time comparison and optional timestamp replay window.
- `rate_limit.ts`: Bucketed rate-limit interface (`auth`, `ai`, `whatsapp`, `data_export`, `sync`, `payment`) with thresholds marked `OPEN DECISION`.

## Functions

- `health-check/`: The only active Edge Function in the baseline scaffold. All concrete feature routes in `Brain/api_contract.md` remain **PROPOSED** until their respective feature tasks.

## Testing

```bash
# With Deno installed:
deno test --allow-env supabase/functions/tests

# Or with Node.js >= 22 (native TypeScript test runner):
node --test supabase/functions/tests/*.test.ts
```
