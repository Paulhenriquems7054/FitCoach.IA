/**
 * FASE 049-E — Integração matriz + home + menu (sem App mount).
 */

import { createEmptySnapshot } from '../../auth/authorizationTypes';
import type { ActiveHat, AuthorizationSnapshot } from '../../auth/authorizationTypes';
import { HOME_RESOLVER_PATHS } from '../../auth/homeResolverTypes';
import { findRouteDefinition } from '../../routes/routeConfig';
import { deriveSidebarNav } from '../../routes/deriveSidebarNav';
import { DEFAULT_HAT_PRECEDENCE, pickDefaultHat } from '../../auth/hatPrecedence';

function snap(
  overrides: Partial<AuthorizationSnapshot> & {
    activeHat?: ActiveHat | null;
    flags?: Partial<AuthorizationSnapshot['normalized']>;
  },
): AuthorizationSnapshot {
  const base = createEmptySnapshot('resolved');
  base.sessionTrust = 'supabase';
  base.platform.rpcOk = true;
  base.platform.context.ok = true;
  base.activeHat = overrides.activeHat ?? 'student_b2c';
  if (overrides.flags) {
    base.normalized = { ...base.normalized, ...overrides.flags };
  }
  return { ...base, ...overrides, normalized: { ...base.normalized, ...overrides.flags } };
}

describe('049-E integração — destinos e matriz', () => {
  const resolverPaths = Object.values(HOME_RESOLVER_PATHS);

  it.each(resolverPaths.map((p) => [p]))(
    'destino homeResolver %s registrado na matriz',
    (path) => {
      expect(findRouteDefinition(path)).toBeDefined();
    },
  );

  it('alias painel-master não duplica política divergente', () => {
    const master = findRouteDefinition('/platform-provision-company');
    const alias = findRouteDefinition('/painel-master');
    expect(master?.policy).toBe(alias?.policy);
    expect(master?.requireFlags).toEqual(alias?.requireFlags);
  });

  it('precedência de hats — fonte única', () => {
    expect(pickDefaultHat(['platform_technical', 'platform_master'])).toBe('platform_master');
    expect(DEFAULT_HAT_PRECEDENCE[0]).toBe('platform_master');
  });
});

describe('049-E integração — Sidebar derivada', () => {
  it('Super Admin vê painel master no menu', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      flags: {
        canAccessPlatformMaster: true,
        canAccessSensitiveRoutes: true,
      },
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: true,
        context: {
          ok: true,
          isPlatformSuperAdmin: true,
          isPlatformDeveloper: false,
          platformRoles: ['platform_super_admin'],
        },
      },
    });
    const items = deriveSidebarNav(snapshot, false);
    expect(items.some((i) => i.id === 'platform-master')).toBe(true);
  });

  it('técnico sem flag master não vê painel master', () => {
    const snapshot = snap({
      activeHat: 'platform_technical',
      flags: {
        canAccessPlatformTechnical: true,
        canAccessSensitiveRoutes: true,
        canAccessPlatformMaster: false,
      },
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: true,
        context: {
          ok: true,
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: true,
          platformRoles: ['platform_developer'],
        },
      },
    });
    const items = deriveSidebarNav(snapshot, false);
    expect(items.some((i) => i.id === 'platform-master')).toBe(false);
    expect(items.some((i) => i.id === 'admin-dashboard')).toBe(true);
  });

  it('B2C pago (aluno) não vê dashboard técnico', () => {
    const snapshot = snap({
      activeHat: 'student_b2c',
      flags: { canAccessStudentArea: true, isStudentB2c: true },
    });
    const items = deriveSidebarNav(snapshot, false);
    expect(items.some((i) => i.id === 'admin-dashboard')).toBe(false);
    expect(items.some((i) => i.id === 'gym-admin')).toBe(false);
  });
});