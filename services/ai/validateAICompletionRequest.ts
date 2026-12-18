/**
 * Fase IA-A.5.3 — validação de solicitação no gateway.
 */

import { AI_INVALID_REQUEST, AIProviderError } from './errors';
import type { AICompletionRequest, AIProviderId } from './types';

const OPERATIONAL_PROVIDERS: ReadonlySet<AIProviderId> = new Set(['gemini_byok']);

export function assertOperationalProviderId(providerId: AIProviderId): void {
  if (!OPERATIONAL_PROVIDERS.has(providerId)) {
    throw new AIProviderError(
      AI_INVALID_REQUEST,
      `Provider ${providerId} não está operacional nesta fase. Use gemini_byok.`,
    );
  }
}

export function validateAICompletionRequest(request: AICompletionRequest): void {
  if (!request.providerId) {
    throw new AIProviderError(AI_INVALID_REQUEST, 'providerId é obrigatório.');
  }
  assertOperationalProviderId(request.providerId);

  if (!request.feature?.trim()) {
    throw new AIProviderError(AI_INVALID_REQUEST, 'feature é obrigatória.');
  }
  if (!request.prompt?.trim()) {
    throw new AIProviderError(AI_INVALID_REQUEST, 'prompt é obrigatório.');
  }
  if (!request.scope?.kind) {
    throw new AIProviderError(AI_INVALID_REQUEST, 'scope é obrigatório.');
  }
}