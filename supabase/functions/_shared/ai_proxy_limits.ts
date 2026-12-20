/** Limites técnicos do proxy BYOK (proteção contra abuso). */

const MAX_PROMPT_CHARS = 120_000;
const MAX_IMAGE_BASE64_CHARS = 8_000_000;
const MAX_TTS_INPUT_CHARS = 4_000;
const MAX_VIDEO_BASE64_CHARS = 4_000_000;

const ALLOWED_MODEL_PREFIXES = [
  'gemini-1.5',
  'gemini-2.',
  'gemini-flash',
  'gemini-pro',
];

export function assertPromptWithinLimit(prompt: string): void {
  if (prompt.length > MAX_PROMPT_CHARS) {
    throw new Error('prompt_too_large');
  }
}

export function assertImageWithinLimit(b64?: string): void {
  if (!b64) return;
  if (b64.length > MAX_IMAGE_BASE64_CHARS) {
    throw new Error('image_too_large');
  }
}

export function normalizeAndValidateModel(model: string, fallback: string): string {
  const trimmed = model.trim().replace(/^models\//, '');
  if (!trimmed) return fallback;
  const allowed = ALLOWED_MODEL_PREFIXES.some((p) => trimmed.startsWith(p));
  if (!allowed) {
    throw new Error('model_not_allowed');
  }
  return trimmed;
}

export const GEMINI_FETCH_TIMEOUT_MS = 120_000;

export function assertTtsInputWithinLimit(text: string): void {
  if (text.length > MAX_TTS_INPUT_CHARS) {
    throw new Error('tts_input_too_large');
  }
}

export function assertVideoWithinLimit(b64?: string): void {
  if (!b64) return;
  if (b64.length > MAX_VIDEO_BASE64_CHARS) {
    throw new Error('video_too_large');
  }
}

/** Espelha limites da migration 031 (_ai_proxy_rate_limit_for_operation) para testes no cliente. */
export const AI_PROXY_RATE_LIMITS_PER_MINUTE: Record<string, number> = {
  text: 60,
  vision: 20,
  image_edit: 20,
  grounded: 15,
  maps: 15,
  tts: 10,
  moderate: 40,
  video: 3,
  byok_upsert: 12,
  byok_validate: 20,
  __global__: 120,
};

export const AI_PROXY_MAX_CONCURRENT_PER_USER = 3;