/**
 * FASE 051-B.2 — RPC central única e leitura via snapshot.
 */

const mockPlatformRpc = jest.fn();
const mockGetUser = jest.fn();
let rpcCallCount = 0;

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: (name: string) => {
      if (name === 'get_platform_authorization_context') {
        rpcCallCount += 1;
        return mockPlatformRpc();
      }
      return Promise.resolve({ data: null, error: null });
    },
    auth: { getUser: mockGetUser },
  }),
}));

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

describe('051-B.2 RPC central', () => {
  const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';

  beforeEach(() => {
    rpcCallCount = 0;
    mockPlatformRpc.mockReset();
    mockGetUser.mockReset();
    jest.resetModules();
  });

  it('refreshPlatformAuthorization delega ao snapshot (uma RPC por chamada)', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: ['platform_developer'],
        is_platform_developer: true,
        is_platform_super_admin: false,
        gym_role: 'student',
      },
      error: null,
    });

    const { refreshPlatformAuthorization } = await import('../platformAuthorizationService');
    const { endAuthorizationReload } = await import('../../auth/authorizationClientCaches');
    await refreshPlatformAuthorization();
    endAuthorizationReload();
    expect(rpcCallCount).toBe(1);
  });

  it('getPlatformAuthorizationContext não duplica RPC se snapshot já resolvido', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: [],
        is_platform_developer: false,
        is_platform_super_admin: false,
        gym_role: 'student',
      },
      error: null,
    });

    const { refreshAuthorizationSnapshot } = await import('../../auth/authorizationService');
    const { getPlatformAuthorizationContext } = await import('../platformAuthorizationService');
    const { endAuthorizationReload } = await import('../../auth/authorizationClientCaches');
    await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    const before = rpcCallCount;
    const ctx = await getPlatformAuthorizationContext();
    endAuthorizationReload();
    expect(ctx.ok).toBe(true);
    expect(rpcCallCount).toBe(before);
  });

  it('developerUtils fail-closed durante reload bloqueado', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: ['platform_developer'],
        is_platform_developer: true,
        is_platform_super_admin: false,
      },
      error: null,
    });

    const { refreshAuthorizationSnapshot } = await import('../../auth/authorizationService');
    const { beginAuthorizationReload } = await import('../../auth/authorizationClientCaches');
    const { isDeveloper } = await import('../../utils/developerUtils');

    await refreshAuthorizationSnapshot();
    const { endAuthorizationReload } = await import('../../auth/authorizationClientCaches');
    endAuthorizationReload();

    beginAuthorizationReload();
    expect(
      isDeveloper({
        id: uid,
        nome: 'Dev',
        role: 'user',
      } as import('../../types').User),
    ).toBe(false);
    endAuthorizationReload();
  });
});