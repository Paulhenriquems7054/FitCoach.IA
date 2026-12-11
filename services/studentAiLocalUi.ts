/**
 * Estado visual local — não é autoridade de segurança (consentimento fica no Postgres).
 */

const KEY_PREFIX = 'fitcoach.student_ai_opt_in.session.v1:';

/** Remove chaves legadas de opt-in de sessão (IA-A.1). */
export function clearStudentAiLocalUiState(userId?: string): void {
  if (typeof sessionStorage === 'undefined') return;
  if (userId) {
    sessionStorage.removeItem(`${KEY_PREFIX}${userId}`);
    return;
  }
  const keys: string[] = [];
  for (let i = 0; i < sessionStorage.length; i++) {
    const k = sessionStorage.key(i);
    if (k?.startsWith(KEY_PREFIX)) keys.push(k);
  }
  keys.forEach((k) => sessionStorage.removeItem(k));
}