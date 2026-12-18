/**
 * MASTER-03.1 / 03.3 — Regras operacionais para UI e testes unitários.
 * Autoridade para acesso real: RPC `check_company_operational_access` (058) via
 * `companyOperationalAccessRpcService` / `subscriptionValidationMiddleware`.
 */

export type CompanyOperationalInput = {
  status: string;
  paymentStatus: string;
  startedAt?: string | null;
  expiresAt?: string | null;
  accessGrantedAt?: string | null;
  platformCommercialKind?: string | null;
  /** Fluxo PIX manual: pelo menos um pagamento confirmado (057) */
  hasConfirmedManualPayment?: boolean;
};

const PAYMENT_ALLOWED = new Set(['paid', 'active', 'trialing']);

export function companyRequiresExplicitMasterRelease(
  platformCommercialKind?: string | null,
): boolean {
  return String(platformCommercialKind ?? '').toLowerCase().trim() === 'pending_payment';
}

export function isCompanyPaymentAllowed(paymentStatus: string): boolean {
  if (!paymentStatus) return true;
  return PAYMENT_ALLOWED.has(paymentStatus.toLowerCase().trim());
}

export function evaluateCompanyOperationalAccess(
  company: CompanyOperationalInput,
): { allowed: boolean; reason?: string } {
  const now = Date.now();

  if (company.status !== 'active') {
    return { allowed: false, reason: `Academia com status: ${company.status}` };
  }

  if (!isCompanyPaymentAllowed(company.paymentStatus)) {
    return { allowed: false, reason: `Pagamento: ${company.paymentStatus}` };
  }

  const masterPix = companyRequiresExplicitMasterRelease(company.platformCommercialKind);
  if (masterPix) {
    if (company.paymentStatus !== 'paid') {
      return { allowed: false, reason: 'Pagamento PIX não confirmado' };
    }
    if (company.hasConfirmedManualPayment === false) {
      return { allowed: false, reason: 'Nenhum pagamento PIX confirmado no histórico' };
    }
    if (!company.accessGrantedAt) {
      return { allowed: false, reason: 'Acesso ainda não liberado pelo Painel Master' };
    }
  }

  if (company.startedAt) {
    const start = new Date(company.startedAt).getTime();
    if (!Number.isNaN(start) && start > now) {
      return { allowed: false, reason: 'Vigência ainda não iniciou' };
    }
  }

  if (company.expiresAt) {
    const exp = new Date(company.expiresAt).getTime();
    if (!Number.isNaN(exp) && exp <= now) {
      return { allowed: false, reason: 'Vigência expirada' };
    }
  }

  return { allowed: true };
}