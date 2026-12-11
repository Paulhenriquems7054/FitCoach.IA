/**
 * Serviço de cancelamento de assinaturas
 * Banco atualizado via RPC; provedor (Cakto) notificado quando aplicável.
 */

import { getSupabaseClient } from './supabaseService';
import { cancelCaktoSubscription } from './caktoService';
import { logger } from '../utils/logger';

/**
 * Cancela uma assinatura ativa
 */
export async function cancelSubscription(
  userId: string,
  reason?: string
): Promise<{ success: boolean; error?: string }> {
  const supabase = getSupabaseClient();

  const { data: subscription, error } = await supabase
    .from('user_subscriptions')
    .select('*')
    .eq('user_id', userId)
    .in('status', ['active', 'trialing'])
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error || !subscription) {
    return { success: false, error: 'Assinatura não encontrada' };
  }

  const paymentId = subscription.payment_method_id || subscription.provider_payment_id;
  const provider = subscription.payment_provider;

  if (paymentId && provider === 'cakto') {
    const caktoResult = await cancelCaktoSubscription(paymentId);
    if (!caktoResult.success) {
      logger.warn('Erro ao cancelar na Cakto; RPC ainda será solicitado', 'cancellationService', {
        error: caktoResult.error,
      });
    }
  }

  const useImmediate =
    provider === 'activation_code' || provider === 'master_code' || provider === 'promo';

  const { error: rpcError } = await supabase.rpc('request_subscription_cancel', {
    p_immediate: useImmediate,
  });

  if (rpcError) {
    return { success: false, error: rpcError.message || 'Erro ao solicitar cancelamento' };
  }

  if (reason) {
    logger.info(`Cancelamento solicitado: ${reason}`, 'cancellationService', { userId });
  }

  try {
    const { autoSetupGymApiKey } = await import('./gymApiKeyService');
    await autoSetupGymApiKey(userId, 'canceled');
  } catch (apiKeyError) {
    logger.warn('Erro ao ajustar API da academia (não crítico)', 'cancellationService', apiKeyError);
  }

  return { success: true };
}

async function calculateProportionalRefund(_subscription: Record<string, unknown>): Promise<void> {
  logger.info('Reembolso proporcional: processar via provedor de pagamento', 'cancellationService');
}
