/**
 * Autorização de plataforma — FASE 051-B.2: leitura via snapshot central; helpers de membership.
 * RPC `get_platform_authorization_context` somente em `auth/authorizationService`.
 */

import { getSupabaseClient } from './supabaseService';
import { refreshAuthorizationSnapshot } from '../auth/authorizationService';
import {
  getPlatformAuthorizationContext,
  readPlatformContextForUser,
  isPlatformDeveloperAuthorizedFromSnapshot,
  isPlatformSuperAdminAuthorizedFromSnapshot,
} from '../auth/platformContextAccess';
import {
  EMPTY_PLATFORM_AUTH,
  type PlatformAuthorizationContext,
} from './types/platformAuthorization';

const STAFF_ADMIN_ROLES = new Set(['owner', 'admin']);

export function isCompanyAdminFromContext(
  ctx: PlatformAuthorizationContext,
  companyId: string,
): boolean {
  if (!ctx.ok) return false;
  if (ctx.isPlatformSuperAdmin) return true;
  return (ctx.companyMemberships ?? []).some(
    (m) =>
      m.companyId === companyId &&
      m.status === 'active' &&
      m.role &&
      STAFF_ADMIN_ROLES.has(m.role),
  );
}

export function staffRoleAtCompany(
  ctx: PlatformAuthorizationContext,
  companyId: string,
): string | null {
  const row = (ctx.companyMemberships ?? []).find(
    (m) => m.companyId === companyId && m.status === 'active',
  );
  return row?.role ?? null;
}

/**
 * @deprecated Preferir `refreshAuthorizationSnapshot`. Mantido para testes e compatibilidade.
 */
export async function refreshPlatformAuthorization(): Promise<PlatformAuthorizationContext> {
  const snap = await refreshAuthorizationSnapshot();
  return snap.platform.context;
}

export { getPlatformAuthorizationContext };

export function getCachedPlatformAuthorization(
  userId?: string | null,
): PlatformAuthorizationContext {
  return readPlatformContextForUser(userId ?? null);
}

/** @deprecated Cache legado removido; no-op. */
export function clearPlatformAuthorizationCache(): void {
  /* snapshot + clientCaches são a fonte; mantido para callers existentes */
}

/** @deprecated Use snapshot central. Mantido para testes legados que ainda chamam seed. */
export function seedPlatformAuthorizationCache(
  _userId: string,
  _ctx: PlatformAuthorizationContext,
): void {
  /* B.2: não escreve cache paralelo; testes devem usar refreshAuthorizationSnapshot */
}

export function isPlatformDeveloperAuthorized(userId: string | undefined | null): boolean {
  return isPlatformDeveloperAuthorizedFromSnapshot(userId);
}

export function isPlatformSuperAdminAuthorized(userId: string | undefined | null): boolean {
  return isPlatformSuperAdminAuthorizedFromSnapshot(userId);
}

export function isGymAdminFromContext(userId: string | undefined | null): boolean {
  if (!userId) return false;
  const ctx = readPlatformContextForUser(userId);
  if (!ctx.ok) return false;
  return ctx.gymRole === 'admin';
}

export async function updateOwnProfileAllowlisted(
  fields: Record<string, unknown>,
): Promise<{ ok: boolean; error?: string }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('update_own_profile', { p_fields: fields });
  if (error) {
    return { ok: false, error: error.message };
  }
  const result = data as { ok?: boolean } | null;
  if (!result?.ok) {
    return { ok: false, error: 'update_failed' };
  }
  return { ok: true };
}