/**
 * Verificação: menu lateral alinhado ao snapshot por perfil.
 */

import { createEmptySnapshot } from '../../auth/authorizationTypes';
import type { ActiveHat, AuthorizationSnapshot } from '../../auth/authorizationTypes';
import { deriveSidebarNav } from '../../routes/deriveSidebarNav';

function snap(
  hat: ActiveHat,
  flags: Partial<AuthorizationSnapshot['normalized']>,
  ctx?: Partial<{
    isPlatformDeveloper: boolean;
    isPlatformSuperAdmin: boolean;
    gymRole: string;
  }>,
): AuthorizationSnapshot {
  const base = createEmptySnapshot('resolved');
  base.sessionTrust = 'supabase';
  base.activeHat = hat;
  base.platform = {
    ...base.platform,
    loaded: true,
    rpcOk: true,
    context: {
      ok: true,
      platformRoles: [],
      isPlatformDeveloper: ctx?.isPlatformDeveloper ?? false,
      isPlatformSuperAdmin: ctx?.isPlatformSuperAdmin ?? false,
      gymRole: ctx?.gymRole as 'admin' | undefined,
    },
  };
  base.normalized = { ...base.normalized, ...flags };
  return base;
}

function ids(snapshot: AuthorizationSnapshot): string[] {
  return deriveSidebarNav(snapshot, false).map((i) => i.id);
}

describe('deriveSidebarNav — matriz por perfil', () => {
  it('aluno B2C: área aluno, sem admin academia/plataforma', () => {
    const menu = ids(
      snap('student_b2c', { canAccessStudentArea: true, isStudentB2c: true }),
    );
    expect(menu).not.toContain('student-ai');
    expect(menu).toContain('wellness');
    expect(menu).not.toContain('billing');
    expect(menu).not.toContain('gym-admin');
    expect(menu).not.toContain('admin-dashboard');
    expect(menu).not.toContain('platform-master');
    expect(menu).not.toContain('students');
    expect(menu).not.toContain('settings');
  });

  it('aluno academia: sem billing B2C nem painéis staff/plataforma', () => {
    const menu = ids(
      snap('student_academy', {
        canAccessStudentArea: true,
        isStudentAcademy: true,
      }),
    );
    expect(menu).not.toContain('student-ai');
    expect(menu).toContain('wellness');
    expect(menu).toContain('perfil');
    expect(menu).not.toContain('billing');
    expect(menu).not.toContain('privacy');
    expect(menu).not.toContain('gym-admin');
    expect(menu).not.toContain('students');
    expect(menu).not.toContain('settings');
  });

  it('admin academia: gestão academia, sem menu aluno B2C nem plataforma', () => {
    const menu = ids(
      snap(
        'gym_admin',
        {
          canManageGym: true,
          canAccessGymStaff: true,
          canAccessTrainerTools: true,
          canAccessSensitiveRoutes: true,
        },
        { gymRole: 'admin' },
      ),
    );
    expect(menu).toContain('home');
    expect(menu).toContain('gym-admin');
    expect(menu).toContain('students');
    expect(menu).toContain('permissions');
    expect(menu).toContain('trainer');
    expect(menu).toContain('settings');
    expect(menu).not.toContain('platform-master');
    expect(menu).not.toContain('admin-dashboard');
    expect(menu).not.toContain('wellness');
    expect(menu).not.toContain('library');
    expect(menu).not.toContain('challenges');
    expect(menu).not.toContain('billing');
    expect(menu).not.toContain('student-ai');
    expect(menu).not.toContain('treinos');
    expect(menu).not.toContain('analysis');
  });

  it('professor: treino e alunos, sem gym-admin', () => {
    const menu = ids(
      snap('gym_trainer', {
        canAccessTrainerTools: true,
        canAccessGymStaff: true,
      }),
    );
    expect(menu).toContain('trainer');
    expect(menu).toContain('students');
    expect(menu).not.toContain('gym-admin');
    expect(menu).not.toContain('permissions');
  });

  it('recepção: alunos, sem treino nem gym-admin', () => {
    const menu = ids(snap('gym_receptionist', { canAccessGymStaff: true }));
    expect(menu).toContain('students');
    expect(menu).not.toContain('trainer');
    expect(menu).not.toContain('gym-admin');
  });

  it('developer: dashboard técnico, sem painel master nem B2C', () => {
    const menu = ids(
      snap(
        'platform_technical',
        {
          canAccessPlatformTechnical: true,
          canAccessSensitiveRoutes: true,
        },
        { isPlatformDeveloper: true },
      ),
    );
    expect(menu).toContain('admin-dashboard');
    expect(menu).not.toContain('platform-master');
    expect(menu).not.toContain('wellness');
    expect(menu).not.toContain('gym-admin');
  });

  it('super admin: painel master sem menu B2C nem academia', () => {
    const menu = ids(
      snap(
        'platform_master',
        {
          canAccessPlatformMaster: true,
          canAccessSensitiveRoutes: true,
          canManageGym: true,
          canAccessPlatformTechnical: true,
        },
        { isPlatformSuperAdmin: true },
      ),
    );
    expect(menu).toContain('platform-master');
    expect(menu).toContain('admin-dashboard');
    expect(menu).not.toContain('wellness');
    expect(menu).not.toContain('gym-admin');
    expect(menu).not.toContain('students');
  });

  it('demo local: só rotas authenticated_supabase do catálogo', () => {
    const s = createEmptySnapshot('resolved');
    s.sessionTrust = 'local_demo';
    const menu = ids(s);
    expect(menu).toContain('home');
    expect(menu).toContain('wellness');
    expect(menu).not.toContain('gym-admin');
    expect(menu).not.toContain('admin-dashboard');
  });

  it('loading resolving: menu vazio (fail-closed)', () => {
    const s = createEmptySnapshot('resolving');
    s.sessionTrust = 'supabase';
    const menu = deriveSidebarNav(s, true);
    expect(menu.length).toBe(0);
  });
});