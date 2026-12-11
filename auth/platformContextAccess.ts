/**
 * FASE 051-B.2 — Leitura do contexto de plataforma a partir do snapshot central (sem RPC paralela).
 */

import {
  getCachedAuthorizationSnapshot,
  refreshAuthorizationSnapshot,
} from './authorizationService';
import { arePlatformPrivilegeReadsBlocked } from './authorizationClientCaches';
import { getSupabaseClient } from '../services/supabaseService';
import {
  EMPTY_PLATFORM_AUTH,
  type PlatformAuthorizationContext,
} from '../services/types/platformAuthorization';

/**
 * Lê o contexto RPC já resolvido no snapshot para o userId informado.
 * Fail-closed durante reload ou quando snapshot ausente / divergente.
 */
export function readPlatformContextForUser(
  userId: string | null | undefined,
): PlatformAuthorizationContext {
  if (!userId) {
    return { ...EMPTY_PLATFORM_AUTH, code: 'NOT_AUTHENTICATED' };
  }
  if (arePlatformPrivilegeReadsBlocked()) {
    return { ...EMPTY_PLATFORM_AUTH, code: 'RELOADING' };
  }
  const snap = getCachedAuthorizationSnapshot(userId);
  if (!snap || snap.sessionUserId !== userId || !snap.platform.loaded) {
    return { ...EMPTY_PLATFORM_AUTH, code: 'NOT_LOADED' };
  }
  return snap.platform.context;
}

/** Contexto da sessão Supabase atual — usa snapshot ou refresh central (única RPC). */
export async function getPlatformAuthorizationContext(): Promise<PlatformAuthorizationContext> {
  const supabase = getSupabaseClient();
  const { data: authData } = await supabase.auth.getUser();
  const uid = authData?.user?.id;
  if (!uid) {
    return { ...EMPTY_PLATFORM_AUTH, code: 'NOT_AUTHENTICATED' };
  }

  const cached = readPlatformContextForUser(uid);
  if (cached.ok) {
    return cached;
  }
  if (cached.code === 'RELOADING') {
    return cached;
  }

  const snap = await refreshAuthorizationSnapshot();
  if (snap.sessionUserId !== uid) {
    return { ...EMPTY_PLATFORM_AUTH, code: 'STALE_USER' };
  }
  return snap.platform.context;
}

export function isPlatformDeveloperAuthorizedFromSnapshot(
  userId: string | undefined | null,
): boolean {
  if (!userId) return false;
  const ctx = readPlatformContextForUser(userId);
  return ctx.ok === true && ctx.isPlatformDeveloper === true;
}

export function isPlatformSuperAdminAuthorizedFromSnapshot(
  userId: string | undefined | null,
): boolean {
  if (!userId) return false;
  const ctx = readPlatformContextForUser(userId);
  return ctx.ok === true && ctx.isPlatformSuperAdmin === true;
}