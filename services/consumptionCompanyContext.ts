/**
 * Resolve company_id para consumo IA — valida contra vínculos reais (não só sessionStorage).
 */

import {
  getUserCompanyLinks,
  listActiveStudentCompanies,
  userHasCompanyAccess,
} from './userCompanyLinksService';

export const ACTIVE_COMPANY_STORAGE_KEY = 'fitcoach.active_company_id';

export async function resolveValidatedStudentCompanyId(
  preferredCompanyId?: string | null,
): Promise<string | null> {
  const { ok, links } = await getUserCompanyLinks();
  if (!ok || links.length === 0) {
    return null;
  }

  const studentIds = listActiveStudentCompanies(links);
  if (studentIds.length === 0) {
    return null;
  }

  const stored =
    typeof sessionStorage !== 'undefined'
      ? sessionStorage.getItem(ACTIVE_COMPANY_STORAGE_KEY)
      : null;

  const candidate = preferredCompanyId ?? stored;
  if (candidate && userHasCompanyAccess(links, candidate)) {
    return candidate;
  }

  return studentIds[0] ?? null;
}

export function clearActiveCompanySession(): void {
  if (typeof sessionStorage !== 'undefined') {
    sessionStorage.removeItem(ACTIVE_COMPANY_STORAGE_KEY);
  }
}