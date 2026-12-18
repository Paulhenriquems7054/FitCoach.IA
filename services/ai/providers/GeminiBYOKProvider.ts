/**
 * Fase IA-A.5.3 — adapter BYOK; delega política e transporte existentes.
 */

import { invokeAiWithPolicy } from '../../invokeAiWithPolicy';
import type { AIProvider } from '../AIProvider';
import type {
  AICompletionOptions,
  AICompletionRequest,
  AICompletionResponse,
} from '../types';
import { resolveAIContextAuthorized } from '../context/AIContextBuilder';
import { coachContextHintsFromScope } from '../context/coachContextHints';

export const geminiBYOKProvider: AIProvider = {
  id: 'gemini_byok',

  async isAvailable(): Promise<boolean> {
    return true;
  },

  async complete(
    request: AICompletionRequest,
    options?: AICompletionOptions,
  ): Promise<AICompletionResponse> {
    const ctx = await resolveAIContextAuthorized(coachContextHintsFromScope(request.scope));

    const systemParts = [request.systemInstruction, ctx.scopeInstruction].filter(Boolean);
    const systemInstruction = systemParts.length > 0 ? systemParts.join('\n\n') : undefined;

    const gen = request.generation;
    const data = await invokeAiWithPolicy(
      {
        feature: request.feature,
        prompt: request.prompt,
        systemInstruction,
        operation: gen?.operation,
        model: gen?.model,
        temperature: gen?.temperature,
        responseMimeType: gen?.responseMimeType,
        responseSchema: gen?.responseSchema,
        imageBase64: gen?.imageBase64,
        imageMimeType: gen?.imageMimeType,
        latitude: gen?.latitude,
        longitude: gen?.longitude,
        voiceName: gen?.voiceName,
      },
      options,
    );

    return {
      text: data.text,
      providerId: 'gemini_byok',
      model: gen?.model,
      feature: request.feature,
      conversationId: request.conversationId,
      scope: ctx.scope,
      webResults: data.webResults,
      mapsResults: data.mapsResults,
      audioBase64: data.audioBase64,
      audioMimeType: data.audioMimeType,
      imageBase64: data.imageBase64,
      imageMimeType: data.imageMimeType,
      grounding_status: data.grounding_status,
    };
  },
};