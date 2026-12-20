/**
 * Perfil elegível para IA individual BYOK (somente aluno) — espelho UX do gate SQL 050.
 * Autoridade definitiva: RPC assert_student_ai_individual_access.
 */
import type { User } from '../types';

const BLOCKED_GYM_ROLES = new Set(['admin', 'trainer', 'receptionist']);
const BLOCKED_TENANT_ROLES = new Set(['admin_academy', 'personal', 'personal_trainer']);

export type StudentAiProfileOptions = {
  platformDeveloper?: boolean;
  platformSuperAdmin?: boolean;
};

export function isEligibleStudentForIndividualAi(
  user: User | null | undefined,
  options?: StudentAiProfileOptions,
): boolean {
  if (!user?.id) return false;
  if (options?.platformDeveloper || options?.platformSuperAdmin) return false;
  if (user.role === 'developer') return false;
  if (user.accessBlocked) return false;
  if (user.gymRole && BLOCKED_GYM_ROLES.has(user.gymRole)) return false;
  if (user.tenantRole && BLOCKED_TENANT_ROLES.has(user.tenantRole)) return false;

  if (user.tenantRole === 'student' || user.gymRole === 'student') return true;
  const saasRole = user.role ?? 'user';
  if (saasRole === 'user' && !user.tenantRole && !user.gymRole) return true;
  if ((user.academyId || user.gymId) && user.tenantRole !== 'admin_academy') return true;
  return false;
}

/** Alias UX (FAB do coach no Layout). */
export function isCoachUiVisible(
  user: User | null | undefined,
  options?: StudentAiProfileOptions,
): boolean {
  return isEligibleStudentForIndividualAi(user, options);
}