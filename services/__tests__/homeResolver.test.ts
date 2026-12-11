/**
 * FASE 049-D — resolveHomeDestination (cenários obrigatórios).
 */

import { createEmptySnapshot } from '../../auth/authorizationTypes';
import type { ActiveHat, AuthorizationSnapshot } from '../../auth/authorizationTypes';
import { resolveHomeDestination } from '../../auth/homeResolver';
import { HOME_RESOLVER_PATHS } from '../../auth/homeResolverTypes';

function snap(
  overrides: Partial<AuthorizationSnapshot> & {
    activeHat?: ActiveHat | null;
    flags?: Partial<AuthorizationSnapshot['normalized']>;
  },
): AuthorizationSnapshot {
  const base = createEmptySnapshot('resolved');
  base.sessionTrust = 'supabase';
  base.platform.rpcOk = true;
  base.platform.loaded = true;
  base.platform.context.ok = true;
  base.activeHat = overrides.activeHat ?? 'student_b2c';
  if (overrides.flags) {
    base.normalized = { ...base.normalized, ...overrides.flags };
  }
  return {
    ...base,
    ...overrides,
    normalized: { ...base.normalized, ...overrides.flags },
    platform: overrides.platform ?? base.platform,
    links: overrides.links ?? base.links,
  };
}

function platformCtx(
  partial: Partial<AuthorizationSnapshot['platform']['context']>,
): AuthorizationSnapshot['platform'] {
  const base = createEmptySnapshot().platform;
  return {
    ...base,
    loaded: true,
    rpcOk: true,
    context: {
      ...base.context,
      ok: true,
      ...partial,
    },
  };
}

describe('resolveHomeDestination — FASE 049-D', () => {
  it('Super Admin sem outro papel', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      flags: {
        canAccessPlatformMaster: true,
        canAccessSensitiveRoutes: true,
      },
      platform: platformCtx({
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: false,
        platformRoles: ['platform_super_admin'],
      }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('resolved');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.platformMaster);
  });

  it('Super Admin também desenvolvedor — hat master (DEC-049-01)', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      availableHats: ['platform_master', 'platform_technical'],
      flags: {
        canAccessPlatformMaster: true,
        canAccessSensitiveRoutes: true,
      },
      platform: platformCtx({
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: true,
      }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.platformMaster);
  });

  it('Super Admin + desenvolvedor — hat técnico respeita preferência', () => {
    const snapshot = snap({
      activeHat: 'platform_technical',
      availableHats: ['platform_master', 'platform_technical'],
      flags: {
        canAccessPlatformTechnical: true,
        canAccessSensitiveRoutes: true,
        canAccessPlatformMaster: false,
      },
      platform: platformCtx({
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: true,
      }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.path).toBe(HOME_RESOLVER_PATHS.platformTechnical);
    expect(r.path).not.toBe(HOME_RESOLVER_PATHS.platformMaster);
  });

  it('técnico sem Super Admin', () => {
    const snapshot = snap({
      activeHat: 'platform_technical',
      flags: {
        canAccessPlatformTechnical: true,
        canAccessSensitiveRoutes: true,
        canAccessPlatformMaster: false,
      },
      platform: platformCtx({
        isPlatformSuperAdmin: false,
        isPlatformDeveloper: true,
      }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('resolved');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.platformTechnical);
  });

  it('técnico com Super Admin no RPC mas hat técnico — não envia ao master', () => {
    const snapshot = snap({
      activeHat: 'platform_technical',
      flags: {
        canAccessPlatformTechnical: true,
        canAccessSensitiveRoutes: true,
        canAccessPlatformMaster: false,
      },
      platform: platformCtx({
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: true,
      }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.platformTechnical);
  });

  it('administrador de academia com canManageGym', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      activeCompanyId: 'company-1',
      flags: {
        canManageGym: true,
        canAccessSensitiveRoutes: true,
        canAccessGymStaff: true,
      },
      platform: platformCtx({ gymRole: 'admin' }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.path).toBe(HOME_RESOLVER_PATHS.gymAdmin);
  });

  it('personal trainer independente', () => {
    const snapshot = snap({
      activeHat: 'personal',
      flags: {
        canAccessPersonalArea: true,
        canAccessTrainerTools: true,
      },
      platform: platformCtx({ gymRole: null }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.personal);
  });

  it('personal vinculado a academia — hat personal', () => {
    const snapshot = snap({
      activeHat: 'personal',
      availableHats: ['personal', 'gym_trainer', 'student_academy'],
      activeCompanyId: 'company-gym',
      flags: {
        canAccessPersonalArea: true,
        canAccessTrainerTools: true,
      },
      platform: platformCtx({ gymRole: 'trainer' }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.personal);
  });

  it('professor (gym_trainer)', () => {
    const snapshot = snap({
      activeHat: 'gym_trainer',
      flags: { canAccessTrainerTools: true, canAccessGymStaff: true },
      platform: platformCtx({ gymRole: 'trainer' }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.trainer);
  });

  it('recepção (gym_receptionist)', () => {
    const snapshot = snap({
      activeHat: 'gym_receptionist',
      flags: { canAccessGymStaff: true },
      platform: platformCtx({ gymRole: 'receptionist' }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.reception);
  });

  it('aluno de academia', () => {
    const snapshot = snap({
      activeHat: 'student_academy',
      flags: { canAccessStudentArea: true, isStudentAcademy: true },
      platform: platformCtx({ gymRole: 'student' }),
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.studentHub);
  });

  it('aluno B2C pago — permanece na área do aluno (DEC-049-02)', () => {
    const snapshot = snap({
      activeHat: 'student_b2c',
      flags: { canAccessStudentArea: true, isStudentB2c: true },
      platform: platformCtx({ gymRole: null }),
    });
    const r = resolveHomeDestination({
      snapshot,
      commercial: {
        subscriptionStatus: 'active',
        planType: 'premium_monthly',
        legacyAccountType: 'USER_B2C',
      },
    });
    expect(r.path).toBe(HOME_RESOLVER_PATHS.studentHub);
    expect(r.path).not.toBe(HOME_RESOLVER_PATHS.platformTechnical);
  });

  it('aluno com múltiplos vínculos — hat aluno academia', () => {
    const snapshot = snap({
      activeHat: 'student_academy',
      availableHats: ['student_academy', 'personal', 'gym_trainer'],
      activeCompanyId: 'c-student',
      flags: { canAccessStudentArea: true, isStudentAcademy: true },
      platform: platformCtx({ gymRole: 'student' }),
      links: {
        loaded: true,
        ok: true,
        links: [
          {
            companyId: 'c-student',
            kind: 'membership',
            role: 'student',
            status: 'active',
          },
        ],
      },
    });
    expect(resolveHomeDestination({ snapshot }).path).toBe(HOME_RESOLVER_PATHS.studentHub);
  });

  it('usuário não autenticado → login', () => {
    const snapshot = createEmptySnapshot('unauthenticated');
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('redirect_login');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.login);
  });

  it('local_demo / dev123 isolado', () => {
    const snapshot = createEmptySnapshot('authenticated_local_only');
    snapshot.sessionTrust = 'local_demo';
    snapshot.lifecycle = 'resolved';
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('demo_isolated');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.demoHub);
    expect(r.limitedMode).toBe(true);
  });

  it('RPC indisponível — staff fail-closed', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      flags: { canManageGym: true },
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: false,
        code: 'RPC_ERROR',
        context: {
          ok: false,
          platformRoles: [],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: false,
        },
      },
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('authorization_unavailable');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.recoveryHub);
  });

  it('RPC indisponível — aluno em modo limitado na home', () => {
    const snapshot = snap({
      activeHat: 'student_b2c',
      flags: { canAccessStudentArea: true },
      studentArea: {
        limitedMode: true,
        limitedReason: 'Autorização temporariamente indisponível.',
        aiBlocked: true,
      },
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: false,
        code: 'RPC_ERROR',
        context: {
          ok: false,
          platformRoles: [],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: false,
        },
      },
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.path).toBe(HOME_RESOLVER_PATHS.studentHub);
    expect(r.limitedMode).toBe(true);
  });

  it('timeout da autorização', () => {
    const snapshot = snap({
      activeHat: 'platform_technical',
      platform: {
        ...createEmptySnapshot().platform,
        loaded: true,
        rpcOk: false,
        code: 'AUTHORIZATION_TIMEOUT',
        context: {
          ok: false,
          platformRoles: [],
          isPlatformSuperAdmin: false,
          isPlatformDeveloper: false,
        },
      },
    });
    const r = resolveHomeDestination({ snapshot, authorizationTimedOut: true });
    expect(r.status).toBe('authorization_unavailable');
    expect(r.reason).toMatch(/Tempo esgotado/i);
  });

  it('snapshot incompleto (contexto RPC ok false) — admin indisponível', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      flags: { canManageGym: true },
      platform: platformCtx({ ok: false, isPlatformSuperAdmin: false, isPlatformDeveloper: false }),
    });
    snapshot.platform.rpcOk = false;
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('authorization_unavailable');
  });

  it('hat memorizado inválido — redireciona ao contexto padrão autorizado', () => {
    const snapshot = snap({
      activeHat: 'gym_admin',
      availableHats: ['gym_admin'],
      hatInvalid: true,
      flags: { canManageGym: true },
      platform: platformCtx({ gymRole: 'admin' }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('resolved');
    expect(r.path).toBe(HOME_RESOLVER_PATHS.gymAdmin);
    expect(r.suggestHatSwitch).toBe(true);
  });

  it('usuário sem vínculo ativo autorizado', () => {
    const snapshot = snap({
      activeHat: null,
      availableHats: [],
      platform: platformCtx({ gymRole: null }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('no_authorized_context');
  });

  it('preferência de contexto que deixou de ser autorizada', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      hatInvalid: true,
      availableHats: ['student_b2c'],
      flags: { canAccessStudentArea: true },
      platform: platformCtx({
        isPlatformSuperAdmin: false,
        isPlatformDeveloper: false,
      }),
    });
    snapshot.normalized.canAccessPlatformMaster = false;
    const r = resolveHomeDestination({ snapshot });
    expect(r.status).toBe('hat_selection_required');
    expect(r.suggestHatSwitch).toBe(true);
  });

  it('hat master sem confirmação RPC — não envia ao painel master', () => {
    const snapshot = snap({
      activeHat: 'platform_master',
      flags: { canAccessPlatformMaster: false },
      platform: platformCtx({ isPlatformSuperAdmin: false, isPlatformDeveloper: false }),
    });
    const r = resolveHomeDestination({ snapshot });
    expect(r.path).not.toBe(HOME_RESOLVER_PATHS.platformMaster);
  });
});