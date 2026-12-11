/**
 * Limites de trial — voz (demais contadores nutricionais legados permanecem só no banco).
 */

import type { User } from '../types';
import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export interface TrialLimitsStatus {
  voice: {
    dailyLimitSeconds: number;
    canUse: boolean;
    remainingToday: number;
    totalUsedInTrial: number;
    totalAvailableInTrial: number;
  };
}

function isInTrial(user: User): boolean {
  return (
    user.trialActive === true &&
    Boolean(user.trialExpiresAt) &&
    new Date(user.trialExpiresAt!) > new Date()
  );
}

/**
 * Obtém o status dos limites de trial (apenas voz no app atual).
 */
export async function getTrialLimitsStatus(user: User): Promise<TrialLimitsStatus> {
  if (!isInTrial(user)) {
    return {
      voice: {
        dailyLimitSeconds: 900,
        canUse: true,
        remainingToday: 900,
        totalUsedInTrial: 0,
        totalAvailableInTrial: 900,
      },
    };
  }

  const supabase = getSupabaseClient();
  const { data: userData, error } = await supabase
    .from('users')
    .select(
      'voice_daily_limit_seconds, voice_used_today_seconds, last_usage_date, trial_voice_total_seconds',
    )
    .eq('id', user.id || '')
    .single();

  if (error || !userData) {
    logger.warn('Erro ao buscar limites de trial, usando valores padrão', 'trialLimitsService', error);
    return {
      voice: {
        dailyLimitSeconds: 300,
        canUse: true,
        remainingToday: 300,
        totalUsedInTrial: 0,
        totalAvailableInTrial: 900,
      },
    };
  }

  const dailyLimitSeconds = userData.voice_daily_limit_seconds || 300;
  const totalAvailableInTrial = 900;
  const totalUsedInTrial = userData.trial_voice_total_seconds || 0;

  const today = new Date().toISOString().split('T')[0];
  const lastUsageDate = userData.last_usage_date
    ? new Date(userData.last_usage_date).toISOString().split('T')[0]
    : null;

  let usedToday = userData.voice_used_today_seconds || 0;
  if (lastUsageDate !== today) {
    usedToday = 0;
  }

  const remainingToday = Math.max(0, dailyLimitSeconds - usedToday);
  const remainingInTrial = Math.max(0, totalAvailableInTrial - totalUsedInTrial);
  const canUseVoice = remainingInTrial > 0 && remainingToday > 0;

  return {
    voice: {
      dailyLimitSeconds,
      canUse: canUseVoice,
      remainingToday,
      totalUsedInTrial,
      totalAvailableInTrial,
    },
  };
}

/**
 * Registra uso de voz durante o trial
 */
export async function recordTrialVoiceUsage(
  userId: string,
  secondsUsed: number,
): Promise<{ success: boolean; error?: string }> {
  try {
    const supabase = getSupabaseClient();

    const { data: userData, error: fetchError } = await supabase
      .from('users')
      .select('trial_voice_total_seconds, voice_used_today_seconds, last_usage_date')
      .eq('id', userId)
      .single();

    if (fetchError || !userData) {
      return { success: false, error: 'Erro ao buscar dados do usuário' };
    }

    const now = new Date();
    const today = now.toISOString().split('T')[0];
    const lastUsageDate = userData.last_usage_date
      ? new Date(userData.last_usage_date).toISOString().split('T')[0]
      : null;

    let usedToday = userData.voice_used_today_seconds || 0;
    if (lastUsageDate !== today) {
      usedToday = 0;
    }

    const { error: updateError } = await supabase
      .from('users')
      .update({
        trial_voice_total_seconds: (userData.trial_voice_total_seconds || 0) + secondsUsed,
        voice_used_today_seconds: usedToday + secondsUsed,
        last_usage_date: now.toISOString(),
      })
      .eq('id', userId);

    if (updateError) {
      logger.error('Erro ao registrar uso de voz no trial', 'trialLimitsService', updateError);
      return { success: false, error: updateError.message };
    }

    return { success: true };
  } catch (error) {
    logger.error('Erro ao registrar uso de voz no trial', 'trialLimitsService', error);
    return { success: false, error: 'Erro ao registrar uso de voz' };
  }
}