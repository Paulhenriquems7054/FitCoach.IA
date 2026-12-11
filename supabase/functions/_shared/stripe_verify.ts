/**
 * Verificação de assinatura Stripe para Edge Functions (Deno Web Crypto).
 */

const DEFAULT_TOLERANCE_SEC = 300;

export type StripeSignatureResult =
  | { ok: true; timestamp: number }
  | { ok: false; reason: string };

export async function verifyStripeWebhookSignature(
  rawBody: string,
  signatureHeader: string | null,
  webhookSecret: string,
  toleranceSeconds = DEFAULT_TOLERANCE_SEC,
  nowUnixSec: number = Math.floor(Date.now() / 1000)
): Promise<StripeSignatureResult> {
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
    if (key === 't' && value) timestamp = parseInt(value, 10);
    else if (key === 'v1' && value) v1Signatures.push(value);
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
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(webhookSecret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(signedPayload));
  const expected = bufferToHex(sig);

  const match = v1Signatures.some((s) => timingSafeEqualHex(s, expected));
  if (!match) return { ok: false, reason: 'signature_mismatch' };

  return { ok: true, timestamp };
}

function bufferToHex(buffer: ArrayBuffer): string {
  return [...new Uint8Array(buffer)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function timingSafeEqualHex(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}
