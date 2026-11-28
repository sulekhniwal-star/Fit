import { describe, it } from "node:test";
import assert from "node:assert/strict";

import { FK_ERROR_CODES } from "../_shared/errors.ts";
import { handleHealthCheck } from "../health-check/handler.ts";

describe("health-check Edge Function", () => {
  it("handles GET requests and returns standard response envelope", async () => {
    const req = new Request("https://edge.fitkarma.local/health-check", {
      method: "GET",
      headers: { "x-request-id": "hc-get-1" },
    });

    const res = await handleHealthCheck(req, {
      env: {
        get: (k) =>
          k === "APP_ENVIRONMENT"
            ? "local"
            : k === "SUPABASE_SERVICE_ROLE_KEY"
            ? "must-not-leak"
            : undefined,
      },
      now: () => new Date("2026-11-28T04:00:00.000Z"),
    });

    assert.equal(res.status, 200);
    const json = await res.json();
    assert.deepEqual(json, {
      request_id: "hc-get-1",
      data: {
        status: "ok",
        service: "fitkarma-edge",
        environment: "local",
        timestamp: "2026-11-28T04:00:00.000Z",
      },
      warnings: [],
      error: null,
    });
    assert.ok(!JSON.stringify(json).includes("must-not-leak"));
  });

  it("handles POST requests with valid request envelope", async () => {
    const req = new Request("https://edge.fitkarma.local/health-check", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        request_id: "hc-post-1",
        idempotency_key: "hc-idem-1",
        payload: {},
      }),
    });

    const res = await handleHealthCheck(req, {
      env: { get: () => undefined },
      now: () => new Date("2026-11-28T04:00:00.000Z"),
    });

    assert.equal(res.status, 200);
    const json = await res.json();
    assert.equal(json.request_id, "hc-post-1");
    assert.equal(json.data.status, "ok");
    assert.equal(json.data.environment, "unknown");
    assert.equal(json.error, null);
  });

  it("returns FK-2001 error envelope for invalid POST envelope or unsupported method", async () => {
    const badPost = new Request("https://edge.fitkarma.local/health-check", {
      method: "POST",
      headers: { "x-request-id": "hc-bad-1" },
      body: JSON.stringify({ payload: {} }),
    });
    const res1 = await handleHealthCheck(badPost, { env: { get: () => undefined } });
    assert.equal(res1.status, 400);
    const json1 = await res1.json();
    assert.equal(json1.request_id, "hc-bad-1");
    assert.equal(json1.data, null);
    assert.equal(json1.error.code, FK_ERROR_CODES.VALIDATION);

    const badMethod = new Request("https://edge.fitkarma.local/health-check", {
      method: "DELETE",
      headers: { "x-request-id": "hc-del-1" },
    });
    const res2 = await handleHealthCheck(badMethod, { env: { get: () => undefined } });
    assert.equal(res2.status, 405);
    const json2 = await res2.json();
    assert.equal(json2.error.code, FK_ERROR_CODES.VALIDATION);
  });
});
