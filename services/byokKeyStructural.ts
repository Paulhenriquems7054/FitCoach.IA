/**
 * Validação estrutural de chave Gemini (espelho de supabase/functions/_shared/gemini_key_structural.ts).
 */

const GEMINI_KEY_MIN_LEN = 20;
const GEMINI_KEY_MAX_LEN = 256;
const GEMINI_KEY_PATTERN = /^AIza[0-9A-Za-z_-]+$/;

export function validateGeminiApiKeyStructural(apiKey: string): { valid: boolean; code?: string } {
  const trimmed = apiKey?.trim() ?? '';
  if (!trimmed) {
    return { valid: false, code: 'api_key_required' };
  }
  if (trimmed.length < GEMINI_KEY_MIN_LEN || trimmed.length > GEMINI_KEY_MAX_LEN) {
    return { valid: false, code: 'invalid_api_key_format' };
  }
  if (!GEMINI_KEY_PATTERN.test(trimmed)) {
    return { valid: false, code: 'invalid_api_key_format' };
  }
  return { valid: true };
}