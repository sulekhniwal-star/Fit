import { describe, it } from "node:test";
import assert from "node:assert/strict";

import {
  errorResponse,
  parseRequestEnvelope,
  successResponse,
} from "../_shared/envelope.ts";
import {
  ERROR_METADATA,
  FK_ERROR_CODES,
  FitKarmaError,
  normalizeError,
} from "../_shared/errors.ts";

describe("Request & Response Envelopes", () => {
  it("parses a valid request envelope with request_id, idempotency_key, and payload", async () => {
    const req = new Request("https://edge.fitkarma.local/test", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        request_id: "req-123",
        idempotency_key: "idem-456",
        payload: { item: "idli", qty: 2 },
      }),
    });

    const env = await parseRequestEnvelope<{ item: string; qty: number }>(req);
    assert.equal(env.request_id, "req-123");
    assert.equal(env.idempotency_key, "idem-456");
    assert.deepEqual(env.payload, { item: "idli", qty: 2 });
  });

  it("rejects missing request_id or missing payload with FK-2001", async () => {
    const missingReqId = new Request("https://edge.fitkarma.local/test", {
      method: "POST",
      body: JSON.stringify({ payload: {} }),
    });
    await assert.rejects(
      () => parseRequestEnvelope(missingReqId),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.VALIDATION,
    );

    const missingPayload = new Request("https://edge.fitkarma.local/test", {
      method: "POST",
      body: JSON.stringify({ request_id: "req-1" }),
    });
    await assert.rejects(
      () => parseRequestEnvelope(missingPayload),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.VALIDATION,
    );
  });

  it("enforces or auto-generates idempotency_key based on options", async () => {
    const req1 = new Request("https://edge.fitkarma.local/test", {
      method: "POST",
      body: JSON.stringify({ request_id: "req-1", payload: {} }),
    });
    await assert.rejects(
      () => parseRequestEnvelope(req1, { requireIdempotencyKey: true }),
      (err: unknown) =>
        err instanceof FitKarmaError && err.code === FK_ERROR_CODES.VALIDATION,
    );

    const req2 = new Request("https://edge.fitkarma.local/test", {
      method: "POST",
      body: JSON.stringify({ request_id: "req-2", payload: {} }),
    });
    const env2 = await parseRequestEnvelope(req2, {
      requireIdempotencyKey: true,
      autoGenerateIdempotencyKey: true,
    });
    assert.ok(env2.idempotency_key && env2.idempotency_key.length > 0);
  });

  it("formats successResponse with request_id, data, warnings, error: null", async () => {
    const res = successResponse("req-ok", { count: 3 }, ["partial_cache"], 201);
    assert.equal(res.status, 201);
    assert.equal(res.headers.get("x-request-id"), "req-ok");
    const json = await res.json();
    assert.deepEqual(json, {
      request_id: "req-ok",
      data: { count: 3 },
      warnings: ["partial_cache"],
      error: null,
    });
  });

  it("formats errorResponse using FK-xxxx envelope and redacts unknown internal errors", async () => {
    const secretLeak = new Error("pg password=supersecret stack trace");
    const res = errorResponse("req-err", secretLeak);
    assert.equal(res.status, 500);
    const json = await res.json();
    assert.equal(json.request_id, "req-err");
    assert.equal(json.data, null);
    assert.deepEqual(json.warnings, []);
    assert.equal(json.error.code, FK_ERROR_CODES.UNKNOWN_INTERNAL);
    assert.equal(json.error.retryable, false);
    assert.equal(json.error.request_id, "req-err");
    assert.ok(!json.error.message.includes("supersecret"));
  });

  it("defines metadata for every FK-xxxx code in Brain/error_handling.md", () => {
    for (const code of Object.values(FK_ERROR_CODES)) {
      const meta = ERROR_METADATA[code];
      assert.ok(meta, `Missing metadata for ${code}`);
      assert.ok(meta.httpStatus >= 200 && meta.httpStatus < 600);
      assert.equal(typeof meta.retryable, "boolean");
      assert.ok(meta.defaultMessage.length > 0);
    }
    const normalized = normalizeError(new FitKarmaError(FK_ERROR_CODES.SYNC_TRANSIENT));
    assert.equal(normalized.retryable, true);
  });
});
