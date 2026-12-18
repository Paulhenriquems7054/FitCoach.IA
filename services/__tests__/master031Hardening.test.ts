/**
 * MASTER-03.1 — cenários via mocks de RPC/serviço (não valida SQL/RLS reais).
 */

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ rpc: mockRpc }),
}));

import {
  confirmCompanyManualPaymentPlatformSuperAdmin,
  isPaymentFinanciallyConfirmed,
  registerCompanyManualPaymentPlatformSuperAdmin,
} from '../platformCompanyFinanceService';
import { updateCompanyForPlatformSuperAdmin } from '../platformProvisionService';
import { releaseCompanyAccessPlatformSuperAdmin } from '../platformCompanyAccessService';

describe('MASTER-03.1 hardening (unit)', () => {
  beforeEach(() => mockRpc.mockReset());

  it('037 — tentativa de alterar status retorna restricted_field', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'restricted_field' }, error: null });
    const res = await updateCompanyForPlatformSuperAdmin({
      companyId: 'c1',
      name: 'A',
      email: 'a@x.com',
    });
    expect(res.error).toBe('restricted_field');
    expect(mockRpc).toHaveBeenCalledWith('update_company_for_platform_super_admin', {
      p_payload: expect.not.objectContaining({ status: expect.anything() }),
    });
  });

  it('PIX registrado sem confirmar — register não envia payment_status', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, payment: { id: 'p1', company_id: 'c1', status: 'recorded' } },
      error: null,
    });
    await registerCompanyManualPaymentPlatformSuperAdmin({
      companyId: 'c1',
      amount: '10.00',
      receivedAt: new Date().toISOString(),
      paymentMethod: 'manual_pix',
      ackNoReference: true,
    });
    expect(mockRpc.mock.calls[0][1].p_payload).not.toHaveProperty('payment_status');
  });

  it('PIX confirmado — RPC dedicada', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });
    await confirmCompanyManualPaymentPlatformSuperAdmin('pay-1');
    expect(mockRpc).toHaveBeenCalledWith('confirm_company_manual_payment_platform_super_admin', {
      p_payment_id: 'pay-1',
    });
  });

  it('liberação sem pagamento confirmado', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'payment_not_confirmed' }, error: null });
    const res = await releaseCompanyAccessPlatformSuperAdmin('c1');
    expect(res.ok).toBe(false);
    expect(res.error).toBe('payment_not_confirmed');
  });

  it('isPaymentFinanciallyConfirmed distingue recorded vs confirmado', () => {
    expect(
      isPaymentFinanciallyConfirmed({
        id: '1',
        companyId: 'c',
        amount: 1,
        currency: 'BRL',
        receivedAt: '',
        paymentMethod: 'manual_pix',
        paymentSource: 'manual',
        externalReference: null,
        adminNotes: null,
        status: 'recorded',
        recordedByUserId: 'u',
        recordedAt: '',
        providerPaymentId: null,
        recordedByEmail: null,
        confirmedAt: null,
        confirmedByUserId: null,
      }),
    ).toBe(false);
    expect(
      isPaymentFinanciallyConfirmed({
        id: '1',
        companyId: 'c',
        amount: 1,
        currency: 'BRL',
        receivedAt: '',
        paymentMethod: 'manual_pix',
        paymentSource: 'manual',
        externalReference: null,
        adminNotes: null,
        status: 'recorded',
        recordedByUserId: 'u',
        recordedAt: '',
        providerPaymentId: null,
        recordedByEmail: null,
        confirmedAt: new Date().toISOString(),
        confirmedByUserId: 'admin',
      }),
    ).toBe(true);
  });
});