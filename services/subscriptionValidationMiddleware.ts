/**
 * Middleware de Validação de Assinatura
 *
 * MASTER-03.3: gate operacional autoritativo via RPC `check_company_operational_access`.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import {
  checkCompanyOperationalAccess,
  mapOperationalAccessCode,
} from './companyOperationalAccessRpcService';

export interface SubscriptionValidationResult {
  hasAccess: boolean;
  reason?: string;
  subscription?: unknown;
  company?: unknown;
  operationalCode?: string;
}

/**
 * Valida se uma academia tem acesso operacional (contrato, pagamento, liberação Master, assinatura vinculada).
 */
export async function validateGymSubscription(
  gymId: string,
): Promise<SubscriptionValidationResult> {
  try {
    const gate = await checkCompanyOperationalAccess(gymId);

    if (!gate.allowed) {
      const reason = mapOperationalAccessCode(gate.code);
      logger.warn(
        `Company ${gymId} gate operacional: ${gate.code}`,
        'subscriptionValidation',
      );
      return {
        hasAccess: false,
        reason,
        operationalCode: gate.code,
      };
    }

    return {
      hasAccess: true,
    };
  } catch (error) {
    logger.error('Erro ao validar assinatura', 'subscriptionValidation', error);
    return {
      hasAccess: false,
      reason: 'Erro ao validar assinatura',
    };
  }
}

/**
 * Valida se um usuário tem acesso (individual ou via academia)
 */
export async function validateUserAccess(
  userId: string,
): Promise<SubscriptionValidationResult> {
  const supabase = getSupabaseClient();

  try {
    const { data: user, error: userError } = await supabase
      .from('users')
      .select('gym_id, subscription_status, expiry_date, access_blocked')
      .eq('id', userId)
      .single();

    if (userError || !user) {
      logger.warn(`Usuário não encontrado: ${userId}`, 'subscriptionValidation');
      return {
        hasAccess: false,
        reason: 'Usuário não encontrado',
      };
    }

    if (user.access_blocked) {
      return {
        hasAccess: false,
        reason: 'Acesso bloqueado',
      };
    }

    const { getUserCompanyLinks, listActiveStudentCompanies } = await import(
      './userCompanyLinksService'
    );
    const { ok: linksOk, links } = await getUserCompanyLinks();
    if (linksOk && links.length > 0) {
      const studentCompanies = listActiveStudentCompanies(links);
      if (studentCompanies.length > 0) {
        for (const companyId of studentCompanies) {
          const gymResult = await validateGymSubscription(companyId);
          if (gymResult.hasAccess) {
            return gymResult;
          }
        }
        return {
          hasAccess: false,
          reason: 'Nenhuma academia vinculada com assinatura ativa',
        };
      }
    }

    if (user.gym_id) {
      return await validateGymSubscription(user.gym_id);
    }

    if (user.subscription_status !== 'active') {
      logger.warn(
        `Usuário ${userId} com status inativo: ${user.subscription_status}`,
        'subscriptionValidation',
      );
      return {
        hasAccess: false,
        reason: `Status de assinatura: ${user.subscription_status}`,
      };
    }

    if (user.expiry_date && new Date(user.expiry_date) < new Date()) {
      logger.warn(`Usuário ${userId} com assinatura expirada`, 'subscriptionValidation');
      return {
        hasAccess: false,
        reason: 'Assinatura expirada',
      };
    }

    return {
      hasAccess: true,
    };
  } catch (error) {
    logger.error('Erro ao validar acesso', 'subscriptionValidation', error);
    return {
      hasAccess: false,
      reason: 'Erro ao validar acesso',
    };
  }
}

export async function validateGymSubscriptionForCurrentUser(
  gymId: string,
): Promise<SubscriptionValidationResult> {
  const base = await validateGymSubscription(gymId);
  if (!base.hasAccess) {
    return base;
  }

  const supabase = getSupabaseClient();
  const { data: authData } = await supabase.auth.getUser();
  if (!authData?.user) {
    return { hasAccess: false, reason: 'Não autenticado' };
  }

  const { getPlatformAuthorizationContext, isCompanyAdminFromContext } = await import(
    './platformAuthorizationService'
  );
  const ctx = await getPlatformAuthorizationContext();
  if (ctx.isPlatformSuperAdmin || isCompanyAdminFromContext(ctx, gymId)) {
    return base;
  }

  const { getUserCompanyLinks, userHasCompanyAccess, canAccessCompanyAsStaff } = await import(
    './userCompanyLinksService'
  );
  const { ok, links } = await getUserCompanyLinks();
  if (!ok) {
    return { hasAccess: false, reason: 'Não foi possível validar vínculo com a academia' };
  }

  const linked =
    userHasCompanyAccess(links, gymId) || canAccessCompanyAsStaff(links, gymId);
  if (!linked) {
    return { hasAccess: false, reason: 'Sem vínculo ativo com esta academia' };
  }

  return base;
}

export async function requireActiveSubscription(
  gymId?: string,
  userId?: string,
): Promise<void> {
  let result: SubscriptionValidationResult;

  if (gymId) {
    result = await validateGymSubscriptionForCurrentUser(gymId);
  } else if (userId) {
    result = await validateUserAccess(userId);
  } else {
    throw new Error('gymId ou userId deve ser fornecido');
  }

  if (!result.hasAccess) {
    const error = new Error(result.reason || 'Acesso negado: assinatura inativa');
    (error as { code?: string }).code = 'SUBSCRIPTION_INACTIVE';
    throw error;
  }
}

export async function useSubscriptionAccess(): Promise<{
  hasAccess: boolean;
  isLoading: boolean;
  error?: string;
}> {
  const supabase = getSupabaseClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    return {
      hasAccess: false,
      isLoading: false,
      error: 'Usuário não autenticado',
    };
  }

  try {
    const result = await validateUserAccess(user.id);
    return {
      hasAccess: result.hasAccess,
      isLoading: false,
      error: result.reason,
    };
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Erro ao verificar acesso';
    logger.error('Erro ao verificar acesso', 'useSubscriptionAccess', error);
    return {
      hasAccess: false,
      isLoading: false,
      error: message,
    };
  }
}