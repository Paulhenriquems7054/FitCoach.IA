import { getSupabaseClient, getActiveSubscription } from './supabaseService';
import { logger } from '../utils/logger';

/**
 * Inicia um período de teste Premium (trial) de 7 dias para o usuário.
 * - Cria um registro em `user_subscriptions` com status `trialing`
 * - Usa o plano mensal (`monthly`) como base para o trial
 * - Não inicia se já houver assinatura ativa ou trial em andamento
 */
export async function startTrialPeriod(userId: string): Promise<void> {
  const supabase = getSupabaseClient();

  if (!userId) {
    throw new Error('Usuário não autenticado. Faça login para iniciar o período de teste.');
  }

  const { data: authUser } = await supabase.auth.getUser();
  if (!authUser.user || authUser.user.id !== userId) {
    throw new Error('Usuário não autenticado.');
  }

  const { data, error: rpcError } = await supabase.rpc('start_user_trial');

  if (rpcError) {
    logger.error('Erro RPC start_user_trial', 'trialService', rpcError);
    const msg = rpcError.message || '';
    if (msg.includes('subscription_already_active')) {
      throw new Error('Você já possui uma assinatura ativa ou um período de teste em andamento.');
    }
    if (msg.includes('trial_already_used')) {
      throw new Error('Você já utilizou um período de teste anteriormente.');
    }
    throw new Error('Não foi possível iniciar o período de teste. Tente novamente mais tarde.');
  }

  if (!data?.ok) {
    throw new Error('Não foi possível iniciar o período de teste.');
  }

  // Habilitar API para academia (mas usar chave global, não criar chave própria)
  try {
    const { autoSetupGymApiKey } = await import('./gymApiKeyService');
    await autoSetupGymApiKey(userId, 'trialing');
  } catch (apiKeyError) {
    // Não bloquear trial se falhar ao configurar API
    logger.warn('Erro ao configurar API para trial (não crítico)', 'trialService', apiKeyError);
  }

  const trialEnd = data?.trial_end as string | undefined;
  logger.info(
    `Trial Premium iniciado para usuário ${userId}${trialEnd ? ` até ${trialEnd}` : ''}`,
    'trialService'
  );
}

/**
 * Verifica se o usuário está em período de trial ativo.
 */
export async function checkTrialStatus(userId: string): Promise<boolean> {
  const supabase = getSupabaseClient();

  if (!userId) return false;

  const now = new Date().toISOString();

  const { data, error } = await supabase
    .from('user_subscriptions')
    .select('id')
    .eq('user_id', userId)
    .eq('status', 'trialing')
    .gt('current_period_end', now)
    .maybeSingle();

  if (error) {
    logger.warn('Erro ao verificar status de trial', 'trialService', error);
    return false;
  }

  return !!data;
}


