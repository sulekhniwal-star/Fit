import { describe, it } from "node:test";
import assert from "node:assert/strict";

import { FK_ERROR_CODES, FitKarmaError } from "../_shared/errors.ts";
import {
  InMemoryIdempotencyStore,
  executeIdempotent,
} from "../_shared/idempotency.ts";
import {
  DEFAULT_OPEN_DECISION_POLICIES,
  InMemoryRateLimiter,
  OpenDecisionRateLimiter,
  RATE_LIMIT_BUCKETS,
} from "../_shared/rate_limit.ts";
import { verifySignedWebhook } from "../_shared/webhook.ts";

async function signHmac(
  secret: string,
  body: string,
  encoding: "hex" | "base64" = "hex",
): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(body)),
  );
  if (encoding === "base64") {
    let bin = "";
    for (const b of sig) bin += String.fromCharCode(b);
    return btoa(bin);
  }
  return Array.from(sig)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

describe("Idempotency-Key Storage & Replay Helper", () => {
  it("executes once and replays stored response on duplicate key + matching payload", async () => {
    const store = new InMemoryIdempotencyStore();
    let executions = 0;

    const first = await executeIdempotent({
      store,
      scope: "food_logs:user-1",
      idempotencyKey: "key-abc",
      payload: { b: 2, a: 1 },
      handler: async () => {
        executions++;
        return { data: { log_id: "log-1" }, warnings: ["none"], statusCode: 201 };
      },
    });

    assert.equal(first.replayed, false);
    assert.equal(first.statusCode, 201);
    assert.deepEqual(first.data, { log_id: "log-1" });

    // Key order differs in payload, canonical hash should still match
    const second = await executeIdempotent({
      store,
      scope: "food_logs:user-1",
      idempotencyKey: "key-abc",
      payload: { a: 1, b: 2 },
      handler: async () => {
        executions++;
        return { data: { log_id: "log-2" } };
      },
    });

    assert.equal(second.replayed, true);
    assert.equal(second.statusCode, 201);
    assert.deepEqual(second.data, { log_id: "log-1" });
    assert.equal(executions, 1);
  });

  it("throws FK-3003 when the same idempotency_key is reused with a different payload", async () => {
    const store = new InMemoryIdempotencyStore();
    await executeIdempotent({
      store,
      scope: "payments:user-1",
      idempotencyKey: "pay-1",
      payload: { amount: 499 },
      handler: async () => ({ data: { ok: true } }),
    });

    await assert.rejects(
      () =>
        executeIdempotent({
          store,
          scope: "payments:user-1",
          idempotencyKey: "pay-1",
          payload: { amount: 999 },
          handler: async () => ({ data: { ok: true } }),
        }),
      (err: unknown) =>
        err instanceof FitKarmaError &&
        err.code === FK_ERROR_CODES.CONFLICT_RECONCILIATION,
    );
  });

  it("releases the key if the handler throws so transient errors can be retried", async () => {
    const store = new InMemoryIdempotencyStore();
    await assert.rejects(() =>
      executeIdempotent({
        store,
        scope: "sync:user-1",
        idempotencyKey: "sync-1",
        payload: { batch: 1 },
        handler: async () => {
          throw new FitKarmaError(FK_ERROR_CODES.SYNC_TRANSIENT);
        },
      }),
    );

    const retry = await executeIdempotent({
      store,
      scope: "sync:user-1",
      idempotencyKey: "sync-1",
      payload: { batch: 1 },
      handler: async () => ({ data: { synced: true } }),
    });
    assert.equal(retry.replayed, false);
    assert.deepEqual(retry.data, { synced: true });
  });
});

describe("Provider-Agnostic Signed Webhook Verification", () => {
  it("verifies hex HMAC-SHA256 webhook signatures and extracts event_id", async () => {
    const secret = "whsec_test_12345";
    const body = JSON.stringify({ event_id: "evt_001", event: "payment.captured" });
    const sig = await signHmac(secret, body, "hex");

    const req = new Request("https://edge.fitkarma.local/webhooks/provider", {
      method: "POST",
      headers: { "x-provider-signature": sig },
      body,
    });

    const verified = await verifySignedWebhook<{ event_id: string; event: string }>(req, {
      secret,
      signatureHeader: "x-provider-signature",
    });

    assert.equal(verified.eventId, "evt_001");
    assert.equal(verified.payload.event, "payment.captured");
  });

  it("verifies prefixed base64 signatures and timestamp replay window", async () => {
    const secret = "whatsapp_app_secret";
    const body = JSON.stringify({ id: "wamid.123", entry: [] });
    const sig = await signHmac(secret, body, "base64");
    const nowMs = 1_700_000_000_000;

    const req = new Request("https://edge.fitkarma.local/webhooks/whatsapp", {
      method: "POST",
      headers: {
        "x-hub-signature-256": `sha256=${sig}`,
        "x-webhook-timestamp": String(Math.floor(nowMs / 1000) - 30),
      },
      body,
    });

    const verified = await verifySignedWebhook(req, {
      secret,
      signatureHeader: "x-hub-signature-256",
      signaturePrefix: "sha256=",
      encoding: "base64",
      timestampHeader: "x-webhook-timestamp",
      maxAgeSeconds: 300,
      nowMs: () => nowMs,
    });
    assert.equal(verified.eventId, "wamid.123");
  });

  it("rejects invalid signatures or stale timestamps with FK-5002", async () => {
    const secret = "whsec_test_12345";
    const body = JSON.stringify({ id: "evt_bad" });

    const badSigReq = new Request("https://edge.fitkarma.local/webhooks/provider", {
      method: "POST",
      headers: { "x-provider-signature": "deadbeef" },
      body,
    });
    await assert.rejects(
      () =>
        verifySignedWebhook(badSigReq, {
          secret,
          signatureHeader: "x-provider-signature",
        }),
      (err: unknown) =>
        err instanceof FitKarmaError &&
        err.code === FK_ERROR_CODES.PAYMENT_VERIFICATION_FAILED,
    );

    const validSig = await signHmac(secret, body, "hex");
    const staleReq = new Request("https://edge.fitkarma.local/webhooks/provider", {
      method: "POST",
      headers: {
        "x-provider-signature": validSig,
        "x-webhook-timestamp": "1000",
      },
      body,
    });
    await assert.rejects(
      () =>
        verifySignedWebhook(staleReq, {
          secret,
          signatureHeader: "x-provider-signature",
          timestampHeader: "x-webhook-timestamp",
          maxAgeSeconds: 60,
          nowMs: () => 2_000_000,
        }),
      (err: unknown) =>
        err instanceof FitKarmaError &&
        err.code === FK_ERROR_CODES.PAYMENT_VERIFICATION_FAILED,
    );
  });
});

describe("Rate-Limit Bucket Interface (OPEN DECISION)", () => {
  it("exposes all 6 required buckets with OPEN_DECISION default policies", async () => {
    assert.deepEqual([...RATE_LIMIT_BUCKETS], [
      "auth",
      "ai",
      "whatsapp",
      "data_export",
      "sync",
      "payment",
    ]);

    const limiter = new OpenDecisionRateLimiter();
    for (const bucket of RATE_LIMIT_BUCKETS) {
      assert.equal(DEFAULT_OPEN_DECISION_POLICIES[bucket].status, "OPEN_DECISION");
      const decision = await limiter.consume(bucket, "user-1");
      assert.equal(decision.allowed, true);
      assert.equal(decision.policyStatus, "OPEN_DECISION");
      assert.equal(decision.remaining, null);
    }
  });

  it("enforces configured bucket limits and resets after window", async () => {
    let clock = 10_000;
    const limiter = new InMemoryRateLimiter(
      {
        ai: {
          bucket: "ai",
          limit: 2,
          windowSeconds: 60,
          status: "CONFIGURED",
        },
      },
      () => clock,
    );

    const d1 = await limiter.consume("ai", "user-1");
    assert.equal(d1.allowed, true);
    assert.equal(d1.remaining, 1);

    const d2 = await limiter.consume("ai", "user-1");
    assert.equal(d2.allowed, true);
    assert.equal(d2.remaining, 0);

    const d3 = await limiter.consume("ai", "user-1");
    assert.equal(d3.allowed, false);
    assert.ok(d3.retryAfterSeconds && d3.retryAfterSeconds >= 1);

    // Unconfigured bucket remains OPEN_DECISION
    const dAuth = await limiter.consume("auth", "user-1");
    assert.equal(dAuth.allowed, true);
    assert.equal(dAuth.policyStatus, "OPEN_DECISION");

    // Advance past 60s window
    clock += 61_000;
    const d4 = await limiter.consume("ai", "user-1");
    assert.equal(d4.allowed, true);
  });
});
