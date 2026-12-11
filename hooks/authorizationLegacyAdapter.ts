/**
 * FASE 051-B.1 — Derivação fail-closed do snapshot central para contratos legados de hooks.
 */

import type { AuthorizationSnapshot } from '../auth/authorizationTypes';
import {
  EMPTY_PLATFORM_AUTH,
  type PlatformAuthorizationContext,
} from '../services/types/platformAuthorization';

const STAFF_ADMIN_ROLES = new Set(['owner', 'admin']);

function isCompanyAdminAt(
  ctx: PlatformAuthorizationContext,
  companyId: string,
): boolean {
  if (!ctx.ok || ctx.isPlatformSuperAdmin) {
    return false;
  }
  return (ctx.companyMemberships ?? []).some(
    (m) =>
      m.companyId === companyId &&
      m.status === 'active' &&
      m.role &&
      STAFF_ADMIN_ROLES.has(m.role),
  );
}

export interface LegacyPlatformAuthorizationView {
  loading: boolean;
  ready: boolean;
  platformKnown: boolean;
  context: PlatformAuthorizationContext;
  isPlatformSuperAdmin: boolean;
  isPlatformDeveloper: boolean;
  isGymAdmin: boolean;
  canAccessPlatformMaster: boolean;
  canAccessPlatformTechnical: boolean;
}

export function deriveIsGymAdminFromServerContext(
  ctx: PlatformAuthorizationContext,
  snapshot: AuthorizationSnapshot,
): boolean {
  if (!ctx.ok) {
    return false;
  }
  if (ctx.isPlatformSuperAdmin) {
    return ctx.gymRole === 'admin';
  }
  if (snapshot.activeCompanyId && isCompanyAdminAt(ctx, snapshot.activeCompanyId)) {
    return true;
  }
  if (ctx.gymRole === 'admin') {
    return true;
  }
  const anyMembershipAdmin = (ctx.companyMemberships ?? []).some(
    (m) => m.status === 'active' && m.role && STAFF_ADMIN_ROLES.has(m.role),
  );
  return anyMembershipAdmin;
}

export function deriveLegacyPlatformAuthorizationView(
  snapshot: AuthorizationSnapshot,
  loading: boolean,
  ready: boolean,
  userId: string | undefined,
): LegacyPlatformAuthorizationView {
  const ctx = snapshot.platform.context ?? { ...EMPTY_PLATFORM_AUTH };
  const resolvedReady = ready && Boolean(userId);
  const platformKnown =
    resolvedReady && snapshot.platform.rpcOk && snapshot.platform.context.ok === true;

  const isPlatformSuperAdmin = platformKnown && ctx.isPlatformSuperAdmin;
  const isPlatformDeveloper = platformKnown && ctx.isPlatformDeveloper;
  const isGymAdmin = platformKnown && deriveIsGymAdminFromServerContext(ctx, snapshot);

  const canAccessPlatformMaster =
    platformKnown &&
    snapshot.normalized.canAccessPlatformMaster &&
    ctx.isPlatformSuperAdmin;
  const canAccessPlatformTechnical =
    platformKnown &&
    snapshot.normalized.canAccessPlatformTechnical &&
    ctx.isPlatformDeveloper;

  return {
    loading,
    ready: resolvedReady,
    platformKnown,
    context: ctx,
    isPlatformSuperAdmin,
    isPlatformDeveloper,
    isGymAdmin,
    canAccessPlatformMaster,
    canAccessPlatformTechnical,
  };
}

export function deriveLegacyAuthorizationFlags(
  view: LegacyPlatformAuthorizationView,
): {
  loading: boolean;
  ready: boolean;
  platformKnown: boolean;
  context: PlatformAuthorizationContext;
  isPlatformDeveloper: boolean;
  isPlatformSuperAdmin: boolean;
  isGymAdmin: boolean;
  canPlatformOperations: boolean;
  canManageGym: boolean;
} {
  const { platformKnown } = view;
  const isPlatformDeveloper = platformKnown && view.isPlatformDeveloper;
  const isPlatformSuperAdmin = platformKnown && view.isPlatformSuperAdmin;
  const isGymAdmin = platformKnown && view.isGymAdmin;

  return {
    loading: view.loading,
    ready: view.ready,
    platformKnown,
    context: view.context,
    isPlatformDeveloper,
    isPlatformSuperAdmin,
    isGymAdmin,
    canPlatformOperations: platformKnown && (isPlatformDeveloper || isPlatformSuperAdmin),
    canManageGym: platformKnown && (isGymAdmin || isPlatformSuperAdmin),
  };
}

export function failClosedLegacyPlatformView(
  loading: boolean,
  userId: string | undefined,
): LegacyPlatformAuthorizationView {
  return {
    loading,
    ready: !loading && Boolean(userId),
    platformKnown: false,
    context: { ...EMPTY_PLATFORM_AUTH, code: 'NOT_LOADED' },
    isPlatformSuperAdmin: false,
    isPlatformDeveloper: false,
    isGymAdmin: false,
    canAccessPlatformMaster: false,
    canAccessPlatformTechnical: false,
  };
}