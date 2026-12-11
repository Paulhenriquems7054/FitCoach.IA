/**
 * Papéis globais da plataforma (tabela platform_admin_roles).
 * Distintos de gym_role, tenant_role e role em public.users.
 */
export type PlatformRole = 'platform_super_admin' | 'platform_developer';

export type GymRole = 'admin' | 'trainer' | 'receptionist' | 'student' | string | null | undefined;
export type TenantRole = 'admin_academy' | 'personal' | 'student' | string | null | undefined;

export interface CompanyLinkSummary {
  companyId: string;
  kind: 'student_license' | 'membership';
  role?: string;
  seatRole?: string;
  status: string;
}

export interface PlatformAuthorizationContext {
  ok: boolean;
  userId?: string;
  platformRoles: PlatformRole[];
  isPlatformSuperAdmin: boolean;
  isPlatformDeveloper: boolean;
  gymRole?: GymRole;
  tenantRole?: TenantRole;
  gymId?: string | null;
  academyId?: string | null;
  companyLicenses?: CompanyLinkSummary[];
  companyMemberships?: CompanyLinkSummary[];
  code?: string;
}

export const EMPTY_PLATFORM_AUTH: PlatformAuthorizationContext = {
  ok: false,
  platformRoles: [],
  isPlatformSuperAdmin: false,
  isPlatformDeveloper: false,
  code: 'NOT_LOADED',
};