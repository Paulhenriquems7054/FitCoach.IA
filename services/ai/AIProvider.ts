/**
 * Fase IA-A.5.3 — contrato de provider de inferência.
 */

import type {
  AICompletionOptions,
  AICompletionRequest,
  AICompletionResponse,
  AIProviderId,
} from './types';

export interface AIProvider {
  readonly id: AIProviderId;
  isAvailable(): Promise<boolean>;
  complete(
    request: AICompletionRequest,
    options?: AICompletionOptions,
  ): Promise<AICompletionResponse>;
}