/**
 * FASE 049-B — Definição de hats e precedência (DEC-049-01, DEC-049-10).
 */

import type { ActiveHat } from './authorizationTypes';
import type { PlatformAuthorizationContext } from '../services/types/platformAuthorization';
import type { UserCompanyLink } from '../services/userCompanyLinksService';
import {
  canAccessCompanyAsStaff,
  listActiveStudentCompanies,
  listStaffCompanies,
} from '../services/userCompanyLinksService';
import { isCompanyAdminFromContext, staffRoleAtCompany } from '../services/platformAuthorizationService';
import type { User } from '../types';

const STAFF_ADMIN_ROLES = new Set(['owner', 'admin']);

export const PLATFORM_HATS: ActiveHat[] = ['platform_master', 'platform_technical'];

export const HAT_LABELS: Record<ActiveHat, string> = {
  platform_master: 'Plataforma — Master',
  platform_technical: 'Plataforma — Técnico',
  gym_admin: 'Academia — Administração',
  gym_trainer: 'Academia — Professor',
  gym_receptionist: 'Academia — Recepção',
  personal: 'Personal Trainer',
  student_academy: 'Aluno (academia)',
  student_b2c: 'Aluno (B2C)',
};

export { DEFAULT_HAT_PRECEDENCE, pickDefaultHat } from './hatPrecedence';

export interface DeriveHatsInput {
  platformCtx: PlatformAuthorizationContext;
  links: UserCompanyLink[];
  linksAuthoritative: boolean;
  profile: User | null;
}

function profileSuggestsPersonal(profile: User | null): boolean {
  if (!profile) return false;
  return profile.role === 'professional';
}

function profileSuggestsB2cStudent(profile: User | null): boolean {
  if (!profile) return false;
  const isGymStudent = profile.gymRole === 'student';
  const isTenantStudent = profile.tenantRole === 'student' && !!profile.academyId;
  return !isGymStudent && !isTenantStudent && profile.role !== 'professional';
}

export function deriveAvailableHats(input: DeriveHatsInput): ActiveHat[] {
  const hats = new Set<ActiveHat>();
  const { platformCtx: ctx, links, linksAuthoritative, profile } = input;

  const hasPlatformStaff =
    ctx.ok && (ctx.isPlatformSuperAdmin || ctx.isPlatformDeveloper);

  if (ctx.ok && ctx.isPlatformSuperAdmin) {
    hats.add('platform_master');
  }
  if (ctx.ok && ctx.isPlatformDeveloper) {
    hats.add('platform_technical');
  }

  if (ctx.ok && ctx.gymRole === 'admin') {
    hats.add('gym_admin');
  }
  if (ctx.ok && ctx.gymRole === 'trainer') {
    hats.add('gym_trainer');
  }
  if (ctx.ok && ctx.gymRole === 'receptionist') {
    hats.add('gym_receptionist');
  }

  if (linksAuthoritative && links.length > 0) {
    const staffCompanies = listStaffCompanies(links);
    for (const companyId of staffCompanies) {
      if (isCompanyAdminFromContext(ctx, companyId)) {
        hats.add('gym_admin');
      }
      const role = staffRoleAtCompany(ctx, companyId);
      if (role === 'trainer' || role === 'instructor') {
        hats.add('gym_trainer');
      }
      if (role === 'receptionist') {
        hats.add('gym_receptionist');
      }
      if (role === 'personal' || role === 'personal_trainer') {
        hats.add('personal');
      }
    }

    if (listActiveStudentCompanies(links).length > 0) {
      hats.add('student_academy');
    }
  }

  if (profileSuggestsPersonal(profile) && !hasPlatformStaff) {
    hats.add('personal');
  }

  if (
    !hasPlatformStaff &&
    (profileSuggestsB2cStudent(profile) || (profile && profile.role === 'user'))
  ) {
    hats.add('student_b2c');
  }

  if (
    !hasPlatformStaff &&
    profile &&
    (profile.gymRole === 'student' ||
      (profile.tenantRole === 'student' && profile.academyId)) &&
    !hats.has('student_academy')
  ) {
    hats.add('student_academy');
  }

  return [...hats];
}

export function resolveActiveCompanyForHat(
  hat: ActiveHat,
  links: UserCompanyLink[],
  storedCompanyId: string | null,
  platformGymId: string | null | undefined,
): string | null {
  if (PLATFORM_HATS.includes(hat)) {
    return null;
  }
  if (hat === 'student_b2c' || hat === 'personal') {
    return storedCompanyId && canAccessCompanyAsStaff(links, storedCompanyId)
      ? storedCompanyId
      : storedCompanyId && listActiveStudentCompanies(links).includes(storedCompanyId)
        ? storedCompanyId
        : null;
  }

  const staffIds = listStaffCompanies(links) ?? [];
  const studentIds = listActiveStudentCompanies(links) ?? [];
  const candidates = hat === 'student_academy' ? studentIds : [...new Set([...staffIds, ...studentIds])];

  if (storedCompanyId && candidates.includes(storedCompanyId)) {
    return storedCompanyId;
  }
  if (platformGymId && candidates.includes(platformGymId)) {
    return platformGymId;
  }
  return candidates[0] ?? platformGymId ?? null;
}

export function isHatValid(hat: ActiveHat | null, available: ActiveHat[]): boolean {
  if (!hat) return false;
  return available.includes(hat);
}

export function membershipImpliesSensitiveStaff(
  links: UserCompanyLink[],
  companyId: string | null,
): boolean {
  if (!companyId) return false;
  return links.some(
    (l) =>
      l.companyId === companyId &&
      l.kind === 'membership' &&
      l.status === 'active' &&
      l.role &&
      STAFF_ADMIN_ROLES.has(l.role),
  );
}