/**
 * Verificação de assinatura de webhooks Stripe (testável em Node/Jest).
 * Algoritmo oficial: https://docs.stripe.com/webhooks/signatures
 */

const DEFAULT_TOLERANCE_SEC = 300;

export type StripeSignatureResult =
  | { ok: true; timestamp: number }
  | { ok: false; reason: string };

/**
 * Valida o header Stripe-Signature contra o body bruto e o webhook secret.
 */
export function verifyStripeWebhookSignature(
  rawBody: string,
  signatureHeader: string | null,
  webhookSecret: string,
  toleranceSeconds = DEFAULT_TOLERANCE_SEC,
  nowUnixSec: number = Math.floor(Date.now() / 1000)
): StripeSignatureResult {
  if (!signatureHeader) {
    return { ok: false, reason: 'missing_signature_header' };
  }
  if (!webhookSecret) {
    return { ok: false, reason: 'missing_webhook_secret' };
  }

  const parts = signatureHeader.split(',').map((p) => p.trim());
  let timestamp: number | null = null;
  const v1Signatures: string[] = [];

  for (const part of parts) {
    const [key, value] = part.split('=');
    if (key === 't' && value) {
      timestamp = parseInt(value, 10);
    } else if (key === 'v1' && value) {
      v1Signatures.push(value);
    }
  }

  if (timestamp === null || Number.isNaN(timestamp)) {
    return { ok: false, reason: 'invalid_timestamp' };
  }

  if (Math.abs(nowUnixSec - timestamp) > toleranceSeconds) {
    return { ok: false, reason: 'timestamp_out_of_tolerance' };
  }

  if (v1Signatures.length === 0) {
    return { ok: false, reason: 'missing_v1_signature' };
  }

  const signedPayload = `${timestamp}.${rawBody}`;
  const expected = hmacSha256Hex(webhookSecret, signedPayload);

  const match = v1Signatures.some((sig) => timingSafeEqualHex(sig, expected));
  if (!match) {
    return { ok: false, reason: 'signature_mismatch' };
  }

  return { ok: true, timestamp };
}

function hmacSha256Hex(secret: string, message: string): string {
  // Node (Jest)
  if (typeof process !== 'undefined' && process.versions?.node) {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const crypto = require('crypto') as typeof import('crypto');
    return crypto.createHmac('sha256', secret).update(message, 'utf8').digest('hex');
  }
  throw new Error('hmacSha256Hex: ambiente não suportado (use stripe SDK no Deno)');
}

function timingSafeEqualHex(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}
