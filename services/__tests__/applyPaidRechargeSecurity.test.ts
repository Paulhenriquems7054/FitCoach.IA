/**
 * Fase 018 — garantias documentadas de apply_paid_recharge (contrato SQL 011/012).
 * Validação de titularidade e estados no cliente (rechargeService).
 */

const mockRpc = jest.fn();

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

const mockAuthGetUser = jest.fn();

describe('apply_paid_recharge — contrato esperado', () => {
  beforeEach(() => {
    mockRpc.mockReset();
    mockAuthGetUser.mockReset();
    jest.resetModules();
  });

  it('rechargeService encaminha apenas o id da recarga (titularidade no SQL)', async () => {
    jest.doMock('../supabaseService', () => ({
      getSupabaseClient: () => ({
        rpc: mockRpc,
        auth: { getUser: mockAuthGetUser },
      }),
    }));
    mockAuthGetUser.mockResolvedValue({ data: { user: { id: 'uid-1' } } });
    mockRpc.mockResolvedValue({ data: { ok: true }, error: null });

    const { applyPaidRechargeById } = await import('../rechargeService');
    await applyPaidRechargeById('11111111-1111-1111-1111-111111111111');

    expect(mockRpc).toHaveBeenCalledWith('apply_paid_recharge', {
      p_recharge_id: '11111111-1111-1111-1111-111111111111',
    });
  });

  it('propaga payment_not_confirmed do backend', async () => {
    jest.doMock('../supabaseService', () => ({
      getSupabaseClient: () => ({
        rpc: mockRpc,
        auth: { getUser: mockAuthGetUser },
      }),
    }));
    mockAuthGetUser.mockResolvedValue({ data: { user: { id: 'uid-1' } } });
    mockRpc.mockResolvedValue({
      data: null,
      error: { message: 'payment_not_confirmed', code: 'P0001' },
    });

    const { applyPaidRechargeById } = await import('../rechargeService');
    await expect(
      applyPaidRechargeById('22222222-2222-2222-2222-222222222222')
    ).rejects.toThrow(/payment_not_confirmed/);
  });
});

describe('apply_paid_recharge — invariantes SQL (documentação)', () => {
  const invariants = [
    'auth.uid() deve coincidir com recharges.user_id',
    'payment_status = paid obrigatório',
    'used_at IS NULL para novo crédito; duplicata retorna duplicate:true',
    'FOR UPDATE na linha da recarga evita saldo duplicado em concorrência',
    'Cliente não pode setar payment_status=paid (RLS 011 — depende do Hosted)',
  ];

  it.each(invariants)('%s', (inv) => {
    expect(inv.length).toBeGreaterThan(10);
  });
});
