/**
 * Serviço de Integração com Cakto
 * Gerencia pagamentos, assinaturas e recargas
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import type { User } from '../types';
import { assertNoClientPaidActivation } from './billingSecurity';

const OBSOLETE_SERVER_ACTIVATION =
  'Ativação paga descontinuada no paymentService. Use webhooks Cakto/Stripe (Edge Functions).';

// Tipos de recarga conforme página de vendas
export type RechargeType = 'turbo' | 'reserve' | 'pass_libre';

export interface RechargeConfig {
  type: RechargeType;
  name: string;
  price: number;
  description: string;
  caktoCheckoutId: string;
  // Configurações específicas
  minutes?: number; // Para turbo e reserve
  validityHours?: number; // Para turbo (24h)
  validityDays?: number; // Para pass_libre (30 dias)
  unlimited?: boolean; // Para pass_libre
}

// Configuração de recargas conforme página de vendas
export const RECHARGE_CONFIGS: Record<RechargeType, RechargeConfig> = {
  turbo: {
    type: 'turbo',
    name: 'Ajuda Rápida',
    price: 5.00,
    description: '+20 Minutos de Voz',
    caktoCheckoutId: 'TURBO_CHECKOUT_ID', // TODO: Obter ID real da Cakto
    minutes: 20,
    validityHours: 24,
  },
  reserve: {
    type: 'reserve',
    name: 'Minutos de Reserva',
    price: 12.90,
    description: '+100 Minutos de Voz',
    caktoCheckoutId: 'RESERVE_CHECKOUT_ID', // TODO: Obter ID real da Cakto
    minutes: 100,
    // Não expira
  },
  pass_libre: {
    type: 'pass_libre',
    name: 'Conversa Ilimitada',
    price: 19.90,
    description: 'Ilimitado por 30 dias',
    caktoCheckoutId: 'PASS_LIBRE_CHECKOUT_ID', // TODO: Obter ID real da Cakto
    unlimited: true,
    validityDays: 30,
  },
};

/**
 * Obtém link de checkout da Cakto para um plano de assinatura
 */
export function getCaktoCheckoutLink(planName: string): string | null {
  const baseUrl = 'https://pay.cakto.com.br/';

  const mapping: Record<string, string> = {
    // Planos B2C
    monthly: '3ujuqzz_703304',
    annual_vip: 'xphpm5f_703310',

    // Planos B2B (Academias)
    academy_starter: 'cemyp2n_668537',
    academy_growth: 'vi6djzq_668541',
    academy_pro: '3dis6ds_668546',

    // Planos Personal Trainer
    personal_team_5: '3dgheuc_666289',
    personal_team_15: '3etp85e_666303',
  };

  const checkoutId = mapping[planName];
  if (!checkoutId) {
    return null;
  }

  return `${baseUrl}${checkoutId}`;
}

/**
 * Obtém link de checkout da Cakto para uma recarga
 */
export function getCaktoRechargeLink(rechargeType: RechargeType): string | null {
  const config = RECHARGE_CONFIGS[rechargeType];
  if (!config || !config.caktoCheckoutId) {
    return null;
  }

  // Se o ID ainda não foi configurado (tem TODO), retornar null
  if (config.caktoCheckoutId.includes('CHECKOUT_ID')) {
    logger.warn(`Checkout ID não configurado para recarga ${rechargeType}`, 'paymentService');
    return null;
  }

  return `https://pay.cakto.com.br/${config.caktoCheckoutId}`;
}

/**
 * Inicia processo de checkout para assinatura
 */
export async function initiateSubscriptionCheckout(
  planName: string,
  userId: string,
  userEmail?: string
): Promise<{ checkoutUrl: string; paymentId?: string }> {
  const checkoutUrl = getCaktoCheckoutLink(planName);

  if (!checkoutUrl) {
    throw new Error(`Plano ${planName} não possui link de checkout configurado`);
  }

  // Criar registro de pagamento pendente no Supabase
  const supabase = getSupabaseClient();
  const { data: paymentRecord, error } = await supabase
    .from('payments')
    .insert({
      user_id: userId,
      amount: 0, // Será atualizado pelo webhook
      currency: 'BRL',
      status: 'pending',
      payment_provider: 'cakto',
      payment_type: 'subscription',
      metadata: {
        plan_name: planName,
        user_email: userEmail,
      },
    })
    .select()
    .single();

  if (error) {
    logger.error('Erro ao criar registro de pagamento', 'paymentService', error);
    // Continuar mesmo se falhar - o webhook pode criar o registro
  }

  return {
    checkoutUrl,
    paymentId: paymentRecord?.id,
  };
}

/**
 * Inicia processo de checkout para recarga
 */
export async function initiateRechargeCheckout(
  rechargeType: RechargeType,
  userId: string
): Promise<{ checkoutUrl: string; paymentId?: string }> {
  const config = RECHARGE_CONFIGS[rechargeType];
  const checkoutUrl = getCaktoRechargeLink(rechargeType);

  if (!checkoutUrl) {
    throw new Error(`Recarga ${rechargeType} não possui link de checkout configurado`);
  }

  // Criar registro de pagamento pendente no Supabase
  const supabase = getSupabaseClient();
  const { data: paymentRecord, error } = await supabase
    .from('payments')
    .insert({
      user_id: userId,
      amount: config.price,
      currency: 'BRL',
      status: 'pending',
      payment_provider: 'cakto',
      payment_type: 'recharge',
      metadata: {
        recharge_type: rechargeType,
        recharge_config: config,
      },
    })
    .select()
    .single();

  if (error) {
    logger.error('Erro ao criar registro de pagamento de recarga', 'paymentService', error);
    // Continuar mesmo se falhar - o webhook pode criar o registro
  }

  return {
    checkoutUrl,
    paymentId: paymentRecord?.id,
  };
}

/**
 * @deprecated Processamento só em `cakto-webhook` / `stripe-webhook`.
 */
export async function processPaymentConfirmation(
  _caktoPaymentId: string,
  _status: 'paid' | 'failed' | 'refunded',
  _metadata?: Record<string, unknown>
): Promise<void> {
  assertNoClientPaidActivation('processPaymentConfirmation');
  throw new Error(OBSOLETE_SERVER_ACTIVATION);
}

/**
 * Verifica se usuário tem recarga ativa
 */
export async function hasActiveRecharge(
  userId: string,
  rechargeType: RechargeType
): Promise<boolean> {
  const supabase = getSupabaseClient();
  const now = new Date().toISOString();

  const { data, error } = await supabase
    .from('recharges')
    .select('id')
    .eq('user_id', userId)
    .eq('recharge_type', rechargeType)
    .eq('status', 'active')
    .or(`expires_at.is.null,expires_at.gt.${now}`)
    .limit(1)
    .maybeSingle();

  if (error) {
    logger.error('Erro ao verificar recarga', 'paymentService', error);
    return false;
  }

  return !!data;
}
