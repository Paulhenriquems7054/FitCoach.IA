/**
 * Serviço para upgrade/downgrade de planos
 * Mudanças de plano pago redirecionam ao checkout; confirmação via webhook.
 */

import { getActiveSubscription, getSubscriptionPlans } from './supabaseService';
import { getCaktoCheckoutLink } from './paymentService';
import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export interface UpgradeDowngradeResult {
  success: boolean;
  error?: string;
  newSubscriptionId?: string;
  checkoutUrl?: string;
  requiresCheckout?: boolean;
}

/**
 * Agenda mudança de plano: downgrade cancela via RPC; upgrade/devolve URL Cakto.
 */
export async function changePlan(
  userId: string,
  newPlanName: string
): Promise<UpgradeDowngradeResult> {
  try {
    const supabase = getSupabaseClient();

    const currentSubscription = await getActiveSubscription(userId);

    if (!currentSubscription) {
      return { success: false, error: 'Nenhuma assinatura ativa encontrada' };
    }

    const plans = await getSubscriptionPlans();
    const newPlan = plans.find((p) => p.name === newPlanName);

    if (!newPlan) {
      return { success: false, error: 'Plano não encontrado' };
    }

    if (currentSubscription.plan_id === newPlan.id) {
      return { success: false, error: 'Usuário já possui este plano' };
    }

    const isUpgrade = isPlanUpgrade(currentSubscription.plan_id, newPlan.id, plans);

    if (isUpgrade) {
      const { error } = await supabase.rpc('set_cancel_at_period_end', {
        p_subscription_id: currentSubscription.id,
      });
      if (error) {
        logger.error('Erro ao agendar fim do plano atual', 'upgradeDowngradeService', error);
        return { success: false, error: 'Erro ao preparar upgrade' };
      }

      const checkoutUrl = getCaktoCheckoutLink(newPlanName);
      if (!checkoutUrl || checkoutUrl === '#') {
        const { createStripeCheckoutSession } = await import('./stripeCheckoutService');
        const session = await createStripeCheckoutSession(newPlan.id, 'monthly');
        return {
          success: true,
          requiresCheckout: true,
          checkoutUrl: session.url,
        };
      }

      return {
        success: true,
        requiresCheckout: true,
        checkoutUrl,
      };
    }

    const { error: cancelError } = await supabase.rpc('request_subscription_cancel', {
      p_immediate: false,
    });

    if (cancelError) {
      return { success: false, error: cancelError.message };
    }

    const checkoutUrl = getCaktoCheckoutLink(newPlanName) || undefined;
    return {
      success: true,
      requiresCheckout: true,
      checkoutUrl,
    };
  } catch (error) {
    logger.error('Erro ao alterar plano', 'upgradeDowngradeService', error);
    return { success: false, error: 'Erro inesperado ao alterar plano' };
  }
}

export async function getAvailablePlansForChange(userId: string): Promise<{
  current: Awaited<ReturnType<typeof getSubscriptionPlans>>[number] | null;
  available: Awaited<ReturnType<typeof getSubscriptionPlans>>;
}> {
  const currentSubscription = await getActiveSubscription(userId);
  const allPlans = await getSubscriptionPlans();

  if (!currentSubscription) {
    return { current: null, available: allPlans };
  }

  const current = allPlans.find((p) => p.id === currentSubscription.plan_id) ?? null;
  const available = allPlans.filter((p) => p.id !== currentSubscription.plan_id);

  return { current, available };
}

function isPlanUpgrade(
  currentPlanId: string,
  newPlanId: string,
  plans: Awaited<ReturnType<typeof getSubscriptionPlans>>
): boolean {
  const current = plans.find((p) => p.id === currentPlanId);
  const next = plans.find((p) => p.id === newPlanId);
  if (!current || !next) return false;
  const currentPrice = Number(current.price_monthly ?? 0);
  const newPrice = Number(next.price_monthly ?? 0);
  return newPrice > currentPrice;
}
