/**
 * Utilitários testáveis para idempotência e validação do webhook Cakto.
 */

export type CaktoBody = {
  event?: string;
  type?: string;
  id?: string;
  data?: Record<string, unknown>;
};

export const CAKTO_PAID_EVENT_TYPES = new Set([
  'payment.completed',
  'payment.paid',
  'subscription.created',
  'subscription.payment_succeeded',
  'purchase_approved',
  'purchase.completed',
  'checkout.completed',
]);

export function resolveCaktoTransactionId(body: CaktoBody, fallback?: string): string {
  const data = body.data ?? {};
  const fromData = data.id?.toString() || data.transaction_id?.toString() || '';
  const fromRoot = body.id?.toString() || '';
  return (fallback || fromData || fromRoot || '').trim();
}

/**
 * Chave de idempotência para registro em cakto_webhooks / concessão de benefício.
 * Sem identificador estável, retorna string vazia (não processar pagamento).
 */
export function resolveCaktoIdempotencyKey(
  body: CaktoBody,
  transactionId: string,
  checkoutId: string
): string {
  const txn = transactionId.trim();
  if (txn.length > 0) return `txn:${txn}`;

  const eventId = resolveCaktoTransactionId(body);
  if (eventId.length > 0) return `evt:${eventId}`;

  const checkout = checkoutId.trim();
  if (checkout.length > 0 && checkout !== 'EXAMPLE' && checkout !== '123') {
    const paidAt =
      body.data?.paid_at?.toString() ||
      body.data?.created_at?.toString() ||
      body.data?.updated_at?.toString() ||
      '';
    if (paidAt) return `checkout:${checkout}:${paidAt}`;
  }

  return '';
}

export function isCaktoPaidEvent(eventType: string): boolean {
  return CAKTO_PAID_EVENT_TYPES.has(eventType);
}

export function validateCaktoB2CAmount(
  amountPaid: number,
  billingCycle: 'monthly' | 'yearly',
  priceMonthly: number | null | undefined,
  priceYearly: number | null | undefined,
  toleranceRatio = 0.02
): { ok: boolean; reason?: string } {
  if (!Number.isFinite(amountPaid) || amountPaid <= 0) {
    return { ok: false, reason: 'invalid_amount' };
  }

  const expected = billingCycle === 'yearly' ? Number(priceYearly ?? 0) : Number(priceMonthly ?? 0);
  if (!expected || expected <= 0) {
    return { ok: true };
  }

  const minAcceptable = expected * (1 - toleranceRatio);
  if (amountPaid + 0.001 < minAcceptable) {
    return { ok: false, reason: 'amount_below_plan' };
  }

  return { ok: true };
}
