/**
 * Rate-limit bucket interface for FitKarma Edge Functions.
 *
 * Aligns with Brain/api_contract.md §9 & Brain/security.md §11:
 * - Separate buckets for: auth, ai, whatsapp, data_export, sync, payment.
 * - Exact numeric thresholds remain OPEN DECISION until finalized.
 */

export const RATE_LIMIT_BUCKETS = [
  "auth",
  "ai",
  "whatsapp",
  "data_export",
  "sync",
  "payment",
] as const;

export type RateLimitBucket = (typeof RATE_LIMIT_BUCKETS)[number];

export interface RateLimitPolicy {
  bucket: RateLimitBucket;
  /** null indicates thresholds remain OPEN DECISION. */
  limit: number | null;
  /** null indicates window remains OPEN DECISION. */
  windowSeconds: number | null;
  status: "OPEN_DECISION" | "CONFIGURED";
}

export type RateLimitPolicyRegistry = Record<RateLimitBucket, RateLimitPolicy>;

/**
 * Default policy registry marking all bucket thresholds as OPEN DECISION.
 */
export const DEFAULT_OPEN_DECISION_POLICIES: RateLimitPolicyRegistry = {
  auth: { bucket: "auth", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
  ai: { bucket: "ai", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
  whatsapp: { bucket: "whatsapp", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
  data_export: { bucket: "data_export", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
  sync: { bucket: "sync", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
  payment: { bucket: "payment", limit: null, windowSeconds: null, status: "OPEN_DECISION" },
};

export interface RateLimitDecision {
  allowed: boolean;
  bucket: RateLimitBucket;
  policyStatus: "OPEN_DECISION" | "CONFIGURED";
  remaining: number | null;
  retryAfterSeconds: number | null;
}

export interface RateLimiter {
  consume(bucket: RateLimitBucket, subjectKey: string): Promise<RateLimitDecision>;
}

/**
 * Default rate limiter when thresholds remain OPEN DECISION.
 * Permits requests while surfacing OPEN_DECISION status for observability.
 */
export class OpenDecisionRateLimiter implements RateLimiter {
  async consume(bucket: RateLimitBucket, _subjectKey: string): Promise<RateLimitDecision> {
    return {
      allowed: true,
      bucket,
      policyStatus: "OPEN_DECISION",
      remaining: null,
      retryAfterSeconds: null,
    };
  }
}

/**
 * In-memory fixed/sliding window rate limiter for configured bucket policies.
 * Buckets with null limits remain OPEN_DECISION and are allowed through.
 */
export class InMemoryRateLimiter implements RateLimiter {
  readonly #policies: RateLimitPolicyRegistry;
  readonly #hits = new Map<string, number[]>();
  readonly #nowMs: () => number;

  constructor(
    overrides: Partial<RateLimitPolicyRegistry> = {},
    nowMs: () => number = () => Date.now(),
  ) {
    this.#policies = {
      ...DEFAULT_OPEN_DECISION_POLICIES,
      ...overrides,
    };
    this.#nowMs = nowMs;
  }

  async consume(bucket: RateLimitBucket, subjectKey: string): Promise<RateLimitDecision> {
    const policy = this.#policies[bucket];
    if (
      policy.status === "OPEN_DECISION" ||
      policy.limit === null ||
      policy.windowSeconds === null
    ) {
      return {
        allowed: true,
        bucket,
        policyStatus: "OPEN_DECISION",
        remaining: null,
        retryAfterSeconds: null,
      };
    }

    const now = this.#nowMs();
    const windowMs = policy.windowSeconds * 1000;
    const key = `${bucket}:${subjectKey}`;
    const timestamps = (this.#hits.get(key) ?? []).filter((t) => now - t < windowMs);

    if (timestamps.length >= policy.limit) {
      const oldest = timestamps[0];
      const retryAfterSeconds = Math.max(1, Math.ceil((oldest + windowMs - now) / 1000));
      this.#hits.set(key, timestamps);
      return {
        allowed: false,
        bucket,
        policyStatus: "CONFIGURED",
        remaining: 0,
        retryAfterSeconds,
      };
    }

    timestamps.push(now);
    this.#hits.set(key, timestamps);
    return {
      allowed: true,
      bucket,
      policyStatus: "CONFIGURED",
      remaining: policy.limit - timestamps.length,
      retryAfterSeconds: null,
    };
  }
}
