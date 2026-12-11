/**
 * FASE 051-B.1 — adaptadores legados sobre snapshot central (unitário).
 */

import { createEmptySnapshot } from '../../auth/authorizationTypes';
import type { PlatformAuthorizationContext } from '../types/platformAuthorization';
import {
  deriveLegacyAuthorizationFlags,
  deriveLegacyPlatformAuthorizationView,
  deriveIsGymAdminFromServerContext,
  failClosedLegacyPlatformView,
} from '../../hooks/authorizationLegacyAdapter';

function platformCtx(partial: Partial<PlatformAuthorizationContext>): PlatformAuthorizationContext {
  return {
    ok: true,
    userId: 'u1',
    platformRoles: [],
    isPlatformSuperAdmin: false,
    isPlatformDeveloper: false,
    gymRole: 'student',
    ...partial,
  };
}

describe('authorizationLegacyAdapter (051-B.1)', () => {
  it('fail-closed: snapshot carregando', () => {
    const snap = createEmptySnapshot('resolving');
    const view = deriveLegacyPlatformAuthorizationView(snap, true, false, 'u1');
    expect(view.platformKnown).toBe(false);
    expect(view.isPlatformSuperAdmin).toBe(false);
    expect(view.isPlatformDeveloper).toBe(false);
    expect(view.isGymAdmin).toBe(false);
  });

  it('fail-closed: RPC indisponível', () => {
    const snap = createEmptySnapshot('authorization_failed');
    snap.platform.loaded = true;
    snap.platform.rpcOk = false;
    snap.platform.context = { ok: false, platformRoles: [], isPlatformSuperAdmin: false, isPlatformDeveloper: false };
    const view = deriveLegacyPlatformAuthorizationView(snap, false, true, 'u1');
    expect(view.platformKnown).toBe(false);
    const flags = deriveLegacyAuthorizationFlags(view);
    expect(flags.canPlatformOperations).toBe(false);
    expect(flags.canManageGym).toBe(false);
  });

  it('Super Admin somente com confirmação RPC', () => {
    const snap = createEmptySnapshot('resolved');
    snap.platform.loaded = true;
    snap.platform.rpcOk = true;
    snap.platform.context = platformCtx({
      isPlatformSuperAdmin: true,
      platformRoles: ['platform_super_admin'],
    });
    snap.activeHat = 'platform_master';
    snap.normalized.canAccessPlatformMaster = true;
    snap.normalized.canManageGym = true;

    const view = deriveLegacyPlatformAuthorizationView(snap, false, true, 'u1');
    expect(view.isPlatformSuperAdmin).toBe(true);
    expect(view.canAccessPlatformMaster).toBe(true);
    const flags = deriveLegacyAuthorizationFlags(view);
    expect(flags.canManageGym).toBe(true);
  });

  it('Developer sem elevação para Master', () => {
    const snap = createEmptySnapshot('resolved');
    snap.platform.loaded = true;
    snap.platform.rpcOk = true;
    snap.platform.context = platformCtx({
      isPlatformDeveloper: true,
      platformRoles: ['platform_developer'],
    });
    snap.activeHat = 'platform_technical';
    snap.normalized.canAccessPlatformTechnical = true;
    snap.normalized.canAccessPlatformMaster = false;

    const view = deriveLegacyPlatformAuthorizationView(snap, false, true, 'u1');
    expect(view.isPlatformDeveloper).toBe(true);
    expect(view.isPlatformSuperAdmin).toBe(false);
    expect(view.canAccessPlatformMaster).toBe(false);
    expect(view.canAccessPlatformTechnical).toBe(true);
    const flags = deriveLegacyAuthorizationFlags(view);
    expect(flags.canPlatformOperations).toBe(true);
    expect(flags.isPlatformSuperAdmin).toBe(false);
  });

  it('gym admin via RPC gym_role não implica super admin', () => {
    const ctx = platformCtx({ gymRole: 'admin' });
    const snap = createEmptySnapshot('resolved');
    snap.platform.context = ctx;
    expect(deriveIsGymAdminFromServerContext(ctx, snap)).toBe(true);
    expect(ctx.isPlatformSuperAdmin).toBe(false);
  });

  it('sincronização flags: mesma view para platform e authorization flags', () => {
    const snap = createEmptySnapshot('resolved');
    snap.platform.loaded = true;
    snap.platform.rpcOk = true;
    snap.platform.context = platformCtx({
      isPlatformDeveloper: true,
      platformRoles: ['platform_developer'],
    });
    snap.activeHat = 'platform_technical';
    snap.normalized.canAccessPlatformTechnical = true;

    const view = deriveLegacyPlatformAuthorizationView(snap, false, true, 'u1');
    const flags = deriveLegacyAuthorizationFlags(view);
    expect(flags.isPlatformDeveloper).toBe(view.isPlatformDeveloper);
    expect(flags.platformKnown).toBe(view.platformKnown);
  });

  it('fora do provider: fail-closed', () => {
    const view = failClosedLegacyPlatformView(false, 'u1');
    expect(view.platformKnown).toBe(false);
    expect(deriveLegacyAuthorizationFlags(view).canManageGym).toBe(false);
  });

  it('timeout / lifecycle failed sem privilégio', () => {
    const snap = createEmptySnapshot('authorization_failed');
    snap.platform.loaded = true;
    snap.platform.rpcOk = false;
    snap.platform.context = {
      ok: false,
      platformRoles: ['platform_super_admin'],
      isPlatformSuperAdmin: true,
      isPlatformDeveloper: true,
      code: 'RPC_ERROR',
    };
    const view = deriveLegacyPlatformAuthorizationView(snap, false, true, 'u1');
    expect(view.platformKnown).toBe(false);
    expect(view.isPlatformSuperAdmin).toBe(false);
  });
});