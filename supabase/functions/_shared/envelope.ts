/**
 * FitKarma Edge Function request/response envelope helpers.
 *
 * Aligns with Brain/api_contract.md:
 * - Request envelope: { request_id, idempotency_key?, payload }
 * - Response envelope: { request_id, data, warnings, error }
 */

import {
  type ErrorEnvelope,
  FK_ERROR_CODES,
  FitKarmaError,
  normalizeError,
} from "./errors.ts";

export interface RequestEnvelope<TPayload = Record<string, unknown>> {
  request_id: string;
  idempotency_key?: string;
  payload: TPayload;
}

export interface ResponseEnvelope<TData = unknown> {
  request_id: string;
  data: TData | null;
  warnings: string[];
  error: ErrorEnvelope | null;
}

export interface ParseEnvelopeOptions {
  /** Require a non-empty idempotency_key on mutating requests. */
  requireIdempotencyKey?: boolean;
  /** Generate an idempotency_key when omitted instead of rejecting. */
  autoGenerateIdempotencyKey?: boolean;
  /** Maximum JSON body size in bytes (default 1 MiB). */
  maxBodyBytes?: number;
}

const DEFAULT_MAX_BODY_BYTES = 1024 * 1024;

function isPlainRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/**
 * Extracts a best-effort request_id from headers or generates a UUID fallback.
 */
export function resolveRequestId(req: Request): string {
  const headerId = req.headers.get("x-request-id")?.trim();
  if (headerId && headerId.length > 0 && headerId.length <= 128) {
    return headerId;
  }
  return crypto.randomUUID();
}

/**
 * Parses and validates the standard FitKarma request envelope from a JSON HTTP request.
 */
export async function parseRequestEnvelope<TPayload = Record<string, unknown>>(
  req: Request,
  options: ParseEnvelopeOptions = {},
): Promise<RequestEnvelope<TPayload>> {
  const maxBytes = options.maxBodyBytes ?? DEFAULT_MAX_BODY_BYTES;
  const rawBody = await req.text();

  if (new TextEncoder().encode(rawBody).byteLength > maxBytes) {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "Request body exceeds the maximum allowed size.",
    });
  }

  let parsed: unknown;
  try {
    parsed = rawBody.trim().length === 0 ? {} : JSON.parse(rawBody);
  } catch {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "Request body must be valid JSON.",
    });
  }

  if (!isPlainRecord(parsed)) {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "Request body must be a JSON object.",
    });
  }

  const rawRequestId = parsed.request_id;
  if (typeof rawRequestId !== "string" || rawRequestId.trim().length === 0) {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "request_id is required and must be a non-empty string.",
    });
  }

  if (!("payload" in parsed) || parsed.payload === undefined) {
    throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
      message: "payload is required.",
    });
  }

  let idempotencyKey: string | undefined;
  if ("idempotency_key" in parsed && parsed.idempotency_key !== undefined && parsed.idempotency_key !== null) {
    if (typeof parsed.idempotency_key !== "string" || parsed.idempotency_key.trim().length === 0) {
      throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
        message: "idempotency_key must be a non-empty string when provided.",
      });
    }
    idempotencyKey = parsed.idempotency_key.trim();
  } else if (options.requireIdempotencyKey) {
    if (options.autoGenerateIdempotencyKey) {
      idempotencyKey = crypto.randomUUID();
    } else {
      throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
        message: "idempotency_key is required for this operation.",
      });
    }
  } else if (options.autoGenerateIdempotencyKey) {
    idempotencyKey = crypto.randomUUID();
  }

  const envelope: RequestEnvelope<TPayload> = {
    request_id: rawRequestId.trim(),
    payload: parsed.payload as TPayload,
  };
  if (idempotencyKey !== undefined) {
    envelope.idempotency_key = idempotencyKey;
  }

  return envelope;
}

/**
 * Builds a JSON HTTP Response conforming to the FitKarma success envelope.
 */
export function successResponse<TData>(
  requestId: string,
  data: TData,
  warnings: string[] = [],
  status = 200,
  extraHeaders?: HeadersInit,
): Response {
  const body: ResponseEnvelope<TData> = {
    request_id: requestId,
    data,
    warnings,
    error: null,
  };
  const headers = new Headers(extraHeaders);
  headers.set("content-type", "application/json; charset=utf-8");
  headers.set("x-request-id", requestId);
  return new Response(JSON.stringify(body), { status, headers });
}

/**
 * Builds a JSON HTTP Response conforming to the FitKarma error envelope.
 */
export function errorResponse(
  requestId: string,
  err: unknown,
  warnings: string[] = [],
  extraHeaders?: HeadersInit,
): Response {
  const normalized = normalizeError(err);
  const body: ResponseEnvelope<null> = {
    request_id: requestId,
    data: null,
    warnings,
    error: normalized.toEnvelope(requestId),
  };
  const headers = new Headers(extraHeaders);
  headers.set("content-type", "application/json; charset=utf-8");
  headers.set("x-request-id", requestId);
  return new Response(JSON.stringify(body), {
    status: normalized.httpStatus,
    headers,
  });
}
