/**
 * Idempotency-key storage and replay helper for FitKarma Edge Functions.
 *
 * Aligns with Brain/api_contract.md:
 * - Mutating requests accept or generate an idempotency_key.
 * - Replaying the same key with the same payload returns the stored result.
 * - Reusing the same key with a different payload raises FK-3003 (Conflict).
 */

import { FK_ERROR_CODES, FitKarmaError } from "./errors.ts";

export interface IdempotencyRecord {
  scopedKey: string;
  requestHash: string;
  status: "in_progress" | "completed";
  statusCode?: number;
  responseData?: unknown;
  warnings?: string[];
  createdAtMs: number;
  expiresAtMs: number;
}

export interface IdempotencyStore {
  get(scopedKey: string): Promise<IdempotencyRecord | null>;
  tryAcquire(
    scopedKey: string,
    requestHash: string,
    ttlMs: number,
  ): Promise<{ acquired: true } | { acquired: false; existing: IdempotencyRecord }>;
  complete(
    scopedKey: string,
    statusCode: number,
    responseData: unknown,
    warnings: string[],
  ): Promise<void>;
  release(scopedKey: string): Promise<void>;
}

/**
 * In-memory IdempotencyStore for unit tests and single-instance execution.
 */
export class InMemoryIdempotencyStore implements IdempotencyStore {
  readonly #records = new Map<string, IdempotencyRecord>();
  readonly #now: () => number;

  constructor(now: () => number = () => Date.now()) {
    this.#now = now;
  }

  async get(scopedKey: string): Promise<IdempotencyRecord | null> {
    const rec = this.#records.get(scopedKey);
    if (!rec) return null;
    if (this.#now() >= rec.expiresAtMs) {
      this.#records.delete(scopedKey);
      return null;
    }
    return rec;
  }

  async tryAcquire(
    scopedKey: string,
    requestHash: string,
    ttlMs: number,
  ): Promise<{ acquired: true } | { acquired: false; existing: IdempotencyRecord }> {
    const existing = await this.get(scopedKey);
    if (existing) {
      return { acquired: false, existing };
    }
    const now = this.#now();
    this.#records.set(scopedKey, {
      scopedKey,
      requestHash,
      status: "in_progress",
      createdAtMs: now,
      expiresAtMs: now + ttlMs,
    });
    return { acquired: true };
  }

  async complete(
    scopedKey: string,
    statusCode: number,
    responseData: unknown,
    warnings: string[],
  ): Promise<void> {
    const existing = await this.get(scopedKey);
    if (!existing) return;
    this.#records.set(scopedKey, {
      ...existing,
      status: "completed",
      statusCode,
      responseData,
      warnings,
    });
  }

  async release(scopedKey: string): Promise<void> {
    this.#records.delete(scopedKey);
  }
}

function canonicalize(value: unknown): unknown {
  if (Array.isArray(value)) {
    return value.map(canonicalize);
  }
  if (typeof value === "object" && value !== null) {
    const sorted: Record<string, unknown> = {};
    for (const key of Object.keys(value as Record<string, unknown>).sort()) {
      sorted[key] = canonicalize((value as Record<string, unknown>)[key]);
    }
    return sorted;
  }
  return value;
}

/**
 * Computes a deterministic SHA-256 hex digest of a JSON-serializable payload.
 */
export async function computePayloadHash(payload: unknown): Promise<string> {
  const serialized = JSON.stringify(canonicalize(payload ?? null));
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(serialized),
  );
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export interface ExecuteIdempotentParams<TData> {
  store: IdempotencyStore;
  scope: string;
  idempotencyKey: string;
  payload: unknown;
  ttlMs?: number;
  handler: () => Promise<{ data: TData; warnings?: string[]; statusCode?: number }>;
}

export interface ExecuteIdempotentResult<TData> {
  replayed: boolean;
  statusCode: number;
  data: TData;
  warnings: string[];
}

const DEFAULT_TTL_MS = 24 * 60 * 60 * 1000;

/**
 * Executes a handler with idempotency-key deduplication and replay protection.
 */
export async function executeIdempotent<TData>(
  params: ExecuteIdempotentParams<TData>,
): Promise<ExecuteIdempotentResult<TData>> {
  const scopedKey = `${params.scope}:${params.idempotencyKey}`;
  const requestHash = await computePayloadHash(params.payload);
  const ttlMs = params.ttlMs ?? DEFAULT_TTL_MS;

  const attempt = await params.store.tryAcquire(scopedKey, requestHash, ttlMs);
  if (!attempt.acquired) {
    const existing = attempt.existing;
    if (existing.requestHash !== requestHash) {
      throw new FitKarmaError(FK_ERROR_CODES.CONFLICT_RECONCILIATION, {
        message: "Idempotency key was already used with a different request payload.",
      });
    }
    if (existing.status === "in_progress") {
      throw new FitKarmaError(FK_ERROR_CODES.CONFLICT_RECONCILIATION, {
        message: "A request with this idempotency key is already in progress.",
        retryable: true,
      });
    }
    return {
      replayed: true,
      statusCode: existing.statusCode ?? 200,
      data: existing.responseData as TData,
      warnings: existing.warnings ?? [],
    };
  }

  try {
    const result = await params.handler();
    const statusCode = result.statusCode ?? 200;
    const warnings = result.warnings ?? [];
    await params.store.complete(scopedKey, statusCode, result.data, warnings);
    return {
      replayed: false,
      statusCode,
      data: result.data,
      warnings,
    };
  } catch (err) {
    await params.store.release(scopedKey);
    throw err;
  }
}
