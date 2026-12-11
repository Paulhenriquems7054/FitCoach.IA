/**
 * FASE 049-B — Parsers isolados por contrato RPC (DEC-049-09).
 * Não funde 017 e 025+ em um único modelo presumido.
 */

import {
  EMPTY_PLATFORM_AUTH,
  type PlatformAuthorizationContext,
  type PlatformRole,
} from '../services/types/platformAuthorization';
import type { PlatformRpcContract } from './authorizationTypes';

export interface ContractParseResult {
  contract: PlatformRpcContract;
  context: PlatformAuthorizationContext;
  requiresMultiTenantUnavailable: boolean;
}

function baseParseRoles(row: Record<string, unknown>): PlatformRole[] {
  const rolesRaw = row.platform_roles;
  if (!Array.isArray(rolesRaw)) return [];
  return rolesRaw.filter(
    (r): r is PlatformRole => r === 'platform_super_admin' || r === 'platform_developer',
  );
}

export function classifyPlatformRpcShape(data: unknown): PlatformRpcContract {
  if (!data || typeof data !== 'object') return 'unknown';
  const row = data as Record<string, unknown>;
  if (row.ok !== true) return 'unknown';
  if ('company_licenses' in row || 'company_memberships' in row) {
    return 'multi_tenant_025';
  }
  return 'foundation_017';
}

/** Parser estrito para shape 017 (sem arrays company_*). */
export function parseFoundation017Rpc(data: unknown): ContractParseResult {
  if (!data || typeof data !== 'object') {
    return {
      contract: 'unknown',
      context: { ...EMPTY_PLATFORM_AUTH, code: 'INVALID_RESPONSE' },
      requiresMultiTenantUnavailable: true,
    };
  }
  const row = data as Record<string, unknown>;
  if (row.ok !== true) {
    return {
      contract: 'unknown',
      context: { ...EMPTY_PLATFORM_AUTH, code: (row.code as string) || 'DENIED' },
      requiresMultiTenantUnavailable: true,
    };
  }

  const platformRoles = baseParseRoles(row);

  return {
    contract: 'foundation_017',
    context: {
      ok: true,
      userId: row.user_id as string,
      platformRoles,
      isPlatformSuperAdmin: Boolean(row.is_platform_super_admin),
      isPlatformDeveloper: Boolean(row.is_platform_developer),
      gymRole: row.gym_role as PlatformAuthorizationContext['gymRole'],
      tenantRole: row.tenant_role as PlatformAuthorizationContext['tenantRole'],
      gymId: (row.gym_id as string) ?? null,
      academyId: (row.academy_id as string) ?? null,
      companyLicenses: [],
      companyMemberships: [],
    },
    requiresMultiTenantUnavailable: true,
  };
}

function mapLicenses(raw: unknown): PlatformAuthorizationContext['companyLicenses'] {
  if (!Array.isArray(raw)) return [];
  return raw.map((item) => {
    const r = item as Record<string, unknown>;
    return {
      companyId: String(r.company_id),
      kind: 'student_license' as const,
      seatRole: r.seat_role ? String(r.seat_role) : undefined,
      status: String(r.status ?? 'active'),
    };
  });
}

function mapMemberships(raw: unknown): PlatformAuthorizationContext['companyMemberships'] {
  if (!Array.isArray(raw)) return [];
  return raw.map((item) => {
    const r = item as Record<string, unknown>;
    return {
      companyId: String(r.company_id),
      kind: 'membership' as const,
      role: r.role ? String(r.role) : undefined,
      status: String(r.status ?? 'active'),
    };
  });
}

/** Parser estrito para shape 025+ (com company_licenses / company_memberships). */
export function parseMultiTenant025Rpc(data: unknown): ContractParseResult {
  if (!data || typeof data !== 'object') {
    return {
      contract: 'unknown',
      context: { ...EMPTY_PLATFORM_AUTH, code: 'INVALID_RESPONSE' },
      requiresMultiTenantUnavailable: true,
    };
  }
  const row = data as Record<string, unknown>;
  if (row.ok !== true) {
    return {
      contract: 'unknown',
      context: { ...EMPTY_PLATFORM_AUTH, code: (row.code as string) || 'DENIED' },
      requiresMultiTenantUnavailable: true,
    };
  }

  const platformRoles = baseParseRoles(row);

  return {
    contract: 'multi_tenant_025',
    context: {
      ok: true,
      userId: row.user_id as string,
      platformRoles,
      isPlatformSuperAdmin: Boolean(row.is_platform_super_admin),
      isPlatformDeveloper: Boolean(row.is_platform_developer),
      gymRole: row.gym_role as PlatformAuthorizationContext['gymRole'],
      tenantRole: row.tenant_role as PlatformAuthorizationContext['tenantRole'],
      gymId: (row.gym_id as string) ?? null,
      academyId: (row.academy_id as string) ?? null,
      companyLicenses: mapLicenses(row.company_licenses),
      companyMemberships: mapMemberships(row.company_memberships),
    },
    requiresMultiTenantUnavailable: false,
  };
}

export function parsePlatformRpcByContract(data: unknown): ContractParseResult {
  const shape = classifyPlatformRpcShape(data);
  if (shape === 'multi_tenant_025') {
    return parseMultiTenant025Rpc(data);
  }
  if (shape === 'foundation_017') {
    return parseFoundation017Rpc(data);
  }
  if (data && typeof data === 'object' && (data as Record<string, unknown>).ok !== true) {
    const row = data as Record<string, unknown>;
    return {
      contract: 'unknown',
      context: { ...EMPTY_PLATFORM_AUTH, code: (row.code as string) || 'DENIED' },
      requiresMultiTenantUnavailable: true,
    };
  }
  return {
    contract: 'unknown',
    context: { ...EMPTY_PLATFORM_AUTH, code: 'UNKNOWN_CONTRACT' },
    requiresMultiTenantUnavailable: true,
  };
}