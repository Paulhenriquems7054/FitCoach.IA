/**
 * Comparação de segredos compartilhados resistente a timing attacks.
 * Não substitui HMAC/assinatura — apenas comparação segura de strings fixas.
 */

function encodeUtf8(s: string): Uint8Array {
  return new TextEncoder().encode(s);
}

export function timingSafeEqualString(a: string, b: string): boolean {
  const ab = encodeUtf8(a);
  const bb = encodeUtf8(b);
  if (ab.length !== bb.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < ab.length; i++) {
    diff |= ab[i] ^ bb[i];
  }
  return diff === 0;
}
