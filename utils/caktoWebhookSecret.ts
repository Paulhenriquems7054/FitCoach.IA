/**
 * Comparação constant-time para segredo compartilhado do webhook Cakto (testes / utilitários Node).
 */

export function timingSafeEqualUtf8(a: string, b: string): boolean {
  if (a.length !== b.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

export function verifyCaktoWebhookSecret(header: string | null | undefined, expected: string): boolean {
  if (!header || !expected) return false;
  return timingSafeEqualUtf8(header.trim(), expected);
}
