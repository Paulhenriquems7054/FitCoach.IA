jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  daysRemaining,
  deriveOperationalLabel,
  listCompanyMasterAdminEventsPlatformSuperAdmin,
  mapCompanyAccessError,
  releaseCompanyAccessPlatformSuperAdmin,
  reactivateCompanyAccessPlatformSuperAdmin,
  suspendCompanyAccessPlatformSuperAdmin,
  updateCompanyContractPlatformSuperAdmin,
} from '../platformCompanyAccessService';

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ rpc: mockRpc }),
}));

describe('platformCompanyAccessService', () => {
  beforeEach(() => mockRpc.mockReset());

  it('updateCompanyContract — datas inválidas no client', async () => {
    const res = await updateCompanyContractPlatformSuperAdmin({
      companyId: 'c1',
      startedAt: '2026-06-01T00:00:00.000Z',
      expiresAt: '2026-01-01T00:00:00.000Z',
    });
    expect(res.ok).toBe(false);
    expect(res.error).toBe('invalid_dates');
    expect(mockRpc).not.toHaveBeenCalled();
  });

  it('updateCompanyContract — sucesso', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    const res = await updateCompanyContractPlatformSuperAdmin({
      companyId: 'c1',
      startedAt: '2026-01-01T00:00:00.000Z',
      expiresAt: '2026-12-31T23:59:59.000Z',
      eventKind: 'master_contract_renewed',
    });
    expect(res.ok).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith('update_company_contract_platform_super_admin', {
      p_payload: expect.objectContaining({
        company_id: 'c1',
        event_kind: 'master_contract_renewed',
      }),
    });
  });

  it('release — payment_not_confirmed', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'payment_not_confirmed' }, error: null });
    const res = await releaseCompanyAccessPlatformSuperAdmin('c1');
    expect(res.error).toBe('payment_not_confirmed');
    expect(mapCompanyAccessError('payment_not_confirmed')).toMatch(/pagamento/i);
  });

  it('release — não altera payment_status no payload', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    await releaseCompanyAccessPlatformSuperAdmin('c1');
    expect(mockRpc).toHaveBeenCalledWith('release_company_access_platform_super_admin', {
      p_company_id: 'c1',
    });
  });

  it('suspend e reactivate chamam RPC correta', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    await suspendCompanyAccessPlatformSuperAdmin('c1');
    await reactivateCompanyAccessPlatformSuperAdmin('c1');
    expect(mockRpc).toHaveBeenNthCalledWith(1, 'suspend_company_access_platform_super_admin', {
      p_company_id: 'c1',
    });
    expect(mockRpc).toHaveBeenNthCalledWith(2, 'reactivate_company_access_platform_super_admin', {
      p_company_id: 'c1',
    });
  });

  it('reactivate — contract_expired', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'contract_expired' }, error: null });
    const res = await reactivateCompanyAccessPlatformSuperAdmin('c1');
    expect(res.error).toBe('contract_expired');
  });

  it('list events — unauthorized', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'unauthorized' }, error: null });
    const res = await listCompanyMasterAdminEventsPlatformSuperAdmin('c1');
    expect(res.ok).toBe(false);
    expect(res.events).toHaveLength(0);
  });

  it('deriveOperationalLabel — suspensa', () => {
    const future = new Date(Date.now() + 86400000).toISOString();
    expect(
      deriveOperationalLabel({
        status: 'suspended',
        paymentStatus: 'paid',
        expiresAt: future,
      }),
    ).toBe('Suspensa');
  });

  it('deriveOperationalLabel — PIX registrado não confirmado', () => {
    const future = new Date(Date.now() + 86400000).toISOString();
    expect(
      deriveOperationalLabel({
        status: 'active',
        paymentStatus: 'pending',
        expiresAt: future,
        paymentsCount: 1,
        confirmedPaymentsCount: 0,
      }),
    ).toBe('PIX registrado (não confirmado)');
  });

  it('deriveOperationalLabel — expirada', () => {
    const past = new Date(Date.now() - 86400000).toISOString();
    expect(deriveOperationalLabel({ status: 'active', paymentStatus: 'paid', expiresAt: past })).toBe(
      'Expirada',
    );
  });

  it('daysRemaining', () => {
    const future = new Date(Date.now() + 3 * 86400000).toISOString();
    const d = daysRemaining(future);
    expect(d).toBeGreaterThanOrEqual(2);
    expect(d).toBeLessThanOrEqual(4);
  });

  it('sem .from no client mock', async () => {
    const client = (await import('../supabaseService')).getSupabaseClient() as { rpc: jest.Mock; from?: unknown };
    expect(client.from).toBeUndefined();
  });
});