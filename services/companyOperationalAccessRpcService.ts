/**
 * MASTER-03.3 / 03.5 — Gate operacional via RPC (sem SELECT financeiro no cliente).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export type OperationalAccessCode =
  | 'operational_ok'
  | 'company_inactive'
  | 'payment_required'
  | 'payment_not_confirmed'
  | 'manual_payment_not_confirmed'
  | 'access_not_released'
  | 'contract_not_started'
  | 'contract_expired'
  | 'subscription_missing'
  | 'subscription_inactive'
  | 'subscription_expired'
  | 'subscription_period_unknown'
  | 'not_found'
  | 'forbidden'
  | 'check_failed'
  | 'rpc_not_deployed';

export type OperationalAccessCheck = {
  allowed: boolean;
  code: OperationalAccessCode;
};

const CODE_MESSAGES: Partial<Record<OperationalAccessCode, string>> = {
  company_inactive: 'Academia inativa ou aguardando liberação operacional',
  payment_required: 'Pagamento pendente ou inválido',
  payment_not_confirmed: 'Pagamento não confirmado',
  manual_payment_not_confirmed: 'PIX manual não confirmado no Painel Master',
  access_not_released: 'Acesso ainda não liberado pelo administrador',
  contract_not_started: 'Vigência contratual ainda não iniciou',
  contract_expired: 'Vigência contratual expirada',
  subscription_missing: 'Assinatura vinculada não encontrada',
  subscription_inactive: 'Assinatura vinculada inativa',
  subscription_expired: 'Assinatura vinculada expirada',
  subscription_period_unknown: 'Assinatura vinculada sem período válido definido',
  forbidden: 'Acesso negado',
  not_found: 'Academia não encontrada',
  check_failed: 'Falha ao validar acesso operacional',
  rpc_not_deployed:
    'Validação operacional indisponível. Aplique migrations 058–059 quando autorizado.',
};

export function mapOperationalAccessCode(code?: string): string {
  const key = (code ?? 'check_failed') as OperationalAccessCode;
  return CODE_MESSAGES[key] ?? CODE_MESSAGES.check_failed ?? 'Acesso negado';
}

const KNOWN_CODES = new Set<string>([
  'operational_ok',
  'company_inactive',
  'payment_required',
  'payment_not_confirmed',
  'manual_payment_not_confirmed',
  'access_not_released',
  'contract_not_started',
  'contract_expired',
  'subscription_missing',
  'subscription_inactive',
  'subscription_expired',
  'subscription_period_unknown',
  'not_found',
  'forbidden',
  'check_failed',
]);

export async function checkCompanyOperationalAccess(
  companyId: string,
): Promise<OperationalAccessCheck> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('check_company_operational_access', {
      p_company_id: companyId,
    });

    if (error) {
      const msg = (error.message ?? '').toLowerCase();
      if (error.code === 'PGRST202' || msg.includes('could not find the function')) {
        return { allowed: false, code: 'rpc_not_deployed' };
      }
      logger.error('check_company_operational_access', 'companyOperationalAccessRpcService', error);
      return { allowed: false, code: 'check_failed' };
    }

    if (data == null || typeof data !== 'object') {
      return { allowed: false, code: 'check_failed' };
    }

    const raw = data as Record<string, unknown>;
    const codeRaw = typeof raw.code === 'string' ? raw.code : 'check_failed';
    const code = (KNOWN_CODES.has(codeRaw) ? codeRaw : 'check_failed') as OperationalAccessCode;

    if (raw.ok !== true) {
      return { allowed: false, code };
    }

    if (raw.allowed !== true) {
      if (raw.allowed === undefined && code === 'operational_ok') {
        return { allowed: false, code: 'check_failed' };
      }
      return { allowed: false, code };
    }

    if (code !== 'operational_ok') {
      return { allowed: false, code: 'check_failed' };
    }

    return { allowed: true, code: 'operational_ok' };
  } catch (e) {
    logger.error('checkCompanyOperationalAccess', 'companyOperationalAccessRpcService', e);
    return { allowed: false, code: 'check_failed' };
  }
}