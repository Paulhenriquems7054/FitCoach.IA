/**
 * Utilitários de segurança de billing no cliente.
 * Operações que alteram plano pago devem ocorrer somente no backend (webhook / RPC).
 */

export class BillingClientForbiddenError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'BillingClientForbiddenError';
  }
}

/** Bloqueia ativação de plano pago a partir do browser (webhook é a fonte da verdade). */
export function assertNoClientPaidActivation(context: string): void {
  if (typeof window !== 'undefined') {
    throw new BillingClientForbiddenError(
      `${context}: confirmação de plano pago deve vir do webhook (Cakto/Stripe) ou RPC autorizada.`
    );
  }
}
