jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  mapProvisionError,
  provisionAcademyWithGymAdmin,
  provisionCompanyForPlatformSuperAdmin,
  rotateJoinCodePlatformSuperAdmin,
} from '../platformProvisionService';

const mockRpc = jest.fn();
const mockInvoke = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: mockRpc,
    functions: { invoke: mockInvoke },
  }),
}));

describe('platformProvisionService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('mapProvisionError traduz códigos conhecidos', () => {
    expect(mapProvisionError('unauthorized')).toMatch(/Super Admin/);
    expect(mapProvisionError('unknown')).toMatch(/Falha/);
  });

  it('provision — sucesso', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        company_id: 'c1',
        company_name: 'Academia X',
        join_code: 'ACADEMIAX',
        master_code: 'MASTER-XYZ',
        plan_type: 'academy_starter',
        max_licenses: 50,
        email: 'a@x.com',
      },
      error: null,
    });

    const res = await provisionCompanyForPlatformSuperAdmin({
      name: 'Academia X',
      email: 'a@x.com',
      planType: 'academy_starter',
      commercialKind: 'pilot',
      validityDays: 60,
    });

    expect(mockRpc).toHaveBeenCalledWith('provision_company_for_platform_super_admin', {
      p_payload: expect.objectContaining({
        name: 'Academia X',
        plan_type: 'academy_starter',
        commercial_kind: 'pilot',
        validity_days: 60,
      }),
    });
    expect(res.ok).toBe(true);
    expect(res.joinCode).toBe('ACADEMIAX');
  });

  it('provision — não expõe detail SQL ao caller', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, error: 'provision_failed', detail: 'relation foo does not exist' },
      error: null,
    });
    const res = await provisionCompanyForPlatformSuperAdmin({
      name: 'X',
      email: 'x@x.com',
      planType: 'academy_starter',
      commercialKind: 'pending_payment',
      validityDays: 90,
    });
    expect(res.error).toBe('provision_failed');
    expect((res as { detail?: string }).detail).toBeUndefined();
  });

  it('provision — erro RPC', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, error: 'duplicate_email' },
      error: null,
    });
    const res = await provisionCompanyForPlatformSuperAdmin({
      name: 'X',
      email: 'dup@x.com',
      planType: 'academy_starter',
      commercialKind: 'pending_payment',
      validityDays: 90,
    });
    expect(res.ok).toBe(false);
    expect(res.error).toBe('duplicate_email');
  });

  it('bundle — academia + admin via Edge', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        company_id: 'c1',
        company_name: 'Gym',
        join_code: 'JOIN1',
        master_code: 'M1',
        plan_type: 'academy_starter',
        max_licenses: 10,
        email: 'owner@gym.com',
      },
      error: null,
    });
    mockInvoke.mockResolvedValue({
      data: { ok: true, user_id: 'u1', username: 'owner_gym' },
      error: null,
    });

    const res = await provisionAcademyWithGymAdmin({
      name: 'Gym',
      email: 'owner@gym.com',
      planType: 'academy_starter',
      commercialKind: 'pilot',
      validityDays: 30,
      adminPassword: 'secret12',
      adminUsername: 'owner_gym',
    });

    expect(res.ok).toBe(true);
    expect(res.adminBootstrapOk).toBe(true);
    expect(res.adminUsername).toBe('owner_gym');
    expect(mockInvoke).toHaveBeenCalledWith(
      'platform-provision-gym-admin',
      expect.objectContaining({
        body: expect.objectContaining({ company_id: 'c1', password: 'secret12' }),
      }),
    );
  });

  it('bundle — senha curta', async () => {
    const res = await provisionAcademyWithGymAdmin({
      name: 'G',
      email: 'a@b.com',
      planType: 'academy_starter',
      commercialKind: 'pending_payment',
      validityDays: 90,
      adminPassword: '123',
    });
    expect(res.ok).toBe(false);
    expect(res.error).toBe('invalid_admin_password');
  });

  it('rotate — exige confirmação via RPC', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, join_code: 'CORPOATIVO2', message: 'ok' },
      error: null,
    });
    const rot = await rotateJoinCodePlatformSuperAdmin('c1', true);
    expect(mockRpc).toHaveBeenCalledWith('rotate_company_join_code_platform_super_admin', {
      p_company_id: 'c1',
      p_confirm: true,
    });
    expect(rot.joinCode).toBe('CORPOATIVO2');
  });
});