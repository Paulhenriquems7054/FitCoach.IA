/**
 * FASE 049-B — snapshot central de autorização (mocks).
 */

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
  getUserCompanyLinks: jest.fn(),
  canAccessCompanyAsStaff: jest.fn(() => false),
  listActiveStudentCompanies: jest.fn(() => []),
  listStaffCompanies: jest.fn(() => []),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import { getUserCompanyLinks } from '../userCompanyLinksService';
import {
  classifyPlatformRpcShape,
  parseFoundation017Rpc,
  parseMultiTenant025Rpc,
} from '../../auth/platformRpcContracts';
import {
  deriveAvailableHats,
  pickDefaultHat,
} from '../../auth/roleDefinitions';
import { resolveActiveHatFromPreference } from '../../auth/userContextService';
import {
  clearAuthorizationSnapshotCache,
  refreshAuthorizationSnapshot,
} from '../../auth/authorizationService';

const mockGetLinks = getUserCompanyLinks as jest.Mock;

describe('platformRpcContracts (DEC-049-09)', () => {
  it('classifica foundation_017 sem arrays company', () => {
    const data = {
      ok: true,
      user_id: 'u1',
      platform_roles: [],
      is_platform_super_admin: false,
      is_platform_developer: false,
      gym_role: 'admin',
    };
    expect(classifyPlatformRpcShape(data)).toBe('foundation_017');
    const parsed = parseFoundation017Rpc(data);
    expect(parsed.contract).toBe('foundation_017');
    expect(parsed.requiresMultiTenantUnavailable).toBe(true);
    expect(parsed.context.companyMemberships).toEqual([]);
  });

  it('classifica multi_tenant_025 quando arrays presentes', () => {
    const data = {
      ok: true,
      user_id: 'u2',
      platform_roles: ['platform_super_admin'],
      is_platform_super_admin: true,
      is_platform_developer: false,
      gym_role: null,
      company_licenses: [],
      company_memberships: [],
    };
    expect(classifyPlatformRpcShape(data)).toBe('multi_tenant_025');
    const parsed = parseMultiTenant025Rpc(data);
    expect(parsed.requiresMultiTenantUnavailable).toBe(false);
  });
});

describe('roleDefinitions (DEC-049-01)', () => {
  it('default hat prioriza platform_master sobre platform_technical', () => {
    const hats = deriveAvailableHats({
      platformCtx: {
        ok: true,
        platformRoles: ['platform_super_admin', 'platform_developer'],
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: true,
      },
      links: [],
      linksAuthoritative: false,
      profile: null,
    });
    expect(hats).toContain('platform_master');
    expect(hats).toContain('platform_technical');
    expect(pickDefaultHat(hats)).toBe('platform_master');
  });

  it('staff plataforma não herda hat aluno B2C só pelo perfil users', () => {
    const hats = deriveAvailableHats({
      platformCtx: {
        ok: true,
        platformRoles: ['platform_super_admin'],
        isPlatformSuperAdmin: true,
        isPlatformDeveloper: false,
      },
      links: [],
      linksAuthoritative: false,
      profile: { role: 'user', gymRole: 'student' } as any,
    });
    expect(hats).toEqual(['platform_master']);
  });
});

describe('refreshAuthorizationSnapshot', () => {
  beforeEach(() => {
    clearAuthorizationSnapshotCache();
    mockPlatformRpc.mockReset();
    mockGetUser.mockReset();
    mockGetLinks.mockReset();
    localStorage.clear();
  });

  it('fail-closed: sem autenticação Supabase', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null } });
    const snap = await refreshAuthorizationSnapshot();
    expect(snap.lifecycle).toBe('unauthenticated');
    expect(snap.sensitiveAccessAllowed).toBe(false);
  });

  it('sessão local demo não concede rotas sensíveis', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null } });
    const snap = await refreshAuthorizationSnapshot({
      localProfileId: 'dev123',
      profile: { nome: 'Dev', role: 'user' } as any,
    });
    expect(snap.sessionTrust).toBe('local_demo');
    expect(snap.sensitiveAccessAllowed).toBe(false);
    expect(snap.studentArea.limitedMode).toBe(true);
  });

  it('Administrador IndexedDB com id local:* classifica como demo', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null } });
    const snap = await refreshAuthorizationSnapshot({
      localProfileId: 'local:Administrador',
      profile: { id: 'local:Administrador', nome: 'Administrador', username: 'Administrador' } as any,
    });
    expect(snap.sessionTrust).toBe('local_demo');
    expect(snap.lifecycle).toBe('resolved');
  });

  it('RPC erro → fail-closed', async () => {
    mockGetUser.mockResolvedValue({
      data: { user: { id: '31113b28-12d9-40a2-b70a-cec786ecfabe' } },
    });
    mockPlatformRpc.mockResolvedValue({ data: null, error: { message: 'fail' } });
    const snap = await refreshAuthorizationSnapshot();
    expect(snap.platform.rpcOk).toBe(false);
    expect(snap.sensitiveAccessAllowed).toBe(false);
    expect(snap.studentArea.aiBlocked).toBe(true);
  });

  it('contrato 017 não carrega vínculos como autoritativos', async () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'admin',
      },
      error: null,
    });
    const snap = await refreshAuthorizationSnapshot();
    expect(snap.platform.contract).toBe('foundation_017');
    expect(snap.links.skippedReason).toBe('not_multi_tenant_contract');
    expect(mockGetLinks).not.toHaveBeenCalled();
    expect(snap.confidence).toBe('rpc_platform_only');
    expect(snap.normalized.canManageGym).toBe(true);
    expect(snap.sensitiveAccessAllowed).toBe(true);
  });

  it('super admin com contrato 025+ e links OK', async () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: ['platform_super_admin'],
        is_platform_super_admin: true,
        is_platform_developer: false,
        company_licenses: [],
        company_memberships: [],
      },
      error: null,
    });
    mockGetLinks.mockResolvedValue({ ok: true, links: [] });
    const snap = await refreshAuthorizationSnapshot();
    expect(snap.platform.contract).toBe('multi_tenant_025');
    expect(snap.activeHat).toBe('platform_master');
    expect(snap.normalized.canAccessPlatformMaster).toBe(true);
  });

  it('platform_master sem isPlatformSuperAdmin não concede flags master (049-C)', async () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    mockGetUser.mockResolvedValue({ data: { user: { id: uid } } });
    mockPlatformRpc.mockResolvedValue({
      data: {
        ok: true,
        user_id: uid,
        platform_roles: [],
        is_platform_super_admin: false,
        is_platform_developer: false,
        gym_role: 'admin',
      },
      error: null,
    });
    localStorage.setItem(`fitcoach.auth.active_hat_v1:${uid}`, 'platform_master');
    const snap = await refreshAuthorizationSnapshot();
    expect(snap.activeHat).not.toBe('platform_master');
    expect(snap.normalized.canAccessPlatformMaster).toBe(false);
  });

  it('hat memorizada inválida marca hatInvalid (DEC-049-10)', () => {
    const uid = '31113b28-12d9-40a2-b70a-cec786ecfabe';
    localStorage.setItem(`fitcoach.auth.active_hat_v1:${uid}`, 'platform_technical');
    const { activeHat, hatInvalid } = resolveActiveHatFromPreference(
      uid,
      ['platform_master'],
      'platform_master',
    );
    expect(hatInvalid).toBe(true);
    expect(activeHat).toBe('platform_master');
  });
});