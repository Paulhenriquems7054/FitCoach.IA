/**
 * FASE 046 — ativação administrativa (proprietário) via redeem_master_code.
 * FASE 046.4 — respostas anti-enumeração no mapeamento de erros.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export type ClaimAcademyError =
  | 'not_authenticated'
  | 'invalid_code'
  | 'already_owner'
  | 'rate_limited'
  | 'claim_failed'
  | 'rpc_not_deployed'
  | 'network'
  | 'use_join_code';

export type ClaimAcademyResult = {
  ok: boolean;
  error?: ClaimAcademyError;
  companyId?: string;
  companyName?: string;
  alreadyOwner?: boolean;
};

const GENERIC_DENIED_MESSAGE =
  'Código administrativo inválido ou não disponível. Confira com a plataforma FitCoach.IA ou tente mais tarde.';

const ERROR_MESSAGES: Record<ClaimAcademyError, string> = {
  not_authenticated:
    'Faça login com e-mail e senha do administrador da academia (não use conta demo ou usuário local).',
  invalid_code: GENERIC_DENIED_MESSAGE,
  already_owner: 'Você já é o administrador desta academia.',
  use_join_code:
    'Este código não é administrativo. Alunos devem usar Vincular à academia (#/academy-join).',
  claim_failed:
    'Não foi possível concluir a ativação no servidor. Aplique a migration 039 no Supabase ou use manual_bootstrap_gym_admin.sql.',
  rate_limited: 'Muitas tentativas. Aguarde alguns minutos e tente novamente.',
  rpc_not_deployed:
    'A função de ativação ainda não está no servidor. Aplique as migrations 027–029 no Supabase (SQL Editor) ou use o script manual_bootstrap_gym_admin.sql.',
  network: 'Falha de comunicação. Verifique sua conexão e tente novamente.',
};

export function mapClaimAcademyError(code?: ClaimAcademyError | string): string {
  if (!code) return GENERIC_DENIED_MESSAGE;
  return ERROR_MESSAGES[code as ClaimAcademyError] ?? GENERIC_DENIED_MESSAGE;
}

function normalizeRpcError(data: Record<string, unknown> | null): ClaimAcademyError {
  const err = String(data?.error ?? '');
  if (err === 'not_authenticated') {
    return 'not_authenticated';
  }
  if (err === 'rate_limited') {
    return 'rate_limited';
  }
  if (err === 'use_join_code') {
    return 'use_join_code';
  }
  if (err === 'already_owner') {
    return 'already_owner';
  }
  if (err === 'claim_failed') {
    return 'claim_failed';
  }
  return 'invalid_code';
}

type PostgrestLikeError = {
  code?: string;
  message?: string;
  details?: string;
  hint?: string;
};

/** Erro PostgREST (RPC antiga com RAISE, trigger billing, função ausente, etc.). */
function mapPostgrestRpcError(error: PostgrestLikeError): ClaimAcademyError {
  const code = error.code ?? '';
  const blob = [error.message, error.details, error.hint].filter(Boolean).join(' ').toLowerCase();

  if (code === 'PGRST202' || blob.includes('could not find the function')) {
    return 'rpc_not_deployed';
  }
  if (blob.includes('not_authenticated')) {
    return 'not_authenticated';
  }
  if (blob.includes('invalid_master_code') || blob.includes('invalid master')) {
    return 'invalid_code';
  }
  if (
    blob.includes('não permitida') ||
    blob.includes('not permitted') ||
    blob.includes('protect_users_billing') ||
    blob.includes('company_memberships') ||
    blob.includes('unique_company_membership') ||
    blob.includes('_master_claim_reserve_attempt') ||
    blob.includes('master_claim_attempts')
  ) {
    return 'rpc_not_deployed';
  }
  if (
    blob.includes('failed to fetch') ||
    blob.includes('networkerror') ||
    blob.includes('network request failed')
  ) {
    return 'network';
  }

  return 'claim_failed';
}

function readCompanyId(row: Record<string, unknown>): string | undefined {
  const id = row.company_id ?? row.companyId;
  return typeof id === 'string' ? id : id != null ? String(id) : undefined;
}

function readCompanyName(row: Record<string, unknown>): string | undefined {
  const name = row.company_name ?? row.name;
  return typeof name === 'string' ? name : undefined;
}

export async function fetchPendingCompanyAdminClaimHint(): Promise<{
  needsClaim: boolean;
  companyId?: string;
  companyName?: string;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('get_pending_company_admin_claim_hint');

    if (error) {
      logger.warn('get_pending_company_admin_claim_hint', 'claimAcademyService', error);
      return { needsClaim: false };
    }

    if (!data?.ok || data.needs_claim !== true) {
      return { needsClaim: false };
    }

    return {
      needsClaim: true,
      companyId: data.company_id as string | undefined,
      companyName: data.company_name as string | undefined,
    };
  } catch (e) {
    logger.warn('fetchPendingCompanyAdminClaimHint', 'claimAcademyService', e);
    return { needsClaim: false };
  }
}

export async function claimAcademyOwnership(
  masterCode: string,
  userId: string,
): Promise<ClaimAcademyResult> {
  const trimmed = masterCode.trim();
  if (!trimmed) {
    return { ok: false, error: 'invalid_code' };
  }

  try {
    const supabase = getSupabaseClient();
    const { data: { user: sessionUser }, error: sessionError } = await supabase.auth.getUser();
    if (sessionError || !sessionUser?.id) {
      return { ok: false, error: 'not_authenticated' };
    }
    if (userId && userId !== sessionUser.id) {
      logger.warn('claimAcademyOwnership: id do contexto difere da sessão Supabase', 'claimAcademyService', {
        contextUserId: userId,
        sessionUserId: sessionUser.id,
      });
    }

    const { data, error } = await supabase.rpc('redeem_master_code', {
      p_code: trimmed,
    });

    if (error) {
      const mapped = mapPostgrestRpcError(error);
      logger.error('redeem_master_code RPC falhou', 'claimAcademyService', {
        mapped,
        code: error.code,
        message: error.message,
      });
      return { ok: false, error: mapped };
    }

    const row = (data ?? {}) as Record<string, unknown>;

    if (row.error === 'use_join_code') {
      return { ok: false, error: 'use_join_code' };
    }

    const ok =
      row.ok === true ||
      (row.ok !== false && readCompanyId(row) != null && row.error !== 'invalid_code');

    if (!ok) {
      return { ok: false, error: normalizeRpcError(row) };
    }

    const alreadyOwner = row.error === 'already_owner';

    return {
      ok: true,
      error: alreadyOwner ? 'already_owner' : undefined,
      companyId: readCompanyId(row),
      companyName: readCompanyName(row),
      alreadyOwner,
    };
  } catch (e) {
    logger.error('claimAcademyOwnership', 'claimAcademyService', e);
    return { ok: false, error: 'invalid_code' };
  }
}