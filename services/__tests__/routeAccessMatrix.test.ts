/**
 * FASE 049-C — matriz de rotas e evaluateRouteAccess (mocks de snapshot).
 */

import { createEmptySnapshot } from '../../auth/authorizationTypes';
import type { AuthorizationSnapshot, ActiveHat } from '../../auth/authorizationTypes';
import { evaluateRouteAccess } from '../../routes/evaluateRouteAccess';
import { findRouteDefinition } from '../../routes/routeConfig';
import { normalizeRoutePath } from '../../routes/normalizeRoutePath';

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

describe('normalizeRoutePath', () => {
  it('normaliza hash e query', () => {
    expect(normalizeRoutePath('#/admin-dashboard?x=1')).toBe('/admin-dashboard');
    expect(normalizeRoutePath('/painel-master')).toBe('/painel-master');
  });
});

describe('routeConfig', () => {
  it('alias painel-master registrado', () => {
    expect(findRouteDefinition('/painel-master')?.policy).toBe('platform_master');
    expect(findRouteDefinition('/platform-provision-company')?.policy).toBe('platform_master');
  });
});

describe('evaluateRouteAccess — cenários obrigatórios 049-C', () => {
  it('Super Admin autorizado no painel master', () => {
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
        contract: 'multi_tenant_025',
        context: {
          ok: true,
          isPlatformSuperAdmin: true,
          isPlatformDeveloper: false,
          platformRoles: ['platform_super_admin'],
        },
      } as AuthorizationSnapshot['platform'],
    });
    const r = evaluateRouteAccess({ path: '/platform-provision-company', snapshot, loading: false });
    expect(r.status).toBe('allowed');
    expect(evaluateRouteAccess({ path: '/admin-dashboard', snapshot, loading: false }).status).toBe(
      'allowed',
    );
  });

  it('técnico sem acesso master', () => {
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
      } as AuthorizationSnapshot['platform'],
    });
    const master = evaluateRouteAccess({ path: '/painel-master', snapshot, loading: false });
    expect(master.status).toBe('denied');
    const dash = evaluateRouteAccess({ path: '/admin-dashboard', snapshot, loading: false });
    expect(dash.status).toBe('allowed');
  });

  it('admin academia com canManageGym', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      flags: {
        canManageGym: true,
        canAccessSensitiveRoutes: true,
        canAccessGymStaff: true,
      },
    });
    const r = evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false });
    expect(r.status).toBe('allowed');
    expect(evaluateRouteAccess({ path: '/admin-dashboard', snapshot, loading: false }).status).toBe(
      'denied',
    );
  });

  it('aluno negado em rota administrativa', () => {
    const snapshot = snap({
      activeHat: 'student_academy',
      flags: { canAccessStudentArea: true, canManageGym: false, canAccessSensitiveRoutes: false },
    });
    expect(evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false }).status).toBe('denied');
    expect(evaluateRouteAccess({ path: '/admin-dashboard', snapshot, loading: false }).status).toBe('denied');
  });

  it('não autenticado', () => {
    const snapshot = createEmptySnapshot('unauthenticated');
    const r = evaluateRouteAccess({ path: '/wellness', snapshot, loading: false });
    expect(r.status).toBe('unauthenticated');
  });

  it('sessão local dev123 — área básica permitida, admin negado', () => {
    const snapshot = createEmptySnapshot('authenticated_local_only');
    snapshot.sessionTrust = 'local_demo';
    snapshot.lifecycle = 'resolved';
    expect(evaluateRouteAccess({ path: '/perfil', snapshot, loading: false }).status).toBe('allowed');
    expect(evaluateRouteAccess({ path: '/home', snapshot, loading: false }).status).toBe('allowed');
    expect(evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false }).status).toBe(
      'session_local_demo',
    );
    expect(evaluateRouteAccess({ path: '/admin-dashboard', snapshot, loading: false }).status).toBe(
      'session_local_demo',
    );
  });

  it('RPC indisponível fail-closed', () => {
    const snapshot = snap({
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: false,
        code: 'RPC_ERROR',
        context: { ok: false, platformRoles: [], isPlatformSuperAdmin: false, isPlatformDeveloper: false },
      } as AuthorizationSnapshot['platform'],
    });
    const r = evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false });
    expect(r.status).toBe('authorization_unavailable');
  });

  it('timeout da autorização', () => {
    const snapshot = snap({
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: false,
        code: 'AUTHORIZATION_TIMEOUT',
        context: { ok: false, platformRoles: [], isPlatformSuperAdmin: false, isPlatformDeveloper: false },
      } as AuthorizationSnapshot['platform'],
    });
    const r = evaluateRouteAccess({
      path: '/admin-dashboard',
      snapshot,
      loading: false,
      authorizationTimedOut: true,
    });
    expect(r.status).toBe('authorization_unavailable');
  });

  it('snapshot incompleto (ok false) em rota sensível', () => {
    const snapshot = snap({
      flags: { canManageGym: true },
      platform: {
        ...createEmptySnapshot().platform,
        rpcOk: false,
        context: { ok: false, platformRoles: [], isPlatformSuperAdmin: false, isPlatformDeveloper: false },
      } as AuthorizationSnapshot['platform'],
    });
    expect(evaluateRouteAccess({ path: '/permissions', snapshot, loading: false }).status).toBe(
      'authorization_unavailable',
    );
  });

  it('hat master sem flag master (elevação bloqueada)', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      flags: {
        canAccessPlatformMaster: false,
        canAccessSensitiveRoutes: false,
      },
    });
    expect(evaluateRouteAccess({ path: '/platform-provision-company', snapshot, loading: false }).status).toBe(
      'denied',
    );
  });

  it('contrato 017 — membership não concede gym_admin só por links', () => {
    const snapshot = snap({
      activeHat: 'student_b2c',
      flags: { canManageGym: false },
      platform: {
        ...createEmptySnapshot().platform,
        contract: 'foundation_017',
        rpcOk: true,
        context: { ok: true, isPlatformSuperAdmin: false, isPlatformDeveloper: false, gymRole: 'student' },
      } as AuthorizationSnapshot['platform'],
      links: { loaded: true, ok: false, links: [], skippedReason: 'not_multi_tenant_contract' },
      confidence: 'rpc_platform_only',
    });
    expect(evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false }).status).toBe('denied');
  });

  it('025 com vínculos falhando — admin por membership indisponível', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      flags: { canManageGym: false, canAccessGymStaff: false },
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: true,
        contract: 'multi_tenant_025',
        context: { ok: true, gymRole: 'student', isPlatformSuperAdmin: false, isPlatformDeveloper: false },
      } as AuthorizationSnapshot['platform'],
      links: { loaded: true, ok: false, links: [], error: 'RPC_ERROR' },
      confidence: 'rpc_platform_only',
    });
    expect(evaluateRouteAccess({ path: '/gym-admin', snapshot, loading: false }).status).toBe('denied');
  });

  it('URL direta admin — aluno', () => {
    const snapshot = snap({
      activeHat: 'student_b2c',
      flags: { canAccessStudentArea: true },
    });
    expect(evaluateRouteAccess({ path: '/student-management', snapshot, loading: false }).status).toBe('denied');
  });

  it('rota pública premium', () => {
    const snapshot = createEmptySnapshot('unauthenticated');
    expect(evaluateRouteAccess({ path: '/premium', snapshot, loading: false }).status).toBe('allowed');
  });

  it('rota desconhecida', () => {
    const snapshot = snap({ flags: {} });
    expect(evaluateRouteAccess({ path: '/rota-inexistente-xyz', snapshot, loading: false }).status).toBe(
      'unknown_route',
    );
  });
});