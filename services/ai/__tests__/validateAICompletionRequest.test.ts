import {
  AI_INVALID_REQUEST,
  AIProviderError,
} from '../errors';
import { validateAICompletionRequest } from '../validateAICompletionRequest';

describe('validateAICompletionRequest', () => {
  const valid = {
    providerId: 'gemini_byok' as const,
    feature: 'f',
    prompt: 'p',
    scope: { kind: 'student_personal' as const },
  };

  it('aceita solicitação válida', () => {
    expect(() => validateAICompletionRequest(valid)).not.toThrow();
  });

  it('rejeita feature vazia', () => {
    expect(() => validateAICompletionRequest({ ...valid, feature: '' })).toThrow(
      AIProviderError,
    );
    try {
      validateAICompletionRequest({ ...valid, feature: '' });
    } catch (e) {
      expect((e as AIProviderError).code).toBe(AI_INVALID_REQUEST);
    }
  });
});