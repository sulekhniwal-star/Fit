/**
 * FitKarma Edge Function error taxonomy and envelope helpers.
 *
 * Aligns with Brain/error_handling.md:
 * - Error envelope: { code, message, retryable, request_id }
 * - Standard FK-xxxx codes across Auth, AuthZ, Validation, Offline/Sync,
 *   AI, Payment, External, Privacy, and internal fallback.
 * - Never exposes stack traces, secrets, or provider internals to callers.
 */

export const FK_ERROR_CODES = {
  AUTH_REQUIRED: "FK-1001",
  ACCESS_DENIED: "FK-1002",
  VALIDATION: "FK-2001",
  OFFLINE_QUEUED: "FK-3001",
  SYNC_TRANSIENT: "FK-3002",
  CONFLICT_RECONCILIATION: "FK-3003",
  AI_UNPARSEABLE: "FK-4001",
  AI_LOW_CONFIDENCE: "FK-4002",
  PAYMENT_REQUEST_FAILED: "FK-5001",
  PAYMENT_VERIFICATION_FAILED: "FK-5002",
  PAYMENT_MANDATE_FAILED: "FK-5003",
  PAYMENT_WEBHOOK_DUPLICATE: "FK-5004",
  EXTERNAL_UNAVAILABLE: "FK-6001",
  PRIVACY_OPERATION_FAILED: "FK-7001",
  UNKNOWN_INTERNAL: "FK-9999",
} as const;

export type FKErrorCode = (typeof FK_ERROR_CODES)[keyof typeof FK_ERROR_CODES];

export interface ErrorEnvelope {
  code: FKErrorCode;
  message: string;
  retryable: boolean;
  request_id: string;
}

export interface ErrorMetadata {
  httpStatus: number;
  retryable: boolean;
  defaultMessage: string;
}

export const ERROR_METADATA: Record<FKErrorCode, ErrorMetadata> = {
  [FK_ERROR_CODES.AUTH_REQUIRED]: {
    httpStatus: 401,
    retryable: false,
    defaultMessage: "Authentication is required or your session has expired.",
  },
  [FK_ERROR_CODES.ACCESS_DENIED]: {
    httpStatus: 403,
    retryable: false,
    defaultMessage: "You do not have permission to perform this action.",
  },
  [FK_ERROR_CODES.VALIDATION]: {
    httpStatus: 400,
    retryable: false,
    defaultMessage: "The request contains invalid or missing input.",
  },
  [FK_ERROR_CODES.OFFLINE_QUEUED]: {
    httpStatus: 503,
    retryable: false,
    defaultMessage: "This operation has been queued for offline processing.",
  },
  [FK_ERROR_CODES.SYNC_TRANSIENT]: {
    httpStatus: 503,
    retryable: true,
    defaultMessage: "A temporary sync issue occurred. Please try again.",
  },
  [FK_ERROR_CODES.CONFLICT_RECONCILIATION]: {
    httpStatus: 409,
    retryable: false,
    defaultMessage: "A data conflict occurred and requires reconciliation.",
  },
  [FK_ERROR_CODES.AI_UNPARSEABLE]: {
    httpStatus: 502,
    retryable: true,
    defaultMessage: "Could not process the AI response. Please try again or enter manually.",
  },
  [FK_ERROR_CODES.AI_LOW_CONFIDENCE]: {
    httpStatus: 422,
    retryable: false,
    defaultMessage: "The AI result has low confidence and requires your confirmation.",
  },
  [FK_ERROR_CODES.PAYMENT_REQUEST_FAILED]: {
    httpStatus: 502,
    retryable: true,
    defaultMessage: "The payment provider could not complete the request. Please try again.",
  },
  [FK_ERROR_CODES.PAYMENT_VERIFICATION_FAILED]: {
    httpStatus: 400,
    retryable: false,
    defaultMessage: "Payment verification failed.",
  },
  [FK_ERROR_CODES.PAYMENT_MANDATE_FAILED]: {
    httpStatus: 402,
    retryable: false,
    defaultMessage: "Payment or mandate authorization failed.",
  },
  [FK_ERROR_CODES.PAYMENT_WEBHOOK_DUPLICATE]: {
    httpStatus: 200,
    retryable: false,
    defaultMessage: "Webhook event was already processed.",
  },
  [FK_ERROR_CODES.EXTERNAL_UNAVAILABLE]: {
    httpStatus: 503,
    retryable: true,
    defaultMessage: "An external service is temporarily unavailable. Please try again.",
  },
  [FK_ERROR_CODES.PRIVACY_OPERATION_FAILED]: {
    httpStatus: 500,
    retryable: true,
    defaultMessage: "The privacy export or deletion request could not be completed.",
  },
  [FK_ERROR_CODES.UNKNOWN_INTERNAL]: {
    httpStatus: 500,
    retryable: false,
    defaultMessage: "An unexpected error occurred. Please try again later.",
  },
};

export interface FitKarmaErrorOptions {
  message?: string;
  httpStatus?: number;
  retryable?: boolean;
  cause?: unknown;
}

/**
 * Domain error carrying a safe user-facing message and FK-xxxx taxonomy code.
 */
export class FitKarmaError extends Error {
  readonly code: FKErrorCode;
  readonly httpStatus: number;
  readonly retryable: boolean;
  readonly userMessage: string;

  constructor(code: FKErrorCode, options: FitKarmaErrorOptions = {}) {
    const meta = ERROR_METADATA[code] ?? ERROR_METADATA[FK_ERROR_CODES.UNKNOWN_INTERNAL];
    const safeMessage = options.message?.trim() || meta.defaultMessage;
    super(safeMessage, options.cause !== undefined ? { cause: options.cause } : undefined);
    this.name = "FitKarmaError";
    this.code = code;
    this.httpStatus = options.httpStatus ?? meta.httpStatus;
    this.retryable = options.retryable ?? meta.retryable;
    this.userMessage = safeMessage;
  }

  toEnvelope(requestId: string): ErrorEnvelope {
    return {
      code: this.code,
      message: this.userMessage,
      retryable: this.retryable,
      request_id: requestId,
    };
  }
}

/**
 * Converts any thrown value into a safe FitKarmaError without leaking internals.
 */
export function normalizeError(err: unknown): FitKarmaError {
  if (err instanceof FitKarmaError) {
    return err;
  }
  return new FitKarmaError(FK_ERROR_CODES.UNKNOWN_INTERNAL, { cause: err });
}
