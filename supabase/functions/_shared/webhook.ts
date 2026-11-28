/**
 * Provider-agnostic signed-webhook verification helper for FitKarma Edge Functions.
 *
 * Aligns with Brain/api_contract.md & Brain/security.md:
 * - Verifies HMAC signatures over raw request bytes using Web Crypto API.
 * - Uses constant-time comparison to prevent timing side-channels.
 * - Supports optional timestamp freshness checks against replay attacks.
 */

import { type FKErrorCode, FK_ERROR_CODES, FitKarmaError } from "./errors.ts";

export interface WebhookVerifyOptions {
  /** Shared webhook signing secret (kept server-side). */
  secret: string;
  /** Header carrying the signature (case-insensitive). */
  signatureHeader: string;
  /** Hash algorithm for HMAC (default SHA-256). */
  algorithm?: "SHA-256" | "SHA-512";
  /** Encoding of the signature header value (default hex). */
  encoding?: "hex" | "base64";
  /** Optional prefix on the signature header (e.g. "sha256="). */
  signaturePrefix?: string;
  /** Optional header carrying a Unix epoch timestamp (seconds). */
  timestampHeader?: string;
  /** Maximum allowed age of the timestamp in seconds (default 300s when timestampHeader is set). */
  maxAgeSeconds?: number;
  /** Current time provider in ms for deterministic testing. */
  nowMs?: () => number;
  /** Error code to throw on signature mismatch (default FK-5002). */
  errorCode?: FKErrorCode;
}

export interface VerifiedWebhook<TPayload = Record<string, unknown>> {
  rawBody: string;
  payload: TPayload;
  eventId?: string;
}

function hexToBytes(hex: string): Uint8Array | null {
  if (hex.length === 0 || hex.length % 2 !== 0 || !/^[0-9a-fA-F]+$/.test(hex)) {
    return null;
  }
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) {
    bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return bytes;
}

function base64ToBytes(b64: string): Uint8Array | null {
  try {
    const bin = atob(b64);
    const bytes = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) {
      bytes[i] = bin.charCodeAt(i);
    }
    return bytes;
  } catch {
    return null;
  }
}

/**
 * Constant-time byte array comparison.
 */
export function constantTimeEqual(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff === 0;
}

/**
 * Verifies a signed webhook request and parses its JSON payload.
 */
export async function verifySignedWebhook<TPayload = Record<string, unknown>>(
  req: Request,
  options: WebhookVerifyOptions,
): Promise<VerifiedWebhook<TPayload>> {
  const errCode = options.errorCode ?? FK_ERROR_CODES.PAYMENT_VERIFICATION_FAILED;

  if (!options.secret) {
    throw new FitKarmaError(FK_ERROR_CODES.UNKNOWN_INTERNAL, {
      message: "Webhook verification secret is not configured.",
    });
  }

  const rawSigHeader = req.headers.get(options.signatureHeader)?.trim();
  if (!rawSigHeader) {
    throw new FitKarmaError(errCode, {
      message: "Missing webhook signature.",
    });
  }

  if (options.timestampHeader) {
    const tsRaw = req.headers.get(options.timestampHeader)?.trim();
    const tsSeconds = tsRaw ? Number(tsRaw) : NaN;
    if (!Number.isFinite(tsSeconds)) {
      throw new FitKarmaError(errCode, {
        message: "Missing or invalid webhook timestamp.",
      });
    }
    const nowSec = Math.floor((options.nowMs ? options.nowMs() : Date.now()) / 1000);
    const maxAge = options.maxAgeSeconds ?? 300;
    if (Math.abs(nowSec - tsSeconds) > maxAge) {
      throw new FitKarmaError(errCode, {
        message: "Webhook timestamp is outside the allowed tolerance window.",
      });
    }
  }

  let signatureValue = rawSigHeader;
  if (options.signaturePrefix) {
    if (!signatureValue.startsWith(options.signaturePrefix)) {
      throw new FitKarmaError(errCode, {
        message: "Invalid webhook signature format.",
      });
    }
    signatureValue = signatureValue.slice(options.signaturePrefix.length);
  }

  const encoding = options.encoding ?? "hex";
  const providedBytes = encoding === "base64"
    ? base64ToBytes(signatureValue)
    : hexToBytes(signatureValue);

  if (!providedBytes) {
    throw new FitKarmaError(errCode, {
      message: "Malformed webhook signature.",
    });
  }

  const rawBody = await req.text();
  const algorithm = options.algorithm ?? "SHA-256";
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(options.secret),
    { name: "HMAC", hash: algorithm },
    false,
    ["sign"],
  );
  const expectedBuffer = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(rawBody),
  );
  const expectedBytes = new Uint8Array(expectedBuffer);

  if (!constantTimeEqual(expectedBytes, providedBytes)) {
    throw new FitKarmaError(errCode, {
      message: "Webhook signature verification failed.",
    });
  }

  let payload: TPayload;
  try {
    payload = JSON.parse(rawBody) as TPayload;
  } catch {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "Webhook payload must be valid JSON.",
    });
  }

  const record = typeof payload === "object" && payload !== null
    ? (payload as Record<string, unknown>)
    : undefined;
  const eventId =
    typeof record?.id === "string"
      ? record.id
      : typeof record?.event_id === "string"
      ? record.event_id
      : undefined;

  return { rawBody, payload, eventId };
}
