jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  listCompanyPaymentRecordsPlatformSuperAdmin,
  mapCompanyFinanceError,
  normalizeDecimalAmountString,
  registerCompanyManualPaymentPlatformSuperAdmin,
  validateManualPaymentForm,
} from '../platformCompanyFinanceService';

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ rpc: mockRpc }),
}));

describe('platformCompanyFinanceService', () => {
  beforeEach(() => {
    mockRpc.mockReset();
  });

  describe('normalizeDecimalAmountString', () => {
    it.each([
      ['150.00', true],
      ['150.50', true],
      ['0.01', true],
      ['150,50', true],
      ['0', false],
      ['-1', false],
      ['1.234', false],
      ['abc', false],
      ['', false],
    ])('amount %s válido=%s', (amount, ok) => {
      const res = normalizeDecimalAmountString(amount);
      expect(res.ok).toBe(ok);
    });
  });

  it('register — PIX válido com referência e amount string', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        payment: {
          id: 'pay-1',
          company_id: 'c1',
          amount: 499.9,
          currency: 'BRL',
          received_at: '2026-03-01T12:00:00.000Z',
          payment_method: 'manual_pix',
          payment_source: 'manual',
          external_reference: 'PIX-ABC',
          admin_notes: null,
          status: 'recorded',
          recorded_by_user_id: 'u1',
          recorded_at: '2026-03-02T10:00:00.000Z',
        },
      },
      error: null,
    });

    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '499.90',
      receivedAt: '2026-03-01T12:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: '  PIX-ABC  ',
    });

    expect(mockRpc).toHaveBeenCalledWith(
      'register_company_manual_payment_platform_super_admin',
      expect.objectContaining({
        p_payload: expect.objectContaining({
          company_id: 'c1',
          amount: '499.90',
          payment_method: 'manual_pix',
          external_reference: 'PIX-ABC',
          currency: 'BRL',
          ack_no_reference: false,
        }),
      }),
    );
    expect(res.ok).toBe(true);
    expect(mockRpc.mock.calls[0][1].p_payload).not.toHaveProperty('payment_status');
  });

  it('register — sem referência sem ack (bloqueio client)', async () => {
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
    });
    expect(res.ok).toBe(false);
    expect(res.error).toBe('reference_required_or_ack');
    expect(mockRpc).not.toHaveBeenCalled();
  });

  it('register — sem referência com ack', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true, payment: null }, error: null });
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      ackNoReference: true,
    });
    expect(res.ok).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith(
      'register_company_manual_payment_platform_super_admin',
      expect.objectContaining({
        p_payload: expect.objectContaining({ ack_no_reference: true, external_reference: null }),
      }),
    );
  });

  it('register — unauthorized', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'unauthorized' }, error: null });
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: 'REF-OK',
    });
    expect(res.ok).toBe(false);
    expect(mapCompanyFinanceError('unauthorized')).toMatch(/Super Admin/);
  });

  it('register — duplicate_reference com existing_payment_id', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, error: 'duplicate_reference', existing_payment_id: 'existing-99' },
      error: null,
    });
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: 'DUP',
    });
    expect(res.error).toBe('duplicate_reference');
    expect(res.existingPaymentId).toBe('existing-99');
  });

  it('register — RPC não deployada', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { code: 'PGRST202', message: 'Could not find the function' },
    });
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: 'X',
    });
    expect(res.error).toBe('rpc_not_deployed');
  });

  it('register — amount inválido não chama RPC', async () => {
    const res = await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '0',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: 'REF',
    });
    expect(res.error).toBe('invalid_amount');
    expect(mockRpc).not.toHaveBeenCalled();
  });

  it('listCompanyPaymentRecords — compatível com paginação opcional', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        payments: [
          {
            id: 'p1',
            company_id: 'c1',
            amount: 100,
            currency: 'BRL',
            received_at: '2026-01-02T00:00:00.000Z',
            payment_method: 'manual_pix',
            payment_source: 'manual',
            external_reference: null,
            admin_notes: null,
            status: 'recorded',
            recorded_by_user_id: 'u1',
            recorded_at: '2026-01-02T01:00:00.000Z',
            provider_payment_id: null,
            recorded_by_email: 'admin@x.com',
          },
        ],
        limit: 50,
        offset: 0,
        total_count: 1,
        has_more: false,
      },
      error: null,
    });

    const res = await listCompanyPaymentRecordsPlatformSuperAdmin('c1');
    expect(mockRpc).toHaveBeenCalledWith('list_company_payment_records_platform_super_admin', {
      p_company_id: 'c1',
      p_limit: 50,
      p_offset: 0,
    });
    expect(res.payments).toHaveLength(1);
    expect(res.hasMore).toBe(false);
    expect(res.totalCount).toBe(1);
  });

  it('list — segunda página', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, payments: [], limit: 50, offset: 50, has_more: false, total_count: 3 },
      error: null,
    });
    await listCompanyPaymentRecordsPlatformSuperAdmin('c1', { limit: 50, offset: 50 });
    expect(mockRpc).toHaveBeenCalledWith('list_company_payment_records_platform_super_admin', {
      p_company_id: 'c1',
      p_limit: 50,
      p_offset: 50,
    });
  });

  it('validateManualPaymentForm — referência e ack', () => {
    expect(
      validateManualPaymentForm({
        amount: '10.00',
        receivedAt: '2026-01-01T10:00',
        externalReference: '  abc  ',
      }),
    ).toBeNull();
    expect(
      validateManualPaymentForm({
        amount: '10.00',
        receivedAt: '2026-01-01T10:00',
      }),
    ).toMatch(/referência|confirme/i);
    expect(
      validateManualPaymentForm({
        amount: '10.00',
        receivedAt: '2026-01-01T10:00',
        ackNoReference: true,
      }),
    ).toBeNull();
  });

  it('não expõe insert direto na tabela (somente rpc no mock)', async () => {
    const client = (await import('../supabaseService')).getSupabaseClient() as {
      rpc: jest.Mock;
      from?: jest.Mock;
    };
    expect(client.from).toBeUndefined();
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '1.00',
      receivedAt: '2026-01-01T00:00:00.000Z',
      paymentMethod: 'manual_pix',
      externalReference: 'R1',
    });
    expect(mockRpc).toHaveBeenCalledTimes(1);
  });
});