/**
 * Fase IA-A.5.3 — API pública do AI Gateway.
 */

export { completeAI } from './AIGateway';
export type {
  AICompletionRequest,
  AICompletionResponse,
  AICompletionOptions,
  AIContextScope,
  AIProviderId,
  AIGenerationOptions,
} from './types';
export {
  AIProviderError,
  isAIProviderError,
  AI_INVALID_REQUEST,
  AI_PROVIDER_NOT_FOUND,
  AI_PROVIDER_NOT_ENABLED,
  AI_CONTEXT_UNAUTHORIZED,
  AI_NO_FALLBACK,
} from './errors';
export {
  resolveAIProvider,
  isAIProviderAvailable,
  getRegisteredAIProviderIds,
  registerAIProvider,
  setAIProviderEnabled,
  resetAIProviderRegistryForTests,
} from './AIProviderRegistry';
export { resolveAIContext, resolveAIContextAuthorized } from './context/AIContextBuilder';
export { coachContextHintsFromScope } from './context/coachContextHints';
export { validateAIContextScope } from './context/validateAIContextScope';
export { resolveCoachContext } from '../coach/resolveCoachContextService';
export type {
  ResolvedCoachContext,
  CoachContextHints,
  CoachContextIntent,
} from '../coach/resolvedCoachContextTypes';
export { CoachContextError, isCoachContextError } from '../coach/coachContextErrors';