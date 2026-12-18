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
            payments_count: 2,
            last_payment_amount: 350,
            last_payment_received_at: '2026-02-01T00:00:00.000Z',
            last_payment_method: 'manual_pix',
            started_at: '2026-01-01T00:00:00.000Z',
            licenses_used: 5,
            access_granted_at: '2026-01-02T10:00:00.000Z',
          },
        ],
      },
      error: null,
    });
    const res = await listCompaniesForPlatformSuperAdmin();
    expect(res.ok).toBe(true);
    expect(res.companies[0].joinCode).toBe('ACADEMIATESTE');
    expect(res.companies[0].ownerId).toBeNull();
    expect(res.companies[0].paymentsCount).toBe(2);
    expect(res.companies[0].lastPaymentAmount).toBe(350);
    expect(res.companies[0].licensesUsed).toBe(5);
    expect(res.companies[0].startedAt).toContain('2026');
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