/**
 * Serviço de recargas — benefícios só após pagamento confirmado (webhook ou RPC).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export interface Recharge {
  id: string;
  userId: string;
  type: 'turbo' | 'bank_100' | 'unlimited_30';
  caktoProductId: string;
  purchasedAt: Date;
  appliedAt?: Date;
  expiresAt?: Date;
  status: 'pending' | 'active' | 'used' | 'expired';
}

function assertNoClientRechargeApply(context: string): void {
  if (typeof window !== 'undefined') {
    throw new Error(
      `${context}: créditos de recarga só podem ser aplicados após confirmação de pagamento (webhook ou RPC apply_paid_recharge).`
    );
  }
}

/**
 * @deprecated Use webhook Cakto ou RPC apply_paid_recharge após migration 011.
 */
export async function applyRecharge(
  userId: string,
  rechargeType: 'turbo' | 'bank_100' | 'unlimited_30'
): Promise<void> {
  assertNoClientRechargeApply('applyRecharge');
  void userId;
  void rechargeType;
}

/**
 * Aplica benefícios de uma recarga já paga (idempotente).
 */
export async function applyPaidRechargeById(rechargeId: string): Promise<void> {
  const supabase = getSupabaseClient();
  const { data: authUser } = await supabase.auth.getUser();
  if (!authUser.user) {
    throw new Error('Usuário não autenticado');
  }

  const { data, error } = await supabase.rpc('apply_paid_recharge', {
    p_recharge_id: rechargeId,
  });

  if (error) {
    logger.error('Erro RPC apply_paid_recharge', 'rechargeService', error);
    throw new Error(error.message || 'Não foi possível aplicar a recarga');
  }

  if (!data?.ok) {
    throw new Error('Recarga não pôde ser aplicada');
  }
}

/**
 * @deprecated Processamento em lote só no webhook/backend.
 */
export async function processPendingRecharges(userId: string): Promise<void> {
  assertNoClientRechargeApply('processPendingRecharges');
  void userId;
}

export async function listPaidRechargesPendingApply(userId: string): Promise<
  Array<{ id: string; recharge_type: string; status: string; payment_status: string | null }>
> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase
    .from('recharges')
    .select('id, recharge_type, status, payment_status')
    .eq('user_id', userId)
    .eq('payment_status', 'paid')
    .in('status', ['pending', 'active'])
    .order('created_at', { ascending: false });

  if (error) {
    logger.warn('Erro ao listar recargas', 'rechargeService', error);
    return [];
  }
  return data || [];
}
