/**
 * Transporte para Edge `ai-proxy` — uso interno via `invokeAiWithPolicy` (Fase IA-A.1).
 * Não utiliza chave no frontend. Consumidores da app devem chamar invokeAiWithPolicy.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import {
  AI_RATE_LIMIT,
  BYOK_INVALID_KEY,
  BYOK_NOT_CONFIGURED,
  ByokError,
  byokSetupMessage,
} from './byokErrors';
import { redactGeminiSecrets } from '../utils/byokRedact';

export type AiProxyOperation =
  | 'text'
  | 'vision'
  | 'moderate'
  | 'grounded'
  | 'maps'
  | 'tts'
  | 'image_edit';

export type AiTextRequest = {
  operation?: AiProxyOperation;
  feature: string;
  model?: string;
  prompt: string;
  systemInstruction?: string;
  responseMimeType?: string;
  responseSchema?: unknown;
  imageBase64?: string;
  imageMimeType?: string;
  temperature?: number;
  latitude?: number;
  longitude?: number;
  voiceName?: string;
};

export type AiTextResponse = {
  text: string;
  webResults?: unknown[];
  mapsResults?: unknown[];
  audioBase64?: string;
  audioMimeType?: string;
  imageBase64?: string;
  imageMimeType?: string;
  grounding_status?: string;
};

function mapInvokeError(error: unknown, data: unknown): never {
  const payload = data as { code?: string; error?: string; message?: string };
  if (payload?.code === 'BYOK_NOT_CONFIGURED' || payload?.error === 'byok_not_configured') {
    throw new ByokError(BYOK_NOT_CONFIGURED, byokSetupMessage());
  }
  if (payload?.code === 'BYOK_INVALID_KEY' || payload?.error === 'invalid_api_key') {
    throw new ByokError(
      BYOK_INVALID_KEY,
      payload.message ??
        'Chave Gemini recusada pelo Google. Gere uma nova em AI Studio e salve de novo.',
    );
  }
  if (payload?.code === 'BYOK_LIVE_PENDING') {
    throw new ByokError('BYOK_LIVE_PENDING', payload.message ?? 'Voz ao vivo indisponível no BYOK.');
  }
  if (
    payload?.code === 'AI_RATE_LIMIT' ||
    payload?.code === 'AI_CONCURRENT_LIMIT' ||
    payload?.error === 'rate_limit_exceeded' ||
    payload?.error === 'concurrent_limit_exceeded'
  ) {
    throw new ByokError(AI_RATE_LIMIT, payload.message ?? 'Muitas requisições. Aguarde e tente novamente.');
  }
  const msg =
    (error as { message?: string })?.message ||
    payload?.message ||
  payload?.error ||
    'Falha na chamada de IA';
  throw new Error(redactGeminiSecrets(msg));
}

export async function invokeAiProxy(request: AiTextRequest): Promise<AiTextResponse> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('ai-proxy', {
    body: {
      operation: request.operation ?? 'text',
      feature: request.feature,
      model: request.model,
      prompt: request.prompt,
      systemInstruction: request.systemInstruction,
      responseMimeType: request.responseMimeType,
      responseSchema: request.responseSchema,
      imageBase64: request.imageBase64,
      imageMimeType: request.imageMimeType,
      temperature: request.temperature,
      latitude: request.latitude,
      longitude: request.longitude,
      voiceName: request.voiceName,
    },
  });

  if (error || (data as { error?: string })?.error) {
    logger.warn('ai-proxy falhou', 'aiGatewayService', redactGeminiSecrets(String(error ?? (data as { error?: string })?.error)));
    mapInvokeError(error, data);
  }

  const payload = data as AiTextResponse & { error?: string };
  const text = payload?.text ?? '';
  return {
    text,
    webResults: payload.webResults,
    mapsResults: payload.mapsResults,
    audioBase64: payload.audioBase64,
    audioMimeType: payload.audioMimeType,
    imageBase64: payload.imageBase64,
    imageMimeType: payload.imageMimeType,
    grounding_status: payload.grounding_status,
  };
}

/** @deprecated Cliente Gemini no browser não é mais suportado. */
export async function getApiKey(): Promise<null> {
  return null;
}