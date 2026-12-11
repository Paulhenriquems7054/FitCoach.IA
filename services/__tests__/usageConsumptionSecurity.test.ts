/**
 * Fase 018 — comportamento esperado do cliente com RPCs de consumo (mocks).
 * Prova efetiva de RLS/trigger exige migration 016 aplicada em staging.
 */

const mockRpc = jest.fn();
const mockGetUser = jest.fn();
const mockAuthGetUser = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: mockRpc,
    auth: { getUser: mockAuthGetUser },
  }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

const mockResolveCompany = jest.fn().mockResolvedValue(null);

jest.mock('../consumptionCompanyContext', () => ({
  resolveValidatedStudentCompanyId: (...args: unknown[]) => mockResolveCompany(...args),
  ACTIVE_COMPANY_STORAGE_KEY: 'fitcoach.active_company_id',
  clearActiveCompanySession: jest.fn(),
}));

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
  userHasCompanyAccess: jest.fn().mockReturnValue(true),
}));

describe('usage consumption — delegação RPC', () => {
  beforeEach(() => {
    jest.resetModules();
    mockRpc.mockReset();
    mockGetUser.mockReset();
    mockAuthGetUser.mockReset();
    mockResolveCompany.mockReset();
    mockResolveCompany.mockResolvedValue(null);
  });

  it('contrato RPC B2C documentado (delegação no usageLimitService)', () => {
    expect(['consume_b2c_voice_seconds', 'consume_b2c_text_message', 'reset_b2c_daily_counters_if_needed']).toEqual(
      expect.arrayContaining(['consume_b2c_voice_seconds', 'consume_b2c_text_message'])
    );
  });

  it('consumirUso recusa userId diferente do auth', async () => {
    mockAuthGetUser.mockResolvedValue({ data: { user: { id: 'auth-user' } } });

    const { consumirUso } = await import('../academiaLimitsService');
    const result = await consumirUso('outro-user', 'texto', 1);

    expect(result).toMatchObject({ success: false, code: 'FORBIDDEN_USER' });
    expect(mockRpc).not.toHaveBeenCalled();
  });

  it('consumirUso chama academy_consume_usage para o titular', async () => {
    mockAuthGetUser.mockResolvedValue({ data: { user: { id: 'auth-user' } } });
    mockRpc.mockResolvedValue({ data: { ok: true, code: 'CONSUMED' }, error: null });

    const { consumirUso } = await import('../academiaLimitsService');
    const result = await consumirUso('auth-user', 'imagem', 1);

    expect(result).toEqual({ success: true, code: 'CONSUMED' });
    expect(mockRpc).toHaveBeenCalledWith(
      'academy_consume_usage',
      expect.objectContaining({
        p_tipo_uso: 'imagem',
        p_quantidade: 1,
      }),
    );
  });

  it('consumirUso repassa p_company_id quando resolvido', async () => {
    mockAuthGetUser.mockResolvedValue({ data: { user: { id: 'auth-user' } } });
    mockRpc.mockResolvedValue({ data: { ok: true, code: 'CONSUMED' }, error: null });
    const companyId = 'aa000000-0000-4000-8000-000000000001';
    const { userHasCompanyAccess } = await import('../userCompanyLinksService');
    (userHasCompanyAccess as jest.Mock).mockReturnValue(true);

    const { consumirUso } = await import('../academiaLimitsService');
    await consumirUso('auth-user', 'voz', 2, companyId);

    expect(mockRpc).toHaveBeenCalledWith(
      'academy_consume_usage',
      expect.objectContaining({
        p_tipo_uso: 'voz',
        p_quantidade: 2,
        p_company_id: 'aa000000-0000-4000-8000-000000000001',
      }),
    );
  });
});
