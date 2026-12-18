/**
 * Fase IA-A.5.3 — ponto central para novas chamadas de IA (sem acesso direto a credenciais/PG).
 */

import { logger } from '../../utils/logger';
import { resolveAIProvider } from './AIProviderRegistry';
import { validateAICompletionRequest } from './validateAICompletionRequest';
import type {
  AICompletionOptions,
  AICompletionRequest,
  AICompletionResponse,
} from './types';

/**
 * Completa uma solicitação via provider selecionado explicitamente.
 * Não realiza fallback entre providers.
 */
export async function completeAI(
  request: AICompletionRequest,
  options?: AICompletionOptions,
): Promise<AICompletionResponse> {
  validateAICompletionRequest(request);

  const provider = resolveAIProvider(request.providerId);

  logger.debug(
    `AI Gateway → ${request.providerId} feature=${request.feature} scope=${request.scope.kind}`,
    'AIGateway',
  );

  return provider.complete(request, options);
}