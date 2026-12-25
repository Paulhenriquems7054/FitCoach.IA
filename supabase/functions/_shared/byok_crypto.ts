/**
 * Criptografia AES-256-GCM para credenciais BYOK (Edge / Deno).
 * Segredo: AI_CREDENTIALS_ENCRYPTION_KEY (base64, 32 bytes).
 */

const ENCRYPTION_KEY_ENV = 'AI_CREDENTIALS_ENCRYPTION_KEY';

export function getEncryptionKeyVersion(): number {
  const v = Deno.env.get('AI_CREDENTIALS_ENCRYPTION_KEY_VERSION');
  const n = v ? parseInt(v, 10) : 1;
  return Number.isFinite(n) && n > 0 ? n : 1;
}

async function importAesKey(): Promise<CryptoKey> {
  const b64 = Deno.env.get(ENCRYPTION_KEY_ENV);
  if (!b64) {
    throw new Error('AI_CREDENTIALS_ENCRYPTION_KEY not configured');
  }
  const raw = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  if (raw.length !== 32) {
    throw new Error('AI_CREDENTIALS_ENCRYPTION_KEY must decode to 32 bytes');
  }
  return crypto.subtle.importKey('raw', raw, { name: 'AES-GCM' }, false, ['encrypt', 'decrypt']);
}

export async function encryptSecret(plaintext: string): Promise<{
  ciphertext: Uint8Array;
  iv: Uint8Array;
  keyVersion: number;
}> {
  const key = await importAesKey();
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const encoded = new TextEncoder().encode(plaintext);
  const cipherBuf = await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, key, encoded);
  return {
    ciphertext: new Uint8Array(cipherBuf),
    iv,
    keyVersion: getEncryptionKeyVersion(),
  };
}

export async function decryptSecret(ciphertext: Uint8Array, iv: Uint8Array): Promise<string> {
  const key = await importAesKey();
  const plainBuf = await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, key, ciphertext);
  return new TextDecoder().decode(plainBuf);
}

export function credentialHint(apiKey: string): string {
  const trimmed = apiKey.trim();
  if (trimmed.length <= 4) return '****';
  return `…${trimmed.slice(-4)}`;
}

/** Evita vazar padrões de chave em mensagens de erro. */
export function sanitizeErrorMessage(message: string): string {
  return message.replace(/(?:AIza[0-9A-Za-z_-]{10,}|AQ\.[0-9A-Za-z._-]{10,})/g, '[REDACTED]');
}