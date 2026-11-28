/**
 * FitKarma Edge Function: health-check
 *
 * Only concrete Edge Function allowed in TASK 012C.
 * All other routes remain PROPOSED in Brain/api_contract.md until their feature tasks.
 */

import {
  type EnvProvider,
  ScopedCredentialProvider,
  runtimeEnvProvider,
} from "../_shared/credentials.ts";
import {
  errorResponse,
  parseRequestEnvelope,
  resolveRequestId,
  successResponse,
} from "../_shared/envelope.ts";
import { FK_ERROR_CODES, FitKarmaError } from "../_shared/errors.ts";

export interface HealthCheckData {
  status: "ok";
  service: "fitkarma-edge";
  environment: string;
  timestamp: string;
}

export interface HealthCheckDeps {
  env?: EnvProvider;
  now?: () => Date;
}

/**
 * Handles GET and POST health-check requests using the standard FitKarma envelopes
 * and least-privilege ("public" scope only) credential access.
 */
export async function handleHealthCheck(
  req: Request,
  deps: HealthCheckDeps = {},
): Promise<Response> {
  const fallbackRequestId = resolveRequestId(req);
  const credentials = new ScopedCredentialProvider(
    ["public"],
    deps.env ?? runtimeEnvProvider,
  );
  const now = deps.now ?? (() => new Date());

  try {
    let requestId = fallbackRequestId;

    if (req.method === "POST") {
      const envelope = await parseRequestEnvelope(req);
      requestId = envelope.request_id;
    } else if (req.method !== "GET") {
      throw new FitKarmaError(FK_ERROR_CODES.VALIDATION, {
        httpStatus: 405,
        message: `Method ${req.method} is not allowed on health-check.`,
      });
    }

    const environment = credentials.getOptional("APP_ENVIRONMENT") ?? "unknown";

    const data: HealthCheckData = {
      status: "ok",
      service: "fitkarma-edge",
      environment,
      timestamp: now().toISOString(),
    };

    return successResponse(requestId, data);
  } catch (err) {
    return errorResponse(fallbackRequestId, err);
  }
}
