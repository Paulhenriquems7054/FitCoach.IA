/**
 * FASE 046.4 — espelha `v_preserve_legacy` em `_redeem_master_code_apply` (migration 029).
 * Autoridade permanece no Postgres.
 */

export type MembershipRole =
  | 'owner'
  | 'admin'
  | 'instructor'
  | 'personal_trainer'
  | 'student';

export function hasActiveStudentElsewhere(input: {
  memberships: { companyId: string; role: MembershipRole; status: string }[];
  licenses: { companyId: string; seatRole?: string; status: string }[];
  claimedCompanyId: string;
}): boolean {
  const studentMembership = input.memberships.some(
    (m) =>
      m.status === 'active' &&
      m.role === 'student' &&
      m.companyId !== input.claimedCompanyId,
  );
  const studentLicense = input.licenses.some(
    (l) =>
      l.status === 'active' &&
      (l.seatRole ?? 'student') === 'student' &&
      l.companyId !== input.claimedCompanyId,
  );
  return studentMembership || studentLicense;
}

export function hasActiveProfessionalElsewhere(input: {
  memberships: { companyId: string; role: MembershipRole; status: string }[];
  claimedCompanyId: string;
  tenantRole?: string | null;
}): boolean {
  const profMembership = input.memberships.some(
    (m) =>
      m.status === 'active' &&
      m.companyId !== input.claimedCompanyId &&
      (m.role === 'instructor' ||
        m.role === 'personal_trainer' ||
        m.role === 'admin'),
  );
  const independentPt =
    input.tenantRole === 'personal' || input.tenantRole === 'personal_trainer';
  return profMembership || independentPt;
}

export function shouldPreserveLegacyGymPointers(input: {
  hasActiveStudentElsewhere: boolean;
  hasActiveProfessionalElsewhere: boolean;
  currentGymId: string | null | undefined;
  claimedCompanyId: string;
}): boolean {
  const needsPreserve =
    input.hasActiveStudentElsewhere || input.hasActiveProfessionalElsewhere;
  return (
    needsPreserve &&
    !!input.currentGymId &&
    input.currentGymId !== input.claimedCompanyId
  );
}

export function resolveGymIdAfterClaim(input: {
  preserve: boolean;
  currentGymId: string | null | undefined;
  claimedCompanyId: string;
}): string {
  if (
    input.preserve &&
    input.currentGymId &&
    input.currentGymId !== input.claimedCompanyId
  ) {
    return input.currentGymId;
  }
  return input.claimedCompanyId;
}

/** Bloqueio de segundo claim: já é owner_id de outra empresa ativa. */
export function blocksSecondCompanyOwnership(input: {
  ownedCompanyIds: string[];
  claimedCompanyId: string;
}): boolean {
  return input.ownedCompanyIds.some((id) => id !== input.claimedCompanyId);
}