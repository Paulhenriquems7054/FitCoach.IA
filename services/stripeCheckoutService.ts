/**
 * Checkout Stripe via Edge Function (JWT do usuário — sem userId arbitrário).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export async function createStripeCheckoutSession(
  planId: string,
  billingCycle: 'monthly' | 'yearly' = 'monthly'
): Promise<{ sessionId: string; url: string }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('create-checkout-session', {
    body: { planId, billingCycle },
  });

  if (error) {
    logger.error('Erro ao criar sessão Stripe', 'stripeCheckoutService', error);
    throw new Error(error.message || 'Erro ao iniciar checkout Stripe');
  }

  if (!data?.url) {
    throw new Error('Resposta inválida do checkout Stripe');
  }

  return { sessionId: data.sessionId, url: data.url };
}

export async function getStripeCheckoutSessionStatus(
  sessionId: string
): Promise<{ status: string; paymentStatus?: string; subscriptionId?: string }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('get-checkout-session', {
    body: { sessionId },
  });

  if (error) {
    logger.error('Erro ao consultar sessão Stripe', 'stripeCheckoutService', error);
    throw new Error(error.message || 'Erro ao consultar sessão');
  }

  return data;
}
