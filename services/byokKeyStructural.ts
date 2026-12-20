/**
 * Validação estrutural de chave Gemini (espelho de supabase/functions/_shared/gemini_key_structural.ts).
 */

const GEMINI_KEY_MIN_LEN = 20;
const GEMINI_KEY_MAX_LEN = 256;
const GEMINI_KEY_PATTERN = /^AIza[0-9A-Za-z_-]+$/;

/** Remove aspas, espaços e prefixos comuns ao colar do AI Studio / e-mail. */
export function normalizeGeminiApiKeyInput(apiKey: string): string {
  let s = (apiKey ?? '').replace(/^\uFEFF/, '').trim();
  if (
    (s.startsWith('"') && s.endsWith('"')) ||
    (s.startsWith("'") && s.endsWith("'")) ||
    (s.startsWith('`') && s.endsWith('`'))
  ) {
    s = s.slice(1, -1).trim();
  }
  const bearer = /^bearer\s+/i;
  if (bearer.test(s)) {
    s = s.replace(bearer, '').trim();
  }
  return s.replace(/\s+/g, '');
}

export function validateGeminiApiKeyStructural(apiKey: string): { valid: boolean; code?: string } {
  const trimmed = normalizeGeminiApiKeyInput(apiKey);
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