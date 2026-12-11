/**
 * Legado IA-A.1 — opt-in em sessionStorage (NÃO é autoridade após IA-A.2.4).
 * Autoridade: RPC get/set_student_ai_individual_consent (migration 050).
 * Mantido para limpeza de UI e compatibilidade de testes; não usar em invokeAiWithPolicy.
 */

const KEY_PREFIX = 'fitcoach.student_ai_opt_in.session.v1:';

export function enableStudentAiOptInSession(userId: string): void {
  if (!userId || typeof sessionStorage === 'undefined') return;
  sessionStorage.setItem(`${KEY_PREFIX}${userId}`, '1');
}

export function disableStudentAiOptInSession(userId: string): void {
  if (!userId || typeof sessionStorage === 'undefined') return;
  sessionStorage.removeItem(`${KEY_PREFIX}${userId}`);
}

/** Indica opt-in explícito na sessão atual — exige combinação com perfil Supabase + BYOK no servidor. */
export function isStudentAiOptedInSession(userId: string): boolean {
  if (!userId || typeof sessionStorage === 'undefined') return false;
  return sessionStorage.getItem(`${KEY_PREFIX}${userId}`) === '1';
}