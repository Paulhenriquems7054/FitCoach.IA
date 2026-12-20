export const BYOK_NOT_CONFIGURED = 'BYOK_NOT_CONFIGURED';
export const BYOK_LIVE_PENDING = 'BYOK_LIVE_PENDING';
export const BYOK_INVALID_KEY = 'BYOK_INVALID_KEY';
export const BYOK_EDGE_UNAVAILABLE = 'BYOK_EDGE_UNAVAILABLE';
export const AI_RATE_LIMIT = 'AI_RATE_LIMIT';

export class ByokError extends Error {
  code: string;
  constructor(code: string, message: string) {
    super(message);
    this.name = 'ByokError';
    this.code = code;
  }
}

export function isByokNotConfigured(error: unknown): boolean {
  if (error instanceof ByokError) return error.code === BYOK_NOT_CONFIGURED;
  const o = error as { code?: string; message?: string };
  return o?.code === BYOK_NOT_CONFIGURED || o?.message?.includes('byok_not_configured') === true;
}

export function byokSetupMessage(): string {
  return 'Configure sua chave pessoal do Google Gemini em Configurações → Minha IA (BYOK). O consumo é cobrado na sua conta Google.';
}