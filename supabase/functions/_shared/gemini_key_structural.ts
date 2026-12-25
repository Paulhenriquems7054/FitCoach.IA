/**
 * Validação estrutural de chave Gemini (sem chamada ao provedor).
 * AIza (padrão) e AQ. (auth / AI Studio 2026+).
 */

const GEMINI_KEY_MIN_LEN = 20;
const GEMINI_KEY_MAX_LEN = 512;
const GEMINI_STANDARD_PATTERN = /^AIza[0-9A-Za-z_-]+$/;
const GEMINI_AUTH_PATTERN = /^AQ\.[0-9A-Za-z._-]+$/;
const ZERO_WIDTH_RE = /[\u200B-\u200C-\u200D\uFEFF]/g;
const SMART_QUOTES_RE = /[\u201C\u201D\u2018\u2019]/g;
const EMBEDDED_STANDARD_RE = /AIza[0-9A-Za-z_-]{12,}/;
const EMBEDDED_AUTH_RE = /AQ\.[0-9A-Za-z._-]{12,}/;

function isGeminiApiKeyStructuralFormat(key: string): boolean {
  const t = key.trim();
  return (
    (t.length >= GEMINI_KEY_MIN_LEN &&
      t.length <= GEMINI_KEY_MAX_LEN &&
      GEMINI_STANDARD_PATTERN.test(t)) ||
    (t.length >= GEMINI_KEY_MIN_LEN &&
      t.length <= GEMINI_KEY_MAX_LEN &&
      GEMINI_AUTH_PATTERN.test(t))
  );
}

export function normalizeGeminiApiKeyInput(apiKey: string): string {
  let s = (apiKey ?? '').normalize('NFKC').replace(ZERO_WIDTH_RE, '').replace(SMART_QUOTES_RE, '').trim();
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

  const embeddedStandard = s.match(EMBEDDED_STANDARD_RE);
  if (embeddedStandard?.[0]) {
    return embeddedStandard[0];
  }
  const embeddedAuth = s.match(EMBEDDED_AUTH_RE);
  if (embeddedAuth?.[0]) {
    return embeddedAuth[0];
  }

  if (/^aiza[0-9A-Za-z_-]+$/i.test(s) && !s.startsWith('AIza')) {
    return `AIza${s.slice(4)}`;
  }

  return s;
}

export function validateGeminiApiKeyStructural(apiKey: string): { valid: boolean; code?: string } {
  const trimmed = normalizeGeminiApiKeyInput(apiKey);
  if (!trimmed) {
    return { valid: false, code: 'api_key_required' };
  }
  if (!isGeminiApiKeyStructuralFormat(trimmed)) {
    return { valid: false, code: 'invalid_api_key_format' };
  }
  return { valid: true };
}