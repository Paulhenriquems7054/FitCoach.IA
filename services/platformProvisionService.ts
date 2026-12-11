/**
 * FASE 045 — provisionamento de academias pelo Super Admin (RPC no Postgres).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import type { Company } from './companyService';

/** Situação comercial definida pelo Super Admin (FASE 046). */
export type ProvisionCommercialKind =
  | 'pending_payment'
  | 'paid_confirmed'
  | 'trial'
  | 'pilot'
  | 'courtesy';

export type ProvisionCompanyPayload = {
  name: string;
  email: string;
  phone?: string;
  cnpj?: string;
  responsibleName?: string;
  planType: Company['planType'];
  maxLicenses?: number;
  commercialKind: ProvisionCommercialKind;
  /** Prazo em dias (trial, piloto, cortesia, pendente, pago). */
  validityDays: number;
  monthlyAmount?: number;
};

export type ProvisionCompanyResult = {
  ok: boolean;
  error?: string;
  companyId?: string;
  companyName?: string;
  joinCode?: string;
  masterCode?: string;
  planType?: string;
  maxLicenses?: number;
  email?: string;
  /** Conta admin da academia criada e vinculada como owner. */
  adminBootstrapOk?: boolean;
  adminBootstrapError?: string;
  adminUserId?: string;
  adminUsername?: string;
  /** Senha inicial (somente na resposta imediata pós-cadastro; não persistir). */
  adminInitialPassword?: string;
};

const ERROR_MESSAGES: Record<string, string> = {
  unauthorized: 'Acesso negado. Somente Super Admin pode cadastrar academias.',
  invalid_payload: 'Preencha nome, e-mail e plano.',
  duplicate_email: 'Já existe uma academia com este e-mail.',
  plan_not_found: 'Plano não encontrado no catálogo.',
  invalid_max_licenses: 'Capacidade de vagas inválida.',
  unique_violation: 'Conflito de unicidade (código ou e-mail). Tente novamente.',
  provision_failed: 'Falha ao provisionar academia.',
  invalid_commercial: 'Situação comercial inválida.',
  invalid_validity_days: 'Informe um prazo entre 1 e 1095 dias.',
  admin_bootstrap_failed: 'Academia criada, mas falhou ao criar o usuário administrador. Use claim-academy ou tente novamente.',
  invalid_admin_password: 'Senha inicial do administrador deve ter pelo menos 6 caracteres.',
  email_mismatch: 'E-mail do administrador não confere com o cadastro da academia.',
  bootstrap_failed: 'Não foi possível vincular o administrador à academia.',
  auth_create_failed: 'Falha ao criar login no Supabase Auth.',
  edge_not_deployed: 'Função de provisionamento do admin não está disponível (deploy da Edge Function necessário).',
  rpc_not_deployed:
    'A função de cadastro não existe no banco. Aplique as migrations 022 e 026–029 (ou 034) no Supabase SQL Editor.',
  rpc_permission_denied: 'Sem permissão para executar o cadastro no banco. Confirme papel Super Admin e GRANT da RPC.',
  not_found: 'Academia não encontrada.',
  invalid_status: 'Status inválido.',
  invalid_payment_status: 'Situação de pagamento inválida.',
  update_failed: 'Falha ao atualizar a academia.',
  rpc_not_deployed:
    'Função ausente no banco. Aplique a migration 037 (edição) ou 036 (listagem) no Supabase.',
};

function mapPostgrestRpcError(error: { code?: string; message?: string; details?: string }): string {
  const code = error.code ?? '';
  const msg = (error.message ?? '').toLowerCase();

  if (code === 'PGRST202' || msg.includes('could not find the function')) {
    return 'rpc_not_deployed';
  }
  if (code === '42501' || msg.includes('permission denied')) {
    return 'rpc_permission_denied';
  }
  if (msg.includes('generate_master_code') || msg.includes('allocate_unique_join_code')) {
    return 'provision_failed';
  }
  return 'provision_failed';
}

export function mapProvisionError(code?: string): string {
  if (!code) return ERROR_MESSAGES.provision_failed;
  const base = ERROR_MESSAGES[code] ?? ERROR_MESSAGES.provision_failed;
  if (code === 'provision_failed') {
    return `${base} Rode supabase/diagnose_provision_academy.sql e aplique migrations/034_provision_academy_prerequisites.sql no SQL Editor.`;
  }
  return base;
}

export type ProvisionAcademyBundlePayload = ProvisionCompanyPayload & {
  adminPassword: string;
  adminUsername?: string;
};

export async function provisionCompanyForPlatformSuperAdmin(
  payload: ProvisionCompanyPayload,
): Promise<ProvisionCompanyResult> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('provision_company_for_platform_super_admin', {
      p_payload: {
        name: payload.name.trim(),
        email: payload.email.trim(),
        phone: payload.phone?.trim() || null,
        cnpj: payload.cnpj?.trim() || null,
        responsible_name: payload.responsibleName?.trim() || null,
        plan_type: payload.planType,
        max_licenses: payload.maxLicenses ?? null,
        commercial_kind: payload.commercialKind,
        validity_days: payload.validityDays,
        monthly_amount: payload.monthlyAmount ?? 0,
      },
    });

    if (error) {
      logger.error('provision_company_for_platform_super_admin', 'platformProvisionService', error);
      return { ok: false, error: mapPostgrestRpcError(error) };
    }

    if (!data?.ok) {
      const code = data?.error as string | undefined;
      if (code && typeof (data as { detail?: unknown }).detail !== 'undefined') {
        logger.warn(
          'provision RPC retornou detail ignorado no cliente',
          'platformProvisionService',
        );
      }
      return { ok: false, error: code };
    }

    return {
      ok: true,
      companyId: data.company_id as string,
      companyName: data.company_name as string,
      joinCode: data.join_code as string,
      masterCode: data.master_code as string,
      planType: data.plan_type as string,
      maxLicenses: data.max_licenses as number,
      email: data.email as string,
    };
  } catch (e) {
    logger.error('Erro provision company', 'platformProvisionService', e);
    return { ok: false, error: 'provision_failed' };
  }
}

export async function provisionAcademyWithGymAdmin(
  payload: ProvisionAcademyBundlePayload,
): Promise<ProvisionCompanyResult> {
  const pwd = payload.adminPassword?.trim() ?? '';
  if (pwd.length < 6) {
    return { ok: false, error: 'invalid_admin_password' };
  }

  const prov = await provisionCompanyForPlatformSuperAdmin(payload);
  if (!prov.ok || !prov.companyId) {
    return prov;
  }

  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.functions.invoke('platform-provision-gym-admin', {
      body: {
        company_id: prov.companyId,
        email: payload.email.trim(),
        password: pwd,
        username: payload.adminUsername?.trim() || null,
        nome: payload.responsibleName?.trim() || payload.name.trim(),
      },
    });

    if (error) {
      logger.error('platform-provision-gym-admin invoke', 'platformProvisionService', error);
      const fnMsg = (error as { message?: string }).message ?? '';
      if (fnMsg.toLowerCase().includes('function not found') || fnMsg.includes('404')) {
        return {
          ...prov,
          adminBootstrapOk: false,
          adminBootstrapError: 'edge_not_deployed',
        };
      }
      return {
        ...prov,
        adminBootstrapOk: false,
        adminBootstrapError: 'admin_bootstrap_failed',
      };
    }

    if (!data?.ok) {
      const code = (data?.error as string) ?? 'admin_bootstrap_failed';
      return {
        ...prov,
        adminBootstrapOk: false,
        adminBootstrapError: code,
        adminUserId: data?.user_id as string | undefined,
      };
    }

    return {
      ...prov,
      adminBootstrapOk: true,
      adminUserId: data.user_id as string,
      adminUsername: (data.username as string) ?? payload.adminUsername,
      adminInitialPassword: pwd,
    };
  } catch (e) {
    logger.error('provisionAcademyWithGymAdmin', 'platformProvisionService', e);
    return {
      ...prov,
      adminBootstrapOk: false,
      adminBootstrapError: 'admin_bootstrap_failed',
    };
  }
}

export type UpdateCompanyForPlatformPayload = {
  companyId: string;
  name: string;
  email: string;
  phone?: string;
  cnpj?: string;
  planType: Company['planType'];
  maxLicenses: number;
  status: 'active' | 'cancelled' | 'suspended' | 'inactive';
  paymentStatus: string;
  /** Se informado, recalcula validade a partir de hoje (1–1095 dias). */
  validityDays?: number;
};

export async function updateCompanyForPlatformSuperAdmin(
  payload: UpdateCompanyForPlatformPayload,
): Promise<{ ok: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('update_company_for_platform_super_admin', {
      p_payload: {
        company_id: payload.companyId,
        name: payload.name.trim(),
        email: payload.email.trim(),
        phone: payload.phone?.trim() ?? null,
        cnpj: payload.cnpj?.trim() ?? null,
        plan_type: payload.planType,
        max_licenses: payload.maxLicenses,
        status: payload.status,
        payment_status: payload.paymentStatus,
        validity_days: payload.validityDays ?? null,
      },
    });

    if (error) {
      logger.error('update_company_for_platform_super_admin', 'platformProvisionService', error);
      if (error.code === 'PGRST202' || (error.message ?? '').includes('Could not find the function')) {
        return { ok: false, error: 'rpc_not_deployed' };
      }
      return { ok: false, error: 'update_failed' };
    }

    if (!data?.ok) {
      return { ok: false, error: (data?.error as string) ?? 'update_failed' };
    }

    return { ok: true };
  } catch (e) {
    logger.error('updateCompanyForPlatformSuperAdmin', 'platformProvisionService', e);
    return { ok: false, error: 'update_failed' };
  }
}

export async function rotateJoinCodePlatformSuperAdmin(
  companyId: string,
  confirm: boolean,
): Promise<{ ok: boolean; joinCode?: string; message?: string; error?: string }> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('rotate_company_join_code_platform_super_admin', {
      p_company_id: companyId,
      p_confirm: confirm,
    });

    if (error || !data?.ok) {
      return { ok: false, error: (data?.error as string) ?? 'provision_failed' };
    }

    return {
      ok: true,
      joinCode: data.join_code as string,
      message: data.message as string,
    };
  } catch (e) {
    logger.error('rotate join code platform', 'platformProvisionService', e);
    return { ok: false, error: 'provision_failed' };
  }
}