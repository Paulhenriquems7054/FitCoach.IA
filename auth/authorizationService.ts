/**
 * FASE 049-B — Orquestração central de autorização (frontend).
 * Fail-closed para rotas sensíveis; não usa IndexedDB como prova de papel.
 */

import { getSupabaseClient } from '../services/supabaseService';
import { getUserCompanyLinks } from '../services/userCompanyLinksService';
import { logger } from '../utils/logger';
import type { User } from '../types';
import type {
  AuthorizationConfidence,
  AuthorizationSnapshot,
  SessionTrust,
} from './authorizationTypes';
import { createEmptySnapshot } from './authorizationTypes';
import { parsePlatformRpcByContract } from './platformRpcContracts';
import {
  computeNormalizedFlags,
  computeSensitiveAccessAllowed,
  computeStudentAreaPolicy,
} from './permissionDefinitions';
import {
  deriveAvailableHats,
  isHatValid,
  pickDefaultHat,
  resolveActiveCompanyForHat,
} from './roleDefinitions';
import {
  classifySessionTrust,
  getStoredActiveCompanyId,
  resolveActiveHatFromPreference,
  setStoredActiveHat,
} from './userContextService';
import { AUTHORIZATION_RPC_TIMEOUT_MS } from './authorizationConstants';
import { isHatContextSwitcherEnabled } from './hatSwitcherConfig';

function isTimeoutError(e: unknown): boolean {
  return e instanceof Error && e.message === 'AUTHORIZATION_TIMEOUT';
}

async function withTimeout<T>(promise: Promise<T>, ms: number): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([
      promise,
      new Promise<never>((_, reject) => {
        timer = setTimeout(() => reject(new Error('AUTHORIZATION_TIMEOUT')), ms);
      }),
    ]);
  } finally {
    if (timer) clearTimeout(timer);
  }
}

let cachedSnapshot: AuthorizationSnapshot | null = null;
let cachedForUserId: string | null = null;

export function getCachedAuthorizationSnapshot(
  userId?: string | null,
): AuthorizationSnapshot | null {
  if (!userId || cachedForUserId !== userId || !cachedSnapshot) {
    return null;
  }
  return cachedSnapshot;
}

export function clearAuthorizationSnapshotCache(): void {
  cachedSnapshot = null;
  cachedForUserId = null;
}

function profileComplete(profile: User | null): boolean {
  if (!profile) return false;
  return Boolean(profile.nome && profile.objetivo !== undefined);
}

async function fetchPlatformRpcRaw(): Promise<{ data: unknown; error: Error | null }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('get_platform_authorization_context');
  return { data, error: error ?? null };
}

export interface RefreshAuthorizationOptions {
  /** Perfil do UserContext — enriquecimento; não substitui RPC. */
  profile?: User | null;
  localProfileId?: string | null;
}

/**
 * Resolve snapshot completo para a sessão Supabase atual.
 */
export async function refreshAuthorizationSnapshot(
  options: RefreshAuthorizationOptions = {},
): Promise<AuthorizationSnapshot> {
  try {
    const supabase = getSupabaseClient();
    const { data: authData } = await supabase.auth.getUser();
    const supabaseUserId = authData?.user?.id ?? null;
    const sessionTrust: SessionTrust = classifySessionTrust(
      supabaseUserId,
      options.localProfileId ?? (options.profile as User & { id?: string })?.id,
    );

    if (sessionTrust === 'none') {
      const snap = createEmptySnapshot('unauthenticated');
      cachedSnapshot = snap;
      cachedForUserId = null;
      return snap;
    }

    if (sessionTrust === 'local_demo') {
      const snap = createEmptySnapshot('authenticated_local_only');
      snap.sessionTrust = 'local_demo';
      snap.sessionUserId = options.localProfileId ?? null;
      snap.profileComplete = profileComplete(options.profile ?? null);
      snap.studentArea = {
        limitedMode: true,
        limitedReason: 'Conta local/demo sem validação no servidor.',
        aiBlocked: true,
      };
      snap.lifecycle = 'resolved';
      snap.updatedAt = new Date().toISOString();
      cachedSnapshot = snap;
      cachedForUserId = snap.sessionUserId;
      return snap;
    }

    if (!supabaseUserId) {
      const snap = createEmptySnapshot('authenticated_incomplete');
      snap.sessionTrust = 'supabase';
      snap.lifecycle = 'authorization_failed';
      cachedSnapshot = snap;
      cachedForUserId = null;
      return snap;
    }

    let rpcRaw: unknown;
    let rpcError: Error | null = null;
    let rpcTimedOut = false;
    try {
      const fetched = await withTimeout(
        fetchPlatformRpcRaw(),
        AUTHORIZATION_RPC_TIMEOUT_MS,
      );
      rpcRaw = fetched.data;
      rpcError = fetched.error;
    } catch (e) {
      if (isTimeoutError(e)) {
        rpcTimedOut = true;
        rpcError = e as Error;
      } else {
        throw e;
      }
    }

    if (rpcError) {
      const code = rpcTimedOut ? 'AUTHORIZATION_TIMEOUT' : 'RPC_ERROR';
      logger.error('authorizationService platform RPC', 'auth/authorizationService', rpcError);
      const snap = createEmptySnapshot('authorization_failed');
      snap.sessionTrust = 'supabase';
      snap.sessionUserId = supabaseUserId;
      snap.profileComplete = profileComplete(options.profile ?? null);
      snap.platform = {
        loaded: true,
        rpcOk: false,
        code,
        contract: 'unknown',
        requiresMultiTenantUnavailable: true,
        context: {
          ok: false,
          platformRoles: [],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: false,
          code: 'RPC_ERROR',
        },
      };
      snap.links = {
        loaded: true,
        ok: false,
        links: [],
        error: code,
        skippedReason: 'rpc_error',
      };
      snap.studentArea = computeStudentAreaPolicy({
        sessionTrust: 'supabase',
        platformRpcOk: false,
        activeHat: null,
        flags: snap.normalized,
      });
      snap.lifecycle = 'resolved';
      snap.updatedAt = new Date().toISOString();
      cachedSnapshot = snap;
      cachedForUserId = supabaseUserId;
      return snap;
    }

    const parsed = parsePlatformRpcByContract(rpcRaw);
    const platformCtx = parsed.context;
    const platformRpcOk = platformCtx.ok === true;

    let linksSlice: AuthorizationSnapshot['links'] = {
      loaded: false,
      ok: false,
      links: [],
    };
    let confidence: AuthorizationConfidence = platformRpcOk ? 'rpc_platform_only' : 'none';

    if (parsed.contract === 'multi_tenant_025' && platformRpcOk) {
      const linkResult = await getUserCompanyLinks();
      linksSlice = {
        loaded: true,
        ok: linkResult.ok,
        links: linkResult.links,
        error: linkResult.error,
        skippedReason: linkResult.ok ? undefined : 'rpc_error',
      };
      if (linkResult.ok) {
        confidence = 'rpc_platform_and_links';
      }
    } else if (parsed.contract === 'foundation_017') {
      linksSlice = {
        loaded: true,
        ok: false,
        links: [],
        skippedReason: 'not_multi_tenant_contract',
        error: 'CONTRACT_FOUNDATION_017',
      };
    } else {
      linksSlice = {
        loaded: true,
        ok: false,
        links: [],
        skippedReason: 'rpc_error',
        error: 'UNKNOWN_CONTRACT',
      };
    }

    const linksAuthoritative = linksSlice.ok && parsed.contract === 'multi_tenant_025';
    const availableHats = deriveAvailableHats({
      platformCtx,
      links: linksSlice.links,
      linksAuthoritative,
      profile: options.profile ?? null,
    });

    const defaultHat = pickDefaultHat(availableHats);
    let { activeHat, hatInvalid } = isHatContextSwitcherEnabled()
      ? resolveActiveHatFromPreference(
          supabaseUserId,
          availableHats,
          defaultHat,
        )
      : { activeHat: defaultHat, hatInvalid: false };

    if (
      hatInvalid &&
      activeHat &&
      defaultHat &&
      activeHat === defaultHat &&
      isHatValid(activeHat, availableHats)
    ) {
      setStoredActiveHat(supabaseUserId, activeHat);
      hatInvalid = false;
    }

    const storedCompanyId = getStoredActiveCompanyId();
    const activeCompanyId = activeHat
      ? resolveActiveCompanyForHat(
          activeHat,
          linksSlice.links,
          storedCompanyId,
          platformCtx.gymId,
        )
      : null;

    const normalized = computeNormalizedFlags({
      activeHat,
      platformCtx,
      platformContract: parsed.contract,
      platformRpcOk,
      linksOk: linksSlice.ok,
      links: linksSlice.links,
      confidence,
      activeCompanyId,
      sessionTrust: 'supabase',
    });

    const studentArea = computeStudentAreaPolicy({
      sessionTrust: 'supabase',
      platformRpcOk,
      activeHat,
      flags: normalized,
    });

  if (studentArea.limitedMode && (activeHat === 'student_academy' || activeHat === 'student_b2c')) {
      normalized.canConsumeAi = false;
    }

    const sensitiveAccessAllowed = computeSensitiveAccessAllowed(
      normalized,
      platformRpcOk,
      'supabase',
    );

    const snap: AuthorizationSnapshot = {
      lifecycle: 'resolved',
      sessionTrust: 'supabase',
      sessionUserId: supabaseUserId,
      profileComplete: profileComplete(options.profile ?? null),
      confidence,
      platform: {
        loaded: true,
        rpcOk: platformRpcOk,
        code: platformCtx.code,
        contract: parsed.contract,
        requiresMultiTenantUnavailable: parsed.requiresMultiTenantUnavailable,
        context: platformCtx,
      },
      links: linksSlice,
      availableHats,
      activeHat,
      hatInvalid,
      activeCompanyId,
      normalized,
      studentArea,
      sensitiveAccessAllowed,
      updatedAt: new Date().toISOString(),
    };

    cachedSnapshot = snap;
    cachedForUserId = supabaseUserId;
    return snap;
  } catch (e) {
    logger.error('refreshAuthorizationSnapshot', 'auth/authorizationService', e);
    const failed = createEmptySnapshot('authorization_failed');
    failed.updatedAt = new Date().toISOString();
    cachedSnapshot = failed;
    cachedForUserId = null;
    return failed;
  }
}

export function canAccessSensitiveRoute(
  snapshot: AuthorizationSnapshot | null,
  path: string,
): boolean {
  if (!snapshot || !snapshot.sensitiveAccessAllowed) {
    return false;
  }
  return snapshot.normalized.canAccessSensitiveRoutes;
}