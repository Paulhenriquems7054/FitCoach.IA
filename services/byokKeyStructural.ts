/**
 * Validação estrutural de chave Gemini (espelho de supabase/functions/_shared/gemini_key_structural.ts).
 */

const GEMINI_KEY_MIN_LEN = 20;
const GEMINI_KEY_MAX_LEN = 256;
const GEMINI_KEY_PATTERN = /^AIza[0-9A-Za-z_-]+$/;
const ZERO_WIDTH_RE = /[\u200B-\u200C-\u200D\uFEFF]/g;
const SMART_QUOTES_RE = /[\u201C\u201D\u2018\u2019]/g;
const EMBEDDED_KEY_RE = /AIza[0-9A-Za-z_-]{12,}/;

/** Remove aspas, espaços e prefixos comuns ao colar do AI Studio / e-mail. */
export function normalizeGeminiApiKeyInput(apiKey: string): string {
  let s = (apiKey ?? '').replace(ZERO_WIDTH_RE, '').replace(SMART_QUOTES_RE, '').trim();
  if (
    (s.startsWith('"') && s.endsWith('"')) ||
    (s.startsWith("'") && s.endsWith("'")) ||
    (s.startsWith('`') && s.endsWith('`'))
  ) {
    s = s.slice(1, -1).trim();
  }
  if (/^bearer\s+/i.test(s)) {
    s = s.replace(/^bearer\s+/i, '').trim();
  }
  s = s.replace(/\s+/g, '');
  s = s.replace(/^api[_\s-]*key\s*[:=]\s*/i, '');

  const embedded = s.match(EMBEDDED_KEY_RE);
  if (embedded?.[0]) {
    return embedded[0];
  }

  if (/^aiza[0-9A-Za-z_-]+$/i.test(s) && !s.startsWith('AIza')) {
    return `AIza${s.slice(4)}`;
  }

  return s;
}

export function describeGeminiKeyFormatIssue(apiKey: string): string {
  const trimmed = normalizeGeminiApiKeyInput(apiKey);
  if (!trimmed) {
    return 'O campo está vazio. Gere uma chave em aistudio.google.com/apikey e cole aqui.';
  }
  if (!/AIza/i.test(trimmed)) {
    return `O texto colado (${trimmed.length} caracteres) não contém "AIza". Use a chave de API do AI Studio, não OAuth nem Firebase.`;
  }
  if (trimmed.length < GEMINI_KEY_MIN_LEN) {
    return `A chave ficou curta demais (${trimmed.length} caracteres). Copie a chave inteira (geralmente ~39 caracteres).`;
  }
  if (trimmed.length > GEMINI_KEY_MAX_LEN) {
    return 'O texto colado é longo demais para uma chave Gemini. Copie só a chave, sem JSON ou texto ao redor.';
  }
  if (!GEMINI_KEY_PATTERN.test(trimmed)) {
    return 'Há caracteres inválidos na chave. Copie de novo só a linha que começa com AIza.';
  }
  return 'Formato inválido.';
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