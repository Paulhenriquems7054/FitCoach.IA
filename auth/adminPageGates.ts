/**
 * FASE 051-B.3 — Gates de páginas admin derivados do snapshot central (fail-closed).
 */

import type { AuthorizationSnapshot } from './authorizationTypes';

export type AdminGateState = 'loading' | 'denied' | 'allowed';

export function adminGateState(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  if (authLoading || !ready || snapshot.lifecycle === 'resolving') {
    return 'loading';
  }
  if (snapshot.sessionTrust !== 'supabase' || !snapshot.platform.rpcOk || !snapshot.platform.context.ok) {
    return 'denied';
  }
  return 'allowed';
}

export function canEnterAdminDashboard(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  const base = adminGateState(snapshot, authLoading, ready);
  if (base !== 'allowed') return base;
  const n = snapshot.normalized;
  if (n.canAccessPlatformTechnical || n.canAccessPlatformMaster) {
    return 'allowed';
  }
  return 'denied';
}

export function canEnterGymAdminArea(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  const base = adminGateState(snapshot, authLoading, ready);
  if (base !== 'allowed') return base;
  return snapshot.normalized.canManageGym ? 'allowed' : 'denied';
}

export function canEnterGymStaffArea(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  const base = adminGateState(snapshot, authLoading, ready);
  if (base !== 'allowed') return base;
  return snapshot.normalized.canAccessGymStaff ? 'allowed' : 'denied';
}

export function canEnterTrainerToolsArea(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  const base = adminGateState(snapshot, authLoading, ready);
  if (base !== 'allowed') return base;
  return snapshot.normalized.canAccessTrainerTools ? 'allowed' : 'denied';
}

export function canEnterPlatformMasterArea(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): AdminGateState {
  const base = adminGateState(snapshot, authLoading, ready);
  if (base !== 'allowed') return base;
  if (!snapshot.normalized.canAccessPlatformMaster || !snapshot.platform.context.isPlatformSuperAdmin) {
    return 'denied';
  }
  return 'allowed';
}

/** Admin de academia com privilégios completos (não confundir com staff gym). */
export function isGymScopeAdminFromSnapshot(
  snapshot: AuthorizationSnapshot,
  authLoading: boolean,
  ready: boolean,
): boolean {
  return canEnterGymAdminArea(snapshot, authLoading, ready) === 'allowed';
}