/** Redação de padrões de chave Gemini em strings (logs, testes). */
const GEMINI_KEY_PATTERN = /(?:AIza[0-9A-Za-z_-]{10,}|AQ\.[0-9A-Za-z._-]{10,})/g;

export function redactGeminiSecrets(input: string): string {
  return input.replace(GEMINI_KEY_PATTERN, '[REDACTED_API_KEY]');
}

export function maskCredentialHint(lastFour: string | null | undefined): string {
  if (!lastFour || !lastFour.trim()) return 'Não configurada';
  return `Chave Gemini ••••${lastFour.replace(/^…/, '')}`;
}