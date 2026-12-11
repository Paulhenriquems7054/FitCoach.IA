/**
 * FASE 051-B.1.2 / B.2 — invalidação e leitura via snapshot central.
 */

import {
  beginAuthorizationReload,
  clearClientAuthorizationCaches,
  endAuthorizationReload,
  getAuthorizationReloadGeneration,
  isAuthorizationReloadCurrent,
  arePlatformPrivilegeReadsBlocked,
} from '../../auth/authorizationClientCaches';
import {
  clearAuthorizationSnapshotCache,
  getCachedAuthorizationSnapshot,
  refreshAuthorizationSnapshot,
} from '../../auth/authorizationService';
import {
  isPlatformDeveloperAuthorized,
  isPlatformSuperAdminAuthorized,
  getCachedPlatformAuthorization,
} from '../platformAuthorizationService';

const mockPlatformRpc = jest.fn();
const mockGetUser = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: (name: string) => {
      if (name === 'get_platform_authorization_context') {
        return mockPlatformRpc();
      }
      return Promise.resolve({ data: null, error: null });
    },
    auth: { getUser: mockGetUser },
  }),
}));

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
  canAccessCompanyAsStaff: jest.fn(() => false),
  listActiveStudentCompanies: jest.fn(() => []),
  listStaffCompanies: jest.fn(() => []),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

async function loadDeveloperSnapshot(uid: string) {
  mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
  mockPlatformRpc.mockResolvedValue({
    data: {
      ok: true,
      user_id: uid,
      platform_roles: ['platform_developer'],
      is_platform_super_admin: false,
      is_platform_developer: true,
      gym_role: 'student',
    },
    error: null,
  });
  await refreshAuthorizationSnapshot();
  endAuthorizationReload();
}

describe('authorizationClientCaches (051-B.1.2 / B.2)', () => {
  beforeEach(() => {
    clearClientAuthorizationCaches();
    clearAuthorizationSnapshotCache();
    mockPlatformRpc.mockReset();
    mockGetUser.mockReset();
    endAuthorizationReload();
  });

  it('Teste 4 — clearClientAuthorizationCaches limpa snapshot', async () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    await loadDeveloperSnapshot(uid);
    expect(isPlatformDeveloperAuthorized(uid)).toBe(true);
    clearClientAuthorizationCaches();
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);
    expect(getCachedAuthorizationSnapshot(uid)).toBeNull();
  });

  it('Teste 1 — beginAuthorizationReload bloqueia leitura antes do await', async () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    await loadDeveloperSnapshot(uid);
    beginAuthorizationReload();
    expect(arePlatformPrivilegeReadsBlocked()).toBe(true);
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);
    endAuthorizationReload();
    expect(isPlatformDeveloperAuthorized(uid)).toBe(true);
  });

  it('Teste 6 — resposta atrasada: nova geração descarta reload anterior', () => {
    const genA = beginAuthorizationReload();
    endAuthorizationReload();
    beginAuthorizationReload();
    expect(isAuthorizationReloadCurrent(genA)).toBe(false);
  });

  it('Teste 6 — usuário B não usa snapshot do usuário A', async () => {
    const uidA = '39999b28-12d9-40a2-b70a-cec786ecfabe';
    const uidB = '3aaaaa28-12d9-40a2-b70a-cec786ecfabe';
    await loadDeveloperSnapshot(uidA);
    expect(isPlatformSuperAdminAuthorized(uidB)).toBe(false);
    expect(getCachedPlatformAuthorization(uidB).code).toBe('NOT_LOADED');
  });
});

describe('RPC failure and snapshot reads (051-B.1.2 / B.2)', () => {
  const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';

  beforeEach(() => {
    clearClientAuthorizationCaches();
    clearAuthorizationSnapshotCache();
    mockPlatformRpc.mockReset();
    mockGetUser.mockReset();
    endAuthorizationReload();
    localStorage.clear();
  });

  it('Teste 2 — falha RPC após sucesso não mantém Developer', async () => {
    await loadDeveloperSnapshot(uid);
    beginAuthorizationReload();
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);

    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({ data: null, error: { message: 'fail' } });
    const snap = await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    expect(snap.platform.rpcOk).toBe(false);
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);
    expect(isPlatformSuperAdminAuthorized(uid)).toBe(false);
  });

  it('Teste 3 — recuperação após falha', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValueOnce({ data: null, error: { message: 'fail' } });
    await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);

    mockPlatformRpc.mockResolvedValueOnce({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: ['platform_developer'],
        is_platform_super_admin: false,
        is_platform_developer: true,
        gym_role: 'student',
      },
      error: null,
    });
    await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    expect(isPlatformDeveloperAuthorized(uid)).toBe(true);
    expect(isPlatformSuperAdminAuthorized(uid)).toBe(false);
  });

  it('Teste 7 — Developer e Super Admin separados', async () => {
    const devUid = '37777b28-12d9-40a2-b70a-cec786ecfabe';
    const adminUid = '38888b28-12d9-40a2-b70a-cec786ecfabe';
    mockGetUser.mockResolvedValue({ data: { user: { id: devUid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: devUid,
        platform_roles: ['platform_developer'],
        is_platform_developer: true,
        is_platform_super_admin: false,
        gym_role: 'student',
      },
      error: null,
    });
    await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    expect(isPlatformDeveloperAuthorized(devUid)).toBe(true);
    expect(isPlatformSuperAdminAuthorized(devUid)).toBe(false);

    clearAuthorizationSnapshotCache();
    mockGetUser.mockResolvedValue({ data: { user: { id: adminUid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: adminUid,
        platform_roles: ['platform_super_admin'],
        is_platform_developer: false,
        is_platform_super_admin: true,
        gym_role: 'student',
      },
      error: null,
    });
    await refreshAuthorizationSnapshot();
    endAuthorizationReload();
    expect(isPlatformSuperAdminAuthorized(adminUid)).toBe(true);
    expect(isPlatformDeveloperAuthorized(adminUid)).toBe(false);
  });
});

describe('logout parity (051-B.1.2)', () => {
  it('Teste 5 — clearClientAuthorizationCaches', async () => {
    const uid = 'u1';
    await loadDeveloperSnapshot(uid);
    clearClientAuthorizationCaches();
    expect(getAuthorizationReloadGeneration()).toBeGreaterThan(0);
    expect(isPlatformDeveloperAuthorized(uid)).toBe(false);
  });
});