import { describe, it } from "node:test";
import assert from "node:assert/strict";

import {
  createSupabaseAuthVerifier,
  extractBearerToken,
  requireAuth,
} from "../_shared/auth.ts";
import {
  type EnvProvider,
  ScopedCredentialProvider,
  getPublicSupabaseConfig,
  getServiceRoleKey,
  redactSensitive,
} from "../_shared/credentials.ts";
import { FK_ERROR_CODES, FitKarmaError } from "../_shared/errors.ts";

function makeEnv(values: Record<string, string>): EnvProvider {
  return {
    get(key: string) {
      return values[key];
    },
  };
}

describe("Least-Privilege Credential Handling", () => {
  it("allows declared public scope and blocks undeclared service_role scope", () => {
    const env = makeEnv({
      APP_ENVIRONMENT: "local",
      SUPABASE_URL: "http://127.0.0.1:54321",
      SUPABASE_ANON_KEY: "anon-key-123",
      SUPABASE_SERVICE_ROLE_KEY: "service-secret-456",
    });

    const publicCreds = new ScopedCredentialProvider(["public"], env);
    const pub = getPublicSupabaseConfig(publicCreds);
    assert.equal(pub.url, "http://127.0.0.1:54321");
    assert.equal(pub.anonKey, "anon-key-123");

    assert.throws(
      () => getServiceRoleKey(publicCreds),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.ACCESS_DENIED,
    );

    const adminCreds = new ScopedCredentialProvider(["public", "service_role"], env);
    assert.equal(getServiceRoleKey(adminCreds), "service-secret-456");
  });

  it("redacts Bearer tokens, JWTs, and known secrets", () => {
    const raw =
      "Auth failed for Bearer abc.def.ghi token eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig123 secret=razorpay_live_999";
    const redacted = redactSensitive(raw, ["razorpay_live_999"]);
    assert.ok(!redacted.includes("abc.def.ghi"));
    assert.ok(!redacted.includes("sig123"));
    assert.ok(!redacted.includes("razorpay_live_999"));
    assert.ok(redacted.includes("[REDACTED]"));
  });
});

describe("JWT / Auth Verification Helper", () => {
  it("extracts Bearer token and rejects missing/malformed Authorization headers with FK-1001", () => {
    const missing = new Request("https://edge.fitkarma.local/test");
    assert.throws(
      () => extractBearerToken(missing),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.AUTH_REQUIRED,
    );

    const malformed = new Request("https://edge.fitkarma.local/test", {
      headers: { Authorization: "Basic dXNlcjpwYXNz" },
    });
    assert.throws(
      () => extractBearerToken(malformed),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.AUTH_REQUIRED,
    );

    const valid = new Request("https://edge.fitkarma.local/test", {
      headers: { Authorization: "Bearer jwt-token-123" },
    });
    assert.equal(extractBearerToken(valid), "jwt-token-123");
  });

  it("verifies JWT via Supabase Auth endpoint using anon key and enforces app_metadata role", async () => {
    let seenApiKey = "";
    let seenAuth = "";
    const mockFetch: typeof fetch = async (_input, init) => {
      const headers = new Headers(init?.headers);
      seenApiKey = headers.get("apikey") ?? "";
      seenAuth = headers.get("Authorization") ?? "";
      return new Response(
        JSON.stringify({
          id: "user-uuid-1",
          email: "asha@fitkarma.in",
          role: "authenticated",
          app_metadata: { role: "family_admin" },
        }),
        { status: 200, headers: { "content-type": "application/json" } },
      );
    };

    const verifier = createSupabaseAuthVerifier(
      "http://127.0.0.1:54321",
      "anon-public-key",
      mockFetch,
    );

    const req = new Request("https://edge.fitkarma.local/test", {
      headers: { Authorization: "Bearer user-jwt-xyz" },
    });

    const user = await requireAuth(req, verifier, { requiredAppRole: "family_admin" });
    assert.equal(user.id, "user-uuid-1");
    assert.equal(seenApiKey, "anon-public-key");
    assert.equal(seenAuth, "Bearer user-jwt-xyz");

    await assert.rejects(
      () => requireAuth(req, verifier, { requiredAppRole: "super_admin" }),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.ACCESS_DENIED,
    );
  });

  it("returns FK-1001 when verifier returns 401/null", async () => {
    const mockFetch: typeof fetch = async () =>
      new Response(JSON.stringify({ error: "invalid_jwt" }), { status: 401 });
    const verifier = createSupabaseAuthVerifier(
      "http://127.0.0.1:54321",
      "anon-public-key",
      mockFetch,
    );

    const req = new Request("https://edge.fitkarma.local/test", {
      headers: { Authorization: "Bearer expired-jwt" },
    });

    await assert.rejects(
      () => requireAuth(req, verifier),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.AUTH_REQUIRED,
    );
  });
});
