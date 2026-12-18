/**
 * Fase IA-A.5.3 — erros normalizados do gateway (sem substituir StudentAiPolicyError / ByokError).
 */

export const AI_INVALID_REQUEST = 'AI_INVALID_REQUEST';
export const AI_PROVIDER_NOT_FOUND = 'AI_PROVIDER_NOT_FOUND';
export const AI_PROVIDER_NOT_ENABLED = 'AI_PROVIDER_NOT_ENABLED';
export const AI_CONTEXT_UNAUTHORIZED = 'AI_CONTEXT_UNAUTHORIZED';
export const AI_CONTEXT_UNSUPPORTED = 'AI_CONTEXT_UNSUPPORTED';
export const AI_NO_FALLBACK = 'AI_NO_FALLBACK';

export class AIProviderError extends Error {
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.name = 'AIProviderError';
    this.code = code;
  }
}

export function isAIProviderError(error: unknown): error is AIProviderError {
  return error instanceof AIProviderError;
}