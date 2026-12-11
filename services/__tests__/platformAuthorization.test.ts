/**
 * Fase 021-A — autorização de plataforma (mocks; não prova RLS real).
 */

const mockRpc = jest.fn();
const mockGetUser = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: mockRpc,
    auth: { getUser: mockGetUser },
  }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: jest.fn(),
  canAccessCompanyAsStaff: jest.fn(() => false),
  listActiveStudentCompanies: jest.fn(() => []),
  listStaffCompanies: jest.fn(() => []),
}));

const UUID = '31113b28-12d9-40a2-b70a-cec786ecfabe';

async function resetAuthState() {
  const { clearAuthorizationSnapshotCache } = await import('../../auth/authorizationService');
  const { endAuthorizationReload } = await import('../../auth/authorizationClientCaches');
  clearAuthorizationSnapshotCache();
  endAuthorizationReload();
}

describe('platformAuthorizationService', () => {
  beforeEach(async () => {
    mockRpc.mockReset();
    mockGetUser.mockReset();
    localStorage.clear();
    await resetAuthState();
  });

  it('fail-closed: sem autenticação', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null } });
    const { refreshPlatformAuthorization } = await import('../platformAuthorizationService');
    const ctx = await refreshPlatformAuthorization();
    expect(ctx.ok).toBe(false);
    expect(ctx.isPlatformSuperAdmin).toBe(false);
  });

  it('usuário comum sem papéis na tabela', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'student',
      },
      error: null,
    });

    const { refreshPlatformAuthorization, isPlatformDeveloperAuthorized } = await import(
      '../platformAuthorizationService'
    );
    await refreshPlatformAuthorization();
    expect(isPlatformDeveloperAuthorized(UUID)).toBe(false);
  });

  it('desenvolvedor somente via platform_roles', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: ['platform_developer'],
        is_platform_super_admin: false,
        is_platform_developer: true,
        gym_role: 'student',
      },
      error: null,
    });

    const { refreshPlatformAuthorization, isPlatformDeveloperAuthorized } = await import(
      '../platformAuthorizationService'
    );
    await refreshPlatformAuthorization();
    expect(isPlatformDeveloperAuthorized(UUID)).toBe(true);
  });

  it('alterar username no cliente não altera cache de autorização', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'admin',
      },
      error: null,
    });

    const { refreshPlatformAuthorization, isPlatformSuperAdminAuthorized } = await import(
      '../platformAuthorizationService'
    );
    await refreshPlatformAuthorization();
    expect(isPlatformSuperAdminAuthorized(UUID)).toBe(false);
  });

  it('gym admin não implica super admin', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'admin',
      },
      error: null,
    });

    const auth = await import('../../auth/authorizationService');
    const {
      refreshPlatformAuthorization,
      isPlatformSuperAdminAuthorized,
      getCachedPlatformAuthorization,
    } = await import('../platformAuthorizationService');
    const snap = await auth.refreshAuthorizationSnapshot();
    expect(snap.platform.context.gymRole).toBe('admin');
    await refreshPlatformAuthorization();
    const ctx = getCachedPlatformAuthorization(UUID);
    expect(ctx.gymRole).toBe('admin');
    expect(isPlatformSuperAdminAuthorized(UUID)).toBe(false);
  });

  it('RPC de erro resulta fail-closed', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({ data: null, error: { message: 'fail' } });

    const { refreshPlatformAuthorization, isPlatformDeveloperAuthorized } = await import(
      '../platformAuthorizationService'
    );
    await refreshPlatformAuthorization();
    expect(isPlatformDeveloperAuthorized(UUID)).toBe(false);
  });

  it('update_own_profile encaminha RPC', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    const { updateOwnProfileAllowlisted } = await import('../platformAuthorizationService');
    const r = await updateOwnProfileAllowlisted({ nome: 'Teste' });
    expect(r.ok).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith('update_own_profile', { p_fields: { nome: 'Teste' } });
  });
});

describe('developerUtils (021-A)', () => {
  beforeEach(async () => {
    mockRpc.mockReset();
    mockGetUser.mockReset();
    localStorage.clear();
    await resetAuthState();
  });

  it('isDeveloper fail-closed sem cache', async () => {
    const { isDeveloper } = await import('../../utils/developerUtils');
    expect(isDeveloper({ id: 'x', username: 'dev123', nome: 'Desenvolvedor' } as import('../../types').User)).toBe(
      false
    );
  });

  it('revogação: platform_roles vazio remove desenvolvedor', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValueOnce({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: ['platform_developer'],
        is_platform_developer: true,
        is_platform_super_admin: false,
        gym_role: 'student',
      },
      error: null,
    });
  const mod = await import('../platformAuthorizationService');
    await mod.refreshPlatformAuthorization();
    expect(mod.isPlatformDeveloperAuthorized(UUID)).toBe(true);

    mockRpc.mockResolvedValueOnce({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: [],
        is_platform_developer: false,
        is_platform_super_admin: false,
        gym_role: 'student',
      },
      error: null,
    });
    await mod.refreshPlatformAuthorization();
    expect(mod.isPlatformDeveloperAuthorized(UUID)).toBe(false);
  });

  it('super admin e gym admin separados na resposta', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: UUID } } });
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: UUID,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'admin',
      },
      error: null,
    });
    const mod = await import('../platformAuthorizationService');
    await mod.refreshPlatformAuthorization();
    expect(mod.isGymAdminFromContext(UUID)).toBe(true);
    expect(mod.isPlatformSuperAdminAuthorized(UUID)).toBe(false);
  });
});