/**
 * Least-privilege credential handling for FitKarma Edge Functions.
 *
 * Aligns with Brain/security.md:
 * - Edge Functions declare the exact credential scopes they need.
 * - Public/anon Supabase keys are separated from privileged service_role keys.
 * - Secrets are never logged or returned in error envelopes.
 */

import { FK_ERROR_CODES, FitKarmaError } from "./errors.ts";

export type CredentialScope =
  | "public"
  | "service_role"
  | "payment_webhook"
  | "whatsapp_webhook"
  | "ai_provider";

const SCOPE_ALLOWED_KEYS: Record<CredentialScope, readonly string[]> = {
  public: [
    "APP_ENVIRONMENT",
    "SUPABASE_URL",
    "SUPABASE_ANON_KEY",
    "SUPABASE_PUBLISHABLE_KEY",
  ],
  service_role: [
    "SUPABASE_SERVICE_ROLE_KEY",
  ],
  payment_webhook: [
    "RAZORPAY_WEBHOOK_SECRET",
    "RAZORPAY_KEY_SECRET",
  ],
  whatsapp_webhook: [
    "WHATSAPP_WEBHOOK_VERIFY_TOKEN",
    "WHATSAPP_ACCESS_TOKEN",
    "WHATSAPP_APP_SECRET",
  ],
  ai_provider: [
    "GROQ_API_KEY",
  ],
};

export interface EnvProvider {
  get(key: string): string | undefined;
}

/**
 * Default environment provider that works in Deno Edge Runtime and Node test runners.
 */
export const runtimeEnvProvider: EnvProvider = {
  get(key: string): string | undefined {
    const denoGlobal = (globalThis as { Deno?: { env?: { get(k: string): string | undefined } } }).Deno;
    if (denoGlobal?.env) {
      return denoGlobal.env.get(key);
    }
    const processGlobal = (globalThis as { process?: { env?: Record<string, string | undefined> } }).process;
    return processGlobal?.env?.[key];
  },
};

export interface PublicSupabaseConfig {
  url: string;
  anonKey: string;
}

/**
 * Enforces least-privilege access to environment secrets by declared scope.
 */
export class ScopedCredentialProvider {
  readonly #allowedKeys: Set<string>;
  readonly #env: EnvProvider;

  constructor(
    scopes: readonly CredentialScope[],
    env: EnvProvider = runtimeEnvProvider,
  ) {
    this.#env = env;
    this.#allowedKeys = new Set<string>();
    for (const scope of scopes) {
      for (const key of SCOPE_ALLOWED_KEYS[scope] ?? []) {
        this.#allowedKeys.add(key);
      }
    }
  }

  hasScopeKey(key: string): boolean {
    return this.#allowedKeys.has(key);
  }

  getOptional(key: string): string | undefined {
    if (!this.#allowedKeys.has(key)) {
      throw new FitKarmaError(FK_ERROR_CODES.ACCESS_DENIED, {
        message: "Function is not authorized to access the requested credential scope.",
      });
    }
    const val = this.#env.get(key)?.trim();
    return val && val.length > 0 ? val : undefined;
  }

  getRequired(key: string): string {
    const val = this.getOptional(key);
    if (!val) {
      throw new FitKarmaError(FK_ERROR_CODES.UNKNOWN_INTERNAL, {
        message: "Required server configuration is missing.",
      });
    }
    return val;
  }
}

/**
 * Reads public Supabase URL and anon/publishable key without touching service_role.
 */
export function getPublicSupabaseConfig(
  provider: ScopedCredentialProvider,
): PublicSupabaseConfig {
  const url = provider.getRequired("SUPABASE_URL");
  const anonKey =
    provider.getOptional("SUPABASE_ANON_KEY") ??
    provider.getOptional("SUPABASE_PUBLISHABLE_KEY");

  if (!anonKey) {
    throw new FitKarmaError(FK_ERROR_CODES.UNKNOWN_INTERNAL, {
      message: "Required public Supabase client key is missing.",
    });
  }

  return { url, anonKey };
}

/**
 * Explicitly retrieves the privileged service_role key only when "service_role" scope is declared.
 */
export function getServiceRoleKey(provider: ScopedCredentialProvider): string {
  return provider.getRequired("SUPABASE_SERVICE_ROLE_KEY");
}

/**
 * Redacts Bearer tokens, JWT-like strings, and known secrets from diagnostic text.
 */
export function redactSensitive(
  text: string,
  knownSecrets: readonly (string | undefined)[] = [],
): string {
  let sanitized = text
    .replace(/Bearer\s+[A-Za-z0-9\-._~+/]+=*/gi, "Bearer [REDACTED]")
    .replace(/\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b/g, "[REDACTED_JWT]");

  for (const secret of knownSecrets) {
    if (secret && secret.length >= 4) {
      sanitized = sanitized.split(secret).join("[REDACTED]");
    }
  }
  return sanitized;
}
