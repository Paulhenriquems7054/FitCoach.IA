/**
 * Vínculos efetivos do usuário com academias (licenças + memberships).
 * Não usar users.academy_id como fonte única de autorização.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export interface UserCompanyLink {
  companyId: string;
  kind: 'student_license' | 'membership';
  role?: string;
  seatRole?: string;
  consumesSeat?: boolean;
  status: string;
}

export async function getUserCompanyLinks(): Promise<{
  ok: boolean;
  links: UserCompanyLink[];
  error?: string;
}> {
  try {
    const supabase = getSupabaseClient();
    const { data, error } = await supabase.rpc('get_user_company_links');

    if (error) {
      logger.error('get_user_company_links', 'userCompanyLinksService', error);
      return { ok: false, links: [], error: 'Erro ao carregar vínculos' };
    }

    if (!data?.ok) {
      return { ok: false, links: [], error: 'Não autorizado' };
    }

    const links: UserCompanyLink[] = [];

    const licenses = (data.licenses as Array<Record<string, unknown>>) || [];
    for (const row of licenses) {
      links.push({
        companyId: String(row.company_id),
        kind: 'student_license',
        seatRole: String(row.seat_role || 'student'),
        status: String(row.status),
      });
    }

    const memberships = (data.memberships as Array<Record<string, unknown>>) || [];
    for (const row of memberships) {
      links.push({
        companyId: String(row.company_id),
        kind: 'membership',
        role: String(row.role),
        consumesSeat: !!row.consumes_seat,
        status: String(row.status),
      });
    }

    return { ok: true, links };
  } catch (e) {
    logger.error('getUserCompanyLinks', 'userCompanyLinksService', e);
    return { ok: false, links: [], error: 'Erro inesperado' };
  }
}

const STAFF_ROLES = new Set([
  'owner',
  'admin',
  'instructor',
  'personal_trainer',
  'trainer',
  'receptionist',
  'personal',
]);

export function userHasCompanyAccess(
  links: UserCompanyLink[],
  companyId: string,
): boolean {
  return links.some(
    (l) =>
      l.companyId === companyId &&
      l.status === 'active' &&
      l.kind === 'student_license' &&
      (l.seatRole === 'student' || !l.seatRole),
  );
}

export function canAccessCompanyAsStaff(
  links: UserCompanyLink[],
  companyId: string,
): boolean {
  return links.some(
    (l) =>
      l.companyId === companyId &&
      l.status === 'active' &&
      l.kind === 'membership' &&
      l.role &&
      STAFF_ROLES.has(l.role),
  );
}

export function listActiveStudentCompanies(links: UserCompanyLink[]): string[] {
  const ids = links
    .filter(
      (l) =>
        l.kind === 'student_license' &&
        l.status === 'active' &&
        (l.seatRole === 'student' || !l.seatRole),
    )
    .map((l) => l.companyId);
  return [...new Set(ids)];
}

export function listStaffCompanies(links: UserCompanyLink[]): string[] {
  const ids = links
    .filter(
      (l) =>
        l.kind === 'membership' &&
        l.status === 'active' &&
        l.role &&
        STAFF_ROLES.has(l.role),
    )
    .map((l) => l.companyId);
  return [...new Set(ids)];
}

export function isCompanySelectable(
  links: UserCompanyLink[],
  companyId: string,
): boolean {
  return userHasCompanyAccess(links, companyId) || canAccessCompanyAsStaff(links, companyId);
}