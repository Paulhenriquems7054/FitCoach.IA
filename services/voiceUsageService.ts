/**
 * Serviço de controle de uso de minutos de voz
 * Débito via RPC consume_b2c_voice_seconds (Fase 018).
 */

import { consumeVoiceSeconds } from './usageLimitService';

/**
 * Registra o uso de minutos de voz (delega ao backend atômico).
 */
export async function useVoiceMinutes(
  userId: string,
  minutesUsed: number
): Promise<{ success: boolean; remaining: number }> {
  if (minutesUsed <= 0) {
    return { success: true, remaining: 0 };
  }

  const seconds = Math.ceil(minutesUsed * 60);
  const result = await consumeVoiceSeconds(seconds);

  if (!result.success) {
    return { success: false, remaining: 0 };
  }

  return { success: true, remaining: 0 };
}

/**
 * Obtém os minutos de voz disponíveis
 */
export async function getAvailableVoiceMinutes(userId: string): Promise<{
  dailyRemaining: number;
  bankAvailable: number;
  isUnlimited: boolean;
  unlimitedUntil?: Date;
}> {
  try {
    const supabase = getSupabaseClient();

    // Buscar dados do usuário
    const { data: userData } = await supabase
      .from('users')
      .select('voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, last_usage_date')
      .eq('id', userId)
      .single();

    if (!userData) {
      return {
        dailyRemaining: 0,
        bankAvailable: 0,
        isUnlimited: false,
      };
    }

    // Verificar reset diário
    const now = new Date();
    const today = now.toISOString().split('T')[0];
    const lastUsageDate = userData.last_usage_date
      ? new Date(userData.last_usage_date).toISOString().split('T')[0]
      : null;

    let dailyUsedSeconds = userData.voice_used_today_seconds || 0;
    if (lastUsageDate !== today) {
      dailyUsedSeconds = 0;
    }

    const dailyLimitSeconds = userData.voice_daily_limit_seconds || 900;
    const dailyRemainingSeconds = Math.max(0, dailyLimitSeconds - dailyUsedSeconds);
    const bankAvailableSeconds = userData.voice_balance_upsell || 0;

    // Verificar Passe Livre
    const { data: activePassLibre } = await supabase
      .from('recharges')
      .select('expires_at')
      .eq('user_id', userId)
      .eq('recharge_type', 'pass_libre')
      .eq('status', 'active')
      .gt('expires_at', now.toISOString())
      .order('expires_at', { ascending: false })
      .limit(1)
      .maybeSingle();

    const unlimitedUntil = activePassLibre?.expires_at
      ? new Date(activePassLibre.expires_at)
      : undefined;

    const isUnlimited = unlimitedUntil ? unlimitedUntil > now : false;

    return {
      dailyRemaining: Math.floor(dailyRemainingSeconds / 60),
      bankAvailable: Math.floor(bankAvailableSeconds / 60),
      isUnlimited,
      unlimitedUntil,
    };
  } catch (error) {
    return {
      dailyRemaining: 0,
      bankAvailable: 0,
      isUnlimited: false,
    };
  }
}

