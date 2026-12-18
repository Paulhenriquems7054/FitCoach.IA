jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  checkCompanyOperationalAccess,
  mapOperationalAccessCode,
} from '../companyOperationalAccessRpcService';

const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ rpc: mockRpc }),
}));

describe('companyOperationalAccessRpcService (MASTER-03.5)', () => {
  beforeEach(() => mockRpc.mockReset());

  it('operational_ok — somente allowed e code', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, allowed: true, code: 'operational_ok' },
      error: null,
    });
    const res = await checkCompanyOperationalAccess('c1');
    expect(res.allowed).toBe(true);
    expect(res.code).toBe('operational_ok');
    expect(Object.keys(res)).toEqual(['allowed', 'code']);
  });

  it('forbidden — consulta cruzada / sem vínculo', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, allowed: false, code: 'forbidden' },
      error: null,
    });
    const res = await checkCompanyOperationalAccess('other-co');
    expect(res.allowed).toBe(false);
    expect(res.code).toBe('forbidden');
    expect(mapOperationalAccessCode('forbidden')).toMatch(/negado/i);
  });

  it('manual_payment_not_confirmed quando autorizado mas operação negada', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, allowed: false, code: 'manual_payment_not_confirmed' },
      error: null,
    });
    const res = await checkCompanyOperationalAccess('c1');
    expect(res.allowed).toBe(false);
  });

  it('resposta incompleta ok=true sem allowed', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true, code: 'operational_ok' }, error: null });
    const res = await checkCompanyOperationalAccess('c1');
    expect(res.allowed).toBe(false);
    expect(res.code).toBe('check_failed');
  });

  it('allowed true com code errado nega', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, allowed: true, code: 'payment_required' },
      error: null,
    });
    expect((await checkCompanyOperationalAccess('c1')).allowed).toBe(false);
  });

  it('objeto vazio / null', async () => {
    mockRpc.mockResolvedValue({ data: null, error: null });
    expect((await checkCompanyOperationalAccess('c1')).code).toBe('check_failed');
    mockRpc.mockResolvedValue({ data: {}, error: null });
    expect((await checkCompanyOperationalAccess('c1')).allowed).toBe(false);
  });

  it('subscription_period_unknown', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, allowed: false, code: 'subscription_period_unknown' },
      error: null,
    });
    const res = await checkCompanyOperationalAccess('c1');
    expect(res.allowed).toBe(false);
  });

  it('rpc_not_deployed', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { code: 'PGRST202', message: 'Could not find the function' },
    });
    expect((await checkCompanyOperationalAccess('c1')).code).toBe('rpc_not_deployed');
  });

  it('erro de banco', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { code: 'XX' } });
    expect((await checkCompanyOperationalAccess('c1')).code).toBe('check_failed');
  });

  it('não expõe campos legados na resposta do serviço', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        allowed: true,
        code: 'operational_ok',
        commercial_kind: 'pending_payment',
        subscription_id: 'secret',
      },
      error: null,
    });
    const res = await checkCompanyOperationalAccess('c1');
    expect(res).not.toHaveProperty('commercialKind');
    expect(res).not.toHaveProperty('subscriptionId');
  });
});