/**
 * JWT / Supabase Auth verification helper for FitKarma Edge Functions.
 *
 * Aligns with Brain/api_contract.md & Brain/security.md:
 * - Extracts Bearer JWT from Authorization header.
 * - Verifies identity using public anon key + user token (never bypasses RLS).
 * - Uses app_metadata (never user-editable user_metadata) for role checks.
 */

import { FK_ERROR_CODES, FitKarmaError } from "./errors.ts";

export interface AuthUser {
  id: string;
  email?: string;
  phone?: string;
  role?: string;
  appMetadata: Record<string, unknown>;
}

export interface JwtVerifier {
  verifyToken(token: string): Promise<AuthUser | null>;
}

export interface RequireAuthOptions {
  /** Optional role required inside app_metadata.role (never user_metadata). */
  requiredAppRole?: string;
}

/**
 * Extracts a Bearer token from the Authorization header or throws FK-1001.
 */
export function extractBearerToken(req: Request): string {
  const authHeader = req.headers.get("authorization") ?? req.headers.get("Authorization");
  if (!authHeader) {
    throw new FitKarmaError(FK_ERROR_CODES.AUTH_REQUIRED);
  }

  const match = /^Bearer\s+([^\s]+)$/i.exec(authHeader.trim());
  if (!match || !match[1]) {
    throw new FitKarmaError(FK_ERROR_CODES.AUTH_REQUIRED, {
      message: "Invalid authorization header format.",
    });
  }

  return match[1];
}

/**
 * Verifies the caller's JWT and optional app_metadata role.
 */
export async function requireAuth(
  req: Request,
  verifier: JwtVerifier,
  options: RequireAuthOptions = {},
): Promise<AuthUser> {
  const token = extractBearerToken(req);

  let user: AuthUser | null;
  try {
    user = await verifier.verifyToken(token);
  } catch (err) {
    if (err instanceof FitKarmaError) {
      throw err;
    }
    throw new FitKarmaError(FK_ERROR_CODES.AUTH_REQUIRED, { cause: err });
  }

  if (!user || !user.id) {
    throw new FitKarmaError(FK_ERROR_CODES.AUTH_REQUIRED);
  }

  if (options.requiredAppRole) {
    const appRole = typeof user.appMetadata.role === "string"
      ? user.appMetadata.role
      : undefined;
    if (appRole !== options.requiredAppRole) {
      throw new FitKarmaError(FK_ERROR_CODES.ACCESS_DENIED);
    }
  }

  return user;
}

/**
 * Creates a JwtVerifier backed by Supabase GoTrue `/auth/v1/user` using the anon key.
 */
export function createSupabaseAuthVerifier(
  supabaseUrl: string,
  anonKey: string,
  fetchImpl: typeof fetch = fetch,
): JwtVerifier {
  const baseUrl = supabaseUrl.replace(/\/+$/, "");

  return {
    async verifyToken(token: string): Promise<AuthUser | null> {
      const response = await fetchImpl(`${baseUrl}/auth/v1/user`, {
        method: "GET",
        headers: {
          apikey: anonKey,
          Authorization: `Bearer ${token}`,
        },
      });

      if (response.status === 401 || response.status === 403) {
        return null;
      }

      if (!response.ok) {
        throw new FitKarmaError(FK_ERROR_CODES.EXTERNAL_UNAVAILABLE, {
          message: "Authentication service is temporarily unavailable.",
        });
      }

      const body = (await response.json()) as {
        id?: unknown;
        email?: unknown;
        phone?: unknown;
        role?: unknown;
        app_metadata?: unknown;
      };

      if (typeof body.id !== "string" || body.id.length === 0) {
        return null;
      }

      const appMetadata =
        typeof body.app_metadata === "object" &&
          body.app_metadata !== null &&
          !Array.isArray(body.app_metadata)
          ? (body.app_metadata as Record<string, unknown>)
          : {};

      return {
        id: body.id,
        email: typeof body.email === "string" ? body.email : undefined,
        phone: typeof body.phone === "string" ? body.phone : undefined,
        role: typeof body.role === "string" ? body.role : undefined,
        appMetadata,
      };
    },
  };
}
