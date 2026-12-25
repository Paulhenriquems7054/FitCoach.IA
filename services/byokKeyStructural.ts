/**
 * Validação estrutural de chave Gemini (espelho de supabase/functions/_shared/gemini_key_structural.ts).
 * Suporta chave padrão (AIza…) e chave de autorização (AQ.…) do Google AI Studio.
 */

const GEMINI_KEY_MIN_LEN = 20;
const GEMINI_KEY_MAX_LEN = 512;
const GEMINI_STANDARD_PATTERN = /^AIza[0-9A-Za-z_-]+$/;
/** Chaves novas (auth) emitidas pelo AI Studio desde 2026 — ver documentação Google Gemini API keys. */
const GEMINI_AUTH_PATTERN = /^AQ\.[0-9A-Za-z._-]+$/;
const ZERO_WIDTH_RE = /[\u200B-\u200C-\u200D\uFEFF]/g;
const SMART_QUOTES_RE = /[\u201C\u201D\u2018\u2019]/g;
const EMBEDDED_STANDARD_RE = /AIza[0-9A-Za-z_-]{12,}/;
const EMBEDDED_AUTH_RE = /AQ\.[0-9A-Za-z._-]{12,}/;

export function isGeminiApiKeyStructuralFormat(key: string): boolean {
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

/** Remove aspas, espaços e prefixos comuns ao colar do AI Studio / e-mail. */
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

function guessWrongCredentialKind(raw: string): string | null {
  const t = raw.trim();
  if (/^GOCSPX-/i.test(t)) {
    return 'Parece segredo OAuth (GOCSPX-…), não chave Gemini.';
  }
  if (/^eyJ/i.test(t)) {
    return 'Parece um token JWT (Supabase/sessão), não chave do AI Studio.';
  }
  if (/^AQ[0-9A-Za-z]/i.test(t) && !/^AQ\./i.test(t)) {
    return 'Chaves novas do AI Studio começam com "AQ." (com ponto). Use Copiar chave na tela de detalhes da chave.';
  }
  if (/^AQ\./i.test(t) && t.length < 30) {
    return 'Chave AQ. incompleta — na lista do AI Studio aparece mascarada; abra a chave e use "Copiar chave".';
  }
  return null;
}

export function describeGeminiKeyFormatIssue(apiKey: string): string {
  const trimmed = normalizeGeminiApiKeyInput(apiKey);
  if (!trimmed) {
    return 'O campo está vazio. Gere uma chave em aistudio.google.com/apikey e cole aqui.';
  }
  const wrongKind = guessWrongCredentialKind(trimmed);
  if (wrongKind) {
    return wrongKind;
  }
  if (!isGeminiApiKeyStructuralFormat(trimmed)) {
    if (/^AQ\./i.test(trimmed)) {
      return 'Formato AQ. inválido. Copie a chave completa em aistudio.google.com/apikey (botão Copiar chave).';
    }
    if (!/AIza/i.test(trimmed)) {
      return `O texto colado (${trimmed.length} caracteres) não é chave AIza nem AQ. Chaves novas do Google começam com "AQ." — copie pelo AI Studio, não use OAuth/Firebase.`;
    }
    return 'Há caracteres inválidos na chave. Copie de novo só a chave (AIza… ou AQ.…).';
  }
  return 'Formato inválido.';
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