/**
 * Fase IA-A.5.3 — contratos do AI Gateway (providers independentes).
 */

import type { AiProxyOperation } from '../aiGatewayService';

/** Providers conhecidos; apenas `gemini_byok` é operacional nesta fase. */
export type AIProviderId = 'gemini_byok' | 'ollama' | 'platform_cloud';

/** Escopo solicitado — companyId exige validação server-side via links (não é credencial). */
export type AIContextScope =
  | { kind: 'student_personal' }
  | { kind: 'student_academy'; companyId: string }
  | { kind: 'student_personal_trainer'; companyId: string };

export type AIGenerationOptions = {
  model?: string;
  operation?: AiProxyOperation;
  temperature?: number;
  responseMimeType?: string;
  responseSchema?: unknown;
  imageBase64?: string;
  imageMimeType?: string;
  latitude?: number;
  longitude?: number;
  voiceName?: string;
};

export type AICompletionRequest = {
  providerId: AIProviderId;
  feature: string;
  prompt: string;
  systemInstruction?: string;
  scope: AIContextScope;
  conversationId?: string;
  generation?: AIGenerationOptions;
  /** Metadados não autorizativos (rastreio UI). */
  metadata?: Record<string, string>;
};

export type AICompletionResponse = {
  text: string;
  providerId: AIProviderId;
  model?: string;
  feature: string;
  conversationId?: string;
  scope: AIContextScope;
  webResults?: unknown[];
  mapsResults?: unknown[];
  audioBase64?: string;
  audioMimeType?: string;
  imageBase64?: string;
  imageMimeType?: string;
  grounding_status?: string;
};

export type AICompletionOptions = {
  expectedUserId?: string;
};