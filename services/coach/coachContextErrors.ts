/**
 * Fase IA-A.5.5 — erros de resolução de contexto Coach.
 */

export class CoachContextError extends Error {
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.name = 'CoachContextError';
    this.code = code;
  }
}

export function isCoachContextError(error: unknown): error is CoachContextError {
  return error instanceof CoachContextError;
}

export const COACH_CONTEXT_NOT_AUTHENTICATED = 'NOT_AUTHENTICATED';
export const COACH_CONTEXT_PERSONAL_NOT_PROVEN = 'PERSONAL_CLIENT_LINK_NOT_PROVEN';
export const COACH_CONTEXT_AMBIGUOUS = 'AMBIGUOUS_COMPANY';
export const COACH_CONTEXT_UNAVAILABLE = 'COACH_CONTEXT_RPC_UNAVAILABLE';
export const COACH_CONTEXT_LICENSE_NOT_FOUND = 'LICENSE_NOT_FOUND';
export const COACH_CONTEXT_AMBIGUOUS_LEGACY = 'AMBIGUOUS_LEGACY_ACADEMY';
export const COACH_CONTEXT_LEGACY_SUB_INACTIVE = 'LEGACY_SUBSCRIPTION_INACTIVE';
export const COACH_CONTEXT_STAFF_ROLE_DENIED = 'STAFF_ROLE_NOT_ALLOWED';