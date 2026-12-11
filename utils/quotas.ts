/**
 * Utilitários para limites e quotas por plano
 * Conforme documentação de lógica de planos
 */

export interface QuotaLimits {
  workoutAnalysisPerDay: number;
  customWorkoutsPerMonth: number;
  textMessagesPerDay: number;
  voiceMinutesPerDay: number;
}

/**
 * Retorna os limites de quota para um tipo de plano
 * Conforme documentação de lógica de planos
 */
export function getQuotaLimits(planType: string | null): QuotaLimits {
  const limits: Record<string, QuotaLimits> = {
    monthly: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    annual: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    annual_vip: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    academy_starter: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    academy_growth: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    academy_pro: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    personal_team_5: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
    personal_team_15: {
      workoutAnalysisPerDay: Infinity,
      customWorkoutsPerMonth: Infinity,
      textMessagesPerDay: Infinity,
      voiceMinutesPerDay: 15,
    },
  };

  return limits[planType || ''] || {
    workoutAnalysisPerDay: 0,
    customWorkoutsPerMonth: 0,
    textMessagesPerDay: 0,
    voiceMinutesPerDay: 0,
  };
}