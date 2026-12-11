/**
 * FASE 051-B.3 — Gates administrativos derivados do snapshot (fail-closed).
 */

import type { AuthorizationSnapshot } from '../../auth/authorizationTypes';
import { createEmptySnapshot, EMPTY_NORMALIZED_FLAGS } from '../../auth/authorizationTypes';
import {
  canEnterAdminDashboard,
  canEnterGymAdminArea,
  canEnterGymStaffArea,
  canEnterPlatformMasterArea,
  canEnterTrainerToolsArea,
} from '../../auth/adminPageGates';

function resolvedSnapshot(
  normalized: Partial<typeof EMPTY_NORMALIZED_FLAGS>,
  platform: Partial<AuthorizationSnapshot['platform']> = {},
): AuthorizationSnapshot {
  const base = createEmptySnapshot('resolved');
  return {
    ...base,
    sessionTrust: 'supabase',
    platform: {
      ...base.platform,
      loaded: true,
      rpcOk: true,
      context: {
        ok: true,
        platformRoles: [],
        isPlatformSuperAdmin: false,
        isPlatformDeveloper: false,
      },
      ...platform,
    },
    normalized: { ...EMPTY_NORMALIZED_FLAGS, ...normalized },
  };
}

describe('051-B.3 adminPageGates', () => {
  it('fail-closed enquanto loading / não ready', () => {
    const snap = resolvedSnapshot({ canManageGym: true });
    expect(canEnterGymAdminArea(snap, true, true)).toBe('loading');
    expect(canEnterGymAdminArea(snap, false, false)).toBe('loading');
    expect(canEnterGymAdminArea(snap, false, true)).toBe('allowed');
  });

  it('fail-closed quando RPC ou contexto falham', () => {
    const snap = resolvedSnapshot({ canManageGym: true });
    snap.platform.rpcOk = false;
    expect(canEnterGymAdminArea(snap, false, true)).toBe('denied');
    snap.platform.rpcOk = true;
    snap.platform.context = { ...snap.platform.context, ok: false };
    expect(canEnterGymAdminArea(snap, false, true)).toBe('denied');
  });

  it('canEnterAdminDashboard — técnico ou master, não gym admin isolado', () => {
    expect(
      canEnterAdminDashboard(
        resolvedSnapshot({ canAccessPlatformTechnical: true }),
        false,
        true,
      ),
    ).toBe('allowed');
    expect(
      canEnterAdminDashboard(
        resolvedSnapshot({ canAccessPlatformMaster: true }),
        false,
        true,
      ),
    ).toBe('allowed');
    expect(
      canEnterAdminDashboard(resolvedSnapshot({ canManageGym: true }), false, true),
    ).toBe('denied');
  });

  it('canEnterGymAdminArea — canManageGym', () => {
    expect(canEnterGymAdminArea(resolvedSnapshot({}), false, true)).toBe('denied');
    expect(
      canEnterGymAdminArea(resolvedSnapshot({ canManageGym: true }), false, true),
    ).toBe('allowed');
  });

  it('canEnterGymStaffArea — staff snapshot', () => {
    expect(
      canEnterGymStaffArea(resolvedSnapshot({ canAccessGymStaff: true }), false, true),
    ).toBe('allowed');
    expect(canEnterGymStaffArea(resolvedSnapshot({}), false, true)).toBe('denied');
  });

  it('canEnterTrainerToolsArea', () => {
    expect(
      canEnterTrainerToolsArea(
        resolvedSnapshot({ canAccessTrainerTools: true }),
        false,
        true,
      ),
    ).toBe('allowed');
  });

  it('canEnterPlatformMasterArea exige flag e isPlatformSuperAdmin', () => {
    const withoutRole = resolvedSnapshot(
      { canAccessPlatformMaster: true },
      {
        context: {
          ok: true,
          platformRoles: [],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: false,
        },
      },
    );
    expect(canEnterPlatformMasterArea(withoutRole, false, true)).toBe('denied');

    const withRole = resolvedSnapshot(
      { canAccessPlatformMaster: true },
      {
        context: {
          ok: true,
          platformRoles: ['platform_super_admin'],
          isPlatformSuperAdmin: true,
          isPlatformDeveloper: false,
        },
      },
    );
    expect(canEnterPlatformMasterArea(withRole, false, true)).toBe('allowed');
  });

  it('developer com flag técnica não entra no painel master', () => {
    const devOnly = resolvedSnapshot(
      { canAccessPlatformTechnical: true, canAccessPlatformMaster: false },
      {
        context: {
          ok: true,
          platformRoles: ['platform_developer'],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: true,
        },
      },
    );
    expect(canEnterPlatformMasterArea(devOnly, false, true)).toBe('denied');
    expect(canEnterAdminDashboard(devOnly, false, true)).toBe('allowed');
  });

  it('lifecycle resolving bloqueia gates', () => {
    const snap = resolvedSnapshot({ canManageGym: true });
    snap.lifecycle = 'resolving';
    expect(canEnterGymAdminArea(snap, false, true)).toBe('loading');
  });
});