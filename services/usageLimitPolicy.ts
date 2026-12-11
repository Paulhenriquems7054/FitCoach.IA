/**
 * Política de verificação comercial (voz/texto) — separada do rate limit técnico na Edge.
 * Em produção BYOK, evitar fail-open que libera IA sem cotas verificadas.
 */

/** Apenas dev local: VITE_USAGE_LIMIT_RELAXED=true restaura fail-open legado em erros técnicos. */
export function isUsageLimitRelaxedMode(): boolean {
  try {
    return import.meta.env.DEV === true && import.meta.env.VITE_USAGE_LIMIT_RELAXED === 'true';
  } catch {
    return false;
  }
}

/** Sem sessão/perfil: bloquear voz (antes liberava ilimitado). Relaxado só com flag explícita. */
export function allowVoiceWithoutResolvedUser(): boolean {
  return isUsageLimitRelaxedMode();
}

/** Erro técnico ao consultar Supabase para cotas comerciais. */
export function allowVoiceOnTechnicalVerificationFailure(): boolean {
  return isUsageLimitRelaxedMode();
}