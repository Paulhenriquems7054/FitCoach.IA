/**
 * Código compartilhado de adesão à academia (migration 022).
 * Preview/resgate somente via RPC — sem SELECT direto em companies.join_code.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export type JoinCodeError =
  | 'unauthorized'
  | 'invalid_code'
  | 'academy_unavailable'
  | 'subscription_inactive'
  | 'payment_required'
  | 'subscription_expired'
  | 'no_available_seats'
  | 'already_linked'
  | 'rate_limited'
  | 'success'
  | 'join_code_not_configured'
  | 'rpc_unavailable';

const ERROR_MESSAGES: Record<string, string> = {
  unauthorized: 'Faça login para continuar.',
  invalid_code: 'Código inválido ou indisponível.',
  rpc_unavailable:
    'O servidor não expôs a função de vínculo (erro de API Supabase). Aplique no SQL Editor os hotfixes em docs/sql/FASE_JOIN_CODE_HOTFIX_*.sql e recarregue a página.',
  academy_unavailable: 'Esta academia não está disponível no momento.',
  payment_required: 'Esta academia não está disponível no momento.',
  subscription_expired: 'Esta academia não está disponível no momento.',
  subscription_inactive: 'Esta academia não está disponível no momento.',
  no_available_seats: 'Não há vagas disponíveis. Fale com a academia.',
  already_linked: 'Você já está vinculado a esta academia.',
  rate_limited: 'Muitas tentativas. Aguarde alguns minutos.',
  join_code_not_configured: 'Código ainda não configurado. Tente mais tarde.',
};

export function mapJoinCodeError(code?: string): string {
  if (!code) return ERROR_MESSAGES.invalid_code;
  return ERROR_MESSAGES[code] ?? ERROR_MESSAGES.invalid_code;
}

function classifyJoinRpcTransportError(error: {
  code?: string;
  message?: string;
  details?: string;
}): JoinCodeError {
  const pgCode = error.code ?? '';
  const msg = `${error.message ?? ''} ${error.details ?? ''}`.toLowerCase();
  if (
    pgCode === 'PGRST202' ||
    pgCode === '42883' ||
    msg.includes('could not find the function') ||
    msg.includes('not found') ||
    msg.includes('404')
  ) {
    return 'rpc_unavailable';
  }
  return 'invalid_code';
}

export async function previewCompanyJoinCode(code: string): Promise<{
  ok: boolean;
  error?: JoinCodeError;
  companyDisplayName?: string;
  seatsAvailable?: number | null;
  alreadyLinked?: boolean;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('preview_company_join_code', {
      p_code: code.trim(),
    });

    if (error) {
      logger.error('preview_company_join_code', 'joinCodeService', error);
      return { ok: false, error: classifyJoinRpcTransportError(error) };
    }

    if (!data) {
      return { ok: false, error: 'invalid_code' };
    }

    const err = data.error as JoinCodeError | undefined;
    if (data.already_linked === true || err === 'already_linked') {
      return {
        ok: true,
        alreadyLinked: true,
        error: 'already_linked',
        companyDisplayName: data.company_display_name as string | undefined,
      };
    }

    if (data.ok !== true) {
      return { ok: false, error: err ?? 'invalid_code' };
    }

    return {
      ok: true,
      companyDisplayName: data.company_display_name as string | undefined,
      seatsAvailable: data.seats_available as number | null | undefined,
    };
  } catch (e) {
    logger.error('Erro preview join code', 'joinCodeService', e);
    return { ok: false, error: 'invalid_code' };
  }
}

export async function redeemCompanyJoinCode(code: string): Promise<{
  ok: boolean;
  error?: JoinCodeError;
  companyId?: string;
  seatsRemaining?: number | null;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data: auth } = await supabase.auth.getUser();
    if (!auth.user) {
      return { ok: false, error: 'unauthorized' };
    }

    const { data, error } = await supabase.rpc('redeem_company_join_code', {
      p_code: code.trim(),
    });

    if (error) {
      logger.error('redeem_company_join_code', 'joinCodeService', error);
      return { ok: false, error: classifyJoinRpcTransportError(error) };
    }

    if (!data) {
      return { ok: false, error: 'invalid_code' };
    }

    const err = data.error as JoinCodeError | undefined;
    if (data.ok === true && (err === 'already_linked' || err === 'success')) {
      return {
        ok: true,
        error: err,
        companyId: data.company_id as string | undefined,
        seatsRemaining: data.seats_remaining as number | null | undefined,
      };
    }

    return { ok: false, error: err ?? 'invalid_code' };
  } catch (e) {
    logger.error('Erro redeem join code', 'joinCodeService', e);
    return { ok: false, error: 'invalid_code' };
  }
}

export async function getOwnerJoinCode(companyId?: string): Promise<{
  ok: boolean;
  joinCode?: string;
  joinCodeMasked?: string;
  version?: number;
  rotatedAt?: string | null;
  revokedAt?: string | null;
  error?: JoinCodeError;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('get_owner_join_code', {
      p_company_id: companyId ?? null,
    });

    if (error || !data?.ok) {
      return { ok: false, error: (data?.error as JoinCodeError) ?? 'unauthorized' };
    }

    return {
      ok: true,
      joinCode: data.join_code as string,
      joinCodeMasked: data.join_code_masked as string,
      version: data.join_code_version as number,
      rotatedAt: data.join_code_rotated_at as string | null,
      revokedAt: data.join_code_revoked_at as string | null,
    };
  } catch (e) {
    logger.error('get_owner_join_code', 'joinCodeService', e);
    return { ok: false, error: 'unauthorized' };
  }
}

export async function rotateCompanyJoinCode(companyId: string): Promise<{
  ok: boolean;
  joinCode?: string;
  version?: number;
  error?: JoinCodeError;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('rotate_company_join_code', {
      p_company_id: companyId,
    });

    if (error || !data?.ok) {
      return { ok: false, error: (data?.error as JoinCodeError) ?? 'unauthorized' };
    }

    return {
      ok: true,
      joinCode: data.join_code as string,
      version: data.join_code_version as number,
    };
  } catch (e) {
    logger.error('rotate_company_join_code', 'joinCodeService', e);
    return { ok: false, error: 'unauthorized' };
  }
}