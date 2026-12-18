/**
 * MASTER-02 / 02.2 — Gestão financeira manual (PIX) no Painel Master.
 * Gravação exclusivamente via RPC; sem UPDATE direto em companies.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export type CompanyManualPaymentMethod = 'manual_pix';

export type CompanyPaymentRecordStatus =
  | 'recorded'
  | 'voided'
  | 'pending'
  | 'succeeded'
  | 'failed'
  | 'refunded';

export type CompanyPaymentRecord = {
  id: string;
  companyId: string;
  amount: number;
  currency: string;
  receivedAt: string;
  paymentMethod: string;
  paymentSource: string;
  externalReference: string | null;
  adminNotes: string | null;
  status: CompanyPaymentRecordStatus;
  recordedByUserId: string;
  recordedAt: string;
  providerPaymentId: string | null;
  recordedByEmail: string | null;
  confirmedAt: string | null;
  confirmedByUserId: string | null;
};

export type RegisterManualPaymentPayload = {
  companyId: string;
  /** Valor decimal como string, ex.: "150.00" */
  amount: string;
  receivedAt: string;
  paymentMethod: CompanyManualPaymentMethod;
  externalReference?: string;
  adminNotes?: string;
  /** Obrigatório true quando não há referência externa */
  ackNoReference?: boolean;
};

export type ListCompanyPaymentsResult = {
  ok: boolean;
  payments: CompanyPaymentRecord[];
  limit?: number;
  offset?: number;
  totalCount?: number;
  hasMore?: boolean;
  error?: string;
};

const DECIMAL_AMOUNT_PATTERN = /^[0-9]+(\.[0-9]{1,2})?$/;

const ERROR_MESSAGES: Record<string, string> = {
  unauthorized: 'Acesso negado. Somente Super Admin pode registrar pagamentos.',
  company_not_found: 'Academia não encontrada.',
  invalid_amount: 'Informe um valor válido maior que zero (máx. 2 casas decimais).',
  invalid_received_at: 'Data de recebimento inválida.',
  received_at_in_future: 'A data de recebimento não pode estar no futuro.',
  invalid_payment_method: 'Método de pagamento inválido. Use PIX manual.',
  invalid_reference: 'Referência da transação inválida (mín. 3 caracteres).',
  invalid_notes: 'Observações muito longas.',
  invalid_currency: 'Somente pagamentos em BRL são aceitos para PIX manual.',
  duplicate_reference: 'Já existe um pagamento com esta referência nesta academia.',
  reference_required_or_ack:
    'Informe a referência do PIX ou confirme explicitamente o registro sem referência.',
  register_failed: 'Falha ao registrar pagamento.',
  list_failed: 'Falha ao carregar histórico financeiro.',
  invalid_limit: 'Limite de paginação inválido.',
  invalid_offset: 'Deslocamento de paginação inválido.',
  rpc_not_deployed:
    'RPC financeira ausente no banco. Aplique migrations 055 e 057 quando autorizado.',
  payment_not_found: 'Registro de pagamento não encontrado.',
  already_confirmed: 'Este pagamento já foi confirmado.',
  invalid_payment_status: 'Status do registro não permite esta operação.',
  cannot_void_confirmed: 'Não é possível anular um pagamento já confirmado.',
  confirm_failed: 'Falha ao confirmar pagamento.',
  void_failed: 'Falha ao anular registro.',
};

function mapRpcDeployError(error: { code?: string; message?: string }): string | null {
  const code = error.code ?? '';
  const msg = (error.message ?? '').toLowerCase();
  if (code === 'PGRST202' || msg.includes('could not find the function')) {
    return 'rpc_not_deployed';
  }
  return null;
}

export function mapCompanyFinanceError(code?: string): string {
  if (!code) return ERROR_MESSAGES.register_failed;
  return ERROR_MESSAGES[code] ?? ERROR_MESSAGES.register_failed;
}

/** Normaliza e valida string decimal para envio à RPC. */
export function normalizeDecimalAmountString(input: string): { ok: true; value: string } | { ok: false } {
  const trimmed = input.trim().replace(',', '.');
  if (!trimmed || !DECIMAL_AMOUNT_PATTERN.test(trimmed)) {
    return { ok: false };
  }
  const parsed = Number(trimmed);
  if (!Number.isFinite(parsed) || parsed <= 0 || parsed > 9999999.99) {
    return { ok: false };
  }
  const parts = trimmed.split('.');
  if (parts[1] && parts[1].length > 2) {
    return { ok: false };
  }
  return { ok: true, value: trimmed };
}

function mapPaymentRow(row: Record<string, unknown>): CompanyPaymentRecord {
  return {
    id: String(row.id),
    companyId: String(row.company_id),
    amount: Number(row.amount),
    currency: String(row.currency ?? 'BRL'),
    receivedAt: String(row.received_at),
    paymentMethod: String(row.payment_method),
    paymentSource: String(row.payment_source ?? 'manual'),
    externalReference: row.external_reference != null ? String(row.external_reference) : null,
    adminNotes: row.admin_notes != null ? String(row.admin_notes) : null,
    status: String(row.status) as CompanyPaymentRecordStatus,
    recordedByUserId: String(row.recorded_by_user_id),
    recordedAt: String(row.recorded_at),
    providerPaymentId:
      row.provider_payment_id != null ? String(row.provider_payment_id) : null,
    recordedByEmail: row.recorded_by_email != null ? String(row.recorded_by_email) : null,
    confirmedAt: row.confirmed_at != null ? String(row.confirmed_at) : null,
    confirmedByUserId:
      row.confirmed_by_user_id != null ? String(row.confirmed_by_user_id) : null,
  };
}

export async function confirmCompanyManualPaymentPlatformSuperAdmin(
  paymentId: string,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('confirm_company_manual_payment_platform_super_admin', {
      p_payment_id: paymentId,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'confirm_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'confirm_failed' };
    return { ok: true };
  } catch (e) {
    logger.error('confirmCompanyManualPaymentPlatformSuperAdmin', 'platformCompanyFinanceService', e);
    return { ok: false, error: 'confirm_failed' };
  }
}

export async function voidCompanyManualPaymentPlatformSuperAdmin(
  paymentId: string,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('void_company_manual_payment_platform_super_admin', {
      p_payment_id: paymentId,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'void_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'void_failed' };
    return { ok: true };
  } catch (e) {
    logger.error('voidCompanyManualPaymentPlatformSuperAdmin', 'platformCompanyFinanceService', e);
    return { ok: false, error: 'void_failed' };
  }
}

export function isPaymentFinanciallyConfirmed(p: CompanyPaymentRecord): boolean {
  return p.status === 'recorded' && p.confirmedAt != null;
}

export async function registerCompanyManualPaymentPlatformSuperAdmin(
  payload: RegisterManualPaymentPayload,
): Promise<{
  ok: boolean;
  payment?: CompanyPaymentRecord;
  error?: string;
  existingPaymentId?: string;
}> {
  const amountNorm = normalizeDecimalAmountString(payload.amount);
  if (!amountNorm.ok) {
    return { ok: false, error: 'invalid_amount' };
  }

  const ref = payload.externalReference?.trim() || null;
  if (!ref && !payload.ackNoReference) {
    return { ok: false, error: 'reference_required_or_ack' };
  }

  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('register_company_manual_payment_platform_super_admin', {
      p_payload: {
        company_id: payload.companyId,
        amount: amountNorm.value,
        received_at: payload.receivedAt,
        payment_method: payload.paymentMethod,
        external_reference: ref,
        admin_notes: payload.adminNotes?.trim() || null,
        currency: 'BRL',
        ack_no_reference: payload.ackNoReference === true,
      },
    });

    if (error) {
      logger.error('register_company_manual_payment_platform_super_admin', 'platformCompanyFinanceService', error);
      const deploy = mapRpcDeployError(error);
      if (deploy) return { ok: false, error: deploy };
      return { ok: false, error: 'register_failed' };
    }

    if (!data?.ok) {
      const err = (data?.error as string) ?? 'register_failed';
      const existingPaymentId =
        data?.existing_payment_id != null ? String(data.existing_payment_id) : undefined;
      return { ok: false, error: err, existingPaymentId };
    }

    const payment = data.payment as Record<string, unknown> | undefined;
    if (!payment) {
      return { ok: true };
    }

    return { ok: true, payment: mapPaymentRow(payment) };
  } catch (e) {
    logger.error('registerCompanyManualPaymentPlatformSuperAdmin', 'platformCompanyFinanceService', e);
    return { ok: false, error: 'register_failed' };
  }
}

export async function listCompanyPaymentRecordsPlatformSuperAdmin(
  companyId: string,
  options?: { limit?: number; offset?: number },
): Promise<ListCompanyPaymentsResult> {
  const limit = options?.limit ?? 50;
  const offset = options?.offset ?? 0;
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('list_company_payment_records_platform_super_admin', {
      p_company_id: companyId,
      p_limit: limit,
      p_offset: offset,
    });

    if (error) {
      logger.error('list_company_payment_records_platform_super_admin', 'platformCompanyFinanceService', error);
      const deploy = mapRpcDeployError(error);
      if (deploy) return { ok: false, payments: [], error: deploy };
      return { ok: false, payments: [], error: 'list_failed' };
    }

    if (!data?.ok) {
      return {
        ok: false,
        payments: [],
        error: (data?.error as string) ?? 'unauthorized',
      };
    }

    const raw = (data.payments as unknown[]) ?? [];
    return {
      ok: true,
      payments: raw.map((row) => mapPaymentRow(row as Record<string, unknown>)),
      limit: data.limit != null ? Number(data.limit) : limit,
      offset: data.offset != null ? Number(data.offset) : offset,
      totalCount: data.total_count != null ? Number(data.total_count) : undefined,
      hasMore: data.has_more === true,
    };
  } catch (e) {
    logger.error('listCompanyPaymentRecordsPlatformSuperAdmin', 'platformCompanyFinanceService', e);
    return { ok: false, payments: [], error: 'list_failed' };
  }
}

export type ManualPaymentFormInput = {
  amount: string;
  receivedAt: string;
  externalReference?: string;
  ackNoReference?: boolean;
};

/** Validação client-side (UX); autoridade permanece na RPC. */
export function validateManualPaymentForm(input: ManualPaymentFormInput): string | null {
  if (!normalizeDecimalAmountString(input.amount).ok) {
    return ERROR_MESSAGES.invalid_amount;
  }
  const received = new Date(input.receivedAt);
  if (Number.isNaN(received.getTime())) {
    return ERROR_MESSAGES.invalid_received_at;
  }
  const tomorrow = new Date();
  tomorrow.setDate(tomorrow.getDate() + 1);
  if (received > tomorrow) {
    return ERROR_MESSAGES.received_at_in_future;
  }
  const ref = input.externalReference?.trim();
  if (ref && ref.length < 3) {
    return ERROR_MESSAGES.invalid_reference;
  }
  if (!ref && !input.ackNoReference) {
    return ERROR_MESSAGES.reference_required_or_ack;
  }
  return null;
}