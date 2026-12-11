/**
 * Enquete de boas-vindas — somente aluno B2C ou aluno vinculado à academia.
 * Não exibir para Super Admin, developer, staff de academia nem gym_role técnico no seed.
 */

import type { User } from '../types';
import { getAccountType } from './accountType';

export type WelcomeSurveyPlatformHint = {
  isPlatformSuperAdmin?: boolean;
  isPlatformDeveloper?: boolean;
  /** E-mail de login = companies.email sem owner — fluxo claim, não enquete de aluno */
  pendingCompanyAdminClaim?: boolean;
};

function isStaffOrPlatformProfile(
  user: User,
  platform?: WelcomeSurveyPlatformHint,
): boolean {
  if (platform?.isPlatformSuperAdmin || platform?.isPlatformDeveloper) {
    return true;
  }
  if (platform?.pendingCompanyAdminClaim) {
    return true;
  }
  if (user.gymRole === 'admin' || user.gymRole === 'trainer' || user.gymRole === 'receptionist') {
    return true;
  }
  if (user.tenantRole === 'admin_academy' || user.tenantRole === 'personal') {
    return true;
  }
  if (user.role === 'developer') {
    return true;
  }
  return false;
}

/** Aluno com vínculo real à academia (não basta gym_role student no perfil). */
function isLinkedAcademyStudent(user: User): boolean {
  const linked = Boolean(user.academyId || user.gymId);
  if (!linked) {
    return false;
  }
  return user.tenantRole === 'student' || user.gymRole === 'student';
}

function isB2cFirstAccessCandidate(user: User): boolean {
  return (
    getAccountType(user) === 'USER_B2C' &&
    !user.gymRole &&
    !user.tenantRole &&
    !user.academyId &&
    !user.gymId
  );
}

/**
 * Define se o usuário deve ser enviado à rota /welcome-survey após login.
 */
export function shouldPromptWelcomeSurvey(
  user: User | null | undefined,
  platform?: WelcomeSurveyPlatformHint,
): boolean {
  if (!user) {
    return false;
  }
  if (isStaffOrPlatformProfile(user, platform)) {
    return false;
  }
  return isLinkedAcademyStudent(user) || isB2cFirstAccessCandidate(user);
}