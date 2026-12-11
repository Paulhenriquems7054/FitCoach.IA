jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { listCompaniesForPlatformSuperAdmin } from '../companyService';

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ rpc: mockRpc }),
}));

describe('listCompaniesForPlatformSuperAdmin', () => {
  beforeEach(() => mockRpc.mockReset());

  it('mapeia companies da RPC', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        companies: [
          {
            id: 'cc12',
            name: 'ACADEMIA TESTE',
            email: 'a@b.com',
            plan_type: 'academy_pro',
            plan_name: 'Pack Pro',
            max_licenses: 30,
            join_code: 'ACADEMIATESTE',
            master_code: 'ACADEMIA-E9C',
            owner_id: null,
            status: 'active',
            payment_status: 'paid',
          },
        ],
      },
      error: null,
    });
    const res = await listCompaniesForPlatformSuperAdmin();
    expect(res.ok).toBe(true);
    expect(res.companies[0].joinCode).toBe('ACADEMIATESTE');
    expect(res.companies[0].ownerId).toBeNull();
  });

  it('detecta RPC 036 não deployada', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { code: 'PGRST202', message: 'Could not find the function public.list_companies_for_platform_super_admin' },
    });
    const res = await listCompaniesForPlatformSuperAdmin();
    expect(res.ok).toBe(false);
    expect(res.error).toBe('rpc_not_deployed');
  });
});