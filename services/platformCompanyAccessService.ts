/**
 * MASTER-03 — Vigência contratual e liberação operacional (Painel Master).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import type { Company } from './companyService';
import { isCompanyPaymentAllowed } from './companyOperationalAccessPolicy';

export type MasterAdminEvent = {
  id: string;
  event: string;
  actorUserId: string | null;
  createdAt: string;
  payload: Record<string, unknown>;
};

const ERROR_MESSAGES: Record<string, string> = {
  unauthorized: 'Acesso negado. Somente Super Admin.',
  not_found: 'Academia não encontrada.',
  invalid_payload: 'Dados inválidos.',
  invalid_dates: 'Informe início e fim válidos; o término deve ser posterior ao início.',
  plan_not_found: 'Plano não encontrado.',
  invalid_max_licenses: 'Número de vagas inválido.',
  payment_not_confirmed:
    'Pagamento não confirmado. Registre o PIX no Financeiro e use Confirmar pagamento antes de liberar.',
  contract_incomplete: 'Defina as datas de vigência antes de liberar.',
  contract_expired: 'Vigência expirada. Renove as datas antes de liberar ou reativar.',
  contract_not_started: 'A data de início ainda não foi atingida.',
  not_suspended: 'A academia não está suspensa.',
  update_failed: 'Falha ao atualizar contrato.',
  release_failed: 'Falha ao liberar acesso.',
  suspend_failed: 'Falha ao suspender.',
  reactivate_failed: 'Falha ao reativar.',
  rpc_not_deployed:
    'RPC ausente. Aplique supabase/migrations/056_company_contract_access_master.sql quando autorizado.',
};

function mapRpcDeployError(error: { code?: string; message?: string }): string | null {
  const code = error.code ?? '';
  const msg = (error.message ?? '').toLowerCase();
  if (code === 'PGRST202' || msg.includes('could not find the function')) {
    return 'rpc_not_deployed';
  }
  return null;
}

export function mapCompanyAccessError(code?: string): string {
  if (!code) return ERROR_MESSAGES.update_failed;
  return ERROR_MESSAGES[code] ?? ERROR_MESSAGES.update_failed;
}

export type UpdateContractPayload = {
  companyId: string;
  startedAt: string;
  expiresAt: string;
  planType?: Company['planType'];
  maxLicenses?: number;
  eventKind?: 'master_contract_updated' | 'master_contract_renewed';
};

export async function updateCompanyContractPlatformSuperAdmin(
  payload: UpdateContractPayload,
): Promise<{ ok: boolean; error?: string }> {
  if (new Date(payload.expiresAt).getTime() <= new Date(payload.startedAt).getTime()) {
    return { ok: false, error: 'invalid_dates' };
  }
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('update_company_contract_platform_super_admin', {
      p_payload: {
        company_id: payload.companyId,
        started_at: payload.startedAt,
        expires_at: payload.expiresAt,
        plan_type: payload.planType ?? null,
        max_licenses: payload.maxLicenses ?? null,
        event_kind: payload.eventKind ?? 'master_contract_updated',
      },
    });
    if (error) {
      logger.error('update_company_contract_platform_super_admin', 'platformCompanyAccessService', error);
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'update_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'update_failed' };
    return { ok: true };
  } catch (e) {
    logger.error('updateCompanyContractPlatformSuperAdmin', 'platformCompanyAccessService', e);
    return { ok: false, error: 'update_failed' };
  }
}

export async function releaseCompanyAccessPlatformSuperAdmin(
  companyId: string,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('release_company_access_platform_super_admin', {
      p_company_id: companyId,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'release_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'release_failed' };
    return { ok: true };
  } catch (e) {
    logger.error('releaseCompanyAccessPlatformSuperAdmin', 'platformCompanyAccessService', e);
    return { ok: false, error: 'release_failed' };
  }
}

export async function suspendCompanyAccessPlatformSuperAdmin(
  companyId: string,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('suspend_company_access_platform_super_admin', {
      p_company_id: companyId,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'suspend_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'suspend_failed' };
    return { ok: true };
  } catch (e) {
    return { ok: false, error: 'suspend_failed' };
  }
}

export async function reactivateCompanyAccessPlatformSuperAdmin(
  companyId: string,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('reactivate_company_access_platform_super_admin', {
      p_company_id: companyId,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, error: deploy ?? 'reactivate_failed' };
    }
    if (!data?.ok) return { ok: false, error: (data?.error as string) ?? 'reactivate_failed' };
    return { ok: true };
  } catch (e) {
    return { ok: false, error: 'reactivate_failed' };
  }
}

export async function listCompanyMasterAdminEventsPlatformSuperAdmin(
  companyId: string,
  limit = 30,
): Promise<{ ok: boolean; events: MasterAdminEvent[]; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('list_company_master_admin_events_platform_super_admin', {
      p_company_id: companyId,
      p_limit: limit,
    });
    if (error) {
      const deploy = mapRpcDeployError(error);
      return { ok: false, events: [], error: deploy ?? 'update_failed' };
    }
    if (!data?.ok) {
      return { ok: false, events: [], error: (data?.error as string) ?? 'unauthorized' };
    }
    const raw = (data.events as unknown[]) ?? [];
    const events = raw.map((row) => {
      const r = row as Record<string, unknown>;
      return {
        id: String(r.id),
        event: String(r.event),
        actorUserId: r.actor_user_id != null ? String(r.actor_user_id) : null,
        createdAt: String(r.created_at),
        payload: (r.payload as Record<string, unknown>) ?? {},
      };
    });
    return { ok: true, events };
  } catch {
    return { ok: false, events: [], error: 'update_failed' };
  }
}

/** Rótulo operacional derivado (UI); autoridade permanece no backend nas RPCs. */
export function deriveOperationalLabel(company: {
  status: string;
  paymentStatus: string;
  expiresAt: string | null;
  accessGrantedAt?: string | null;
  confirmedPaymentsCount?: number;
  paymentsCount?: number;
}): string {
  const now = Date.now();
  const exp = company.expiresAt ? new Date(company.expiresAt).getTime() : null;
  if (exp != null && exp <= now) return 'Expirada';
  if (company.status === 'inactive') return 'Inativa (aguardando liberação)';
  if (company.status === 'suspended') return 'Suspensa';
  if (
    (company.paymentsCount ?? 0) > 0 &&
    (company.confirmedPaymentsCount ?? 0) === 0 &&
    company.paymentStatus === 'pending'
  ) {
    return 'PIX registrado (não confirmado)';
  }
  if (!isCompanyPaymentAllowed(company.paymentStatus)) return 'Pendente (pagamento)';
  if (company.status === 'active' && company.accessGrantedAt) return 'Ativa (liberada)';
  if (company.status === 'active') return 'Ativa (sem liberação registrada)';
  return company.status;
}

export function daysRemaining(expiresAt: string | null): number | null {
  if (!expiresAt) return null;
  const diff = new Date(expiresAt).getTime() - Date.now();
  return Math.ceil(diff / (1000 * 60 * 60 * 24));
}