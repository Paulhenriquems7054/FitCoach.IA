jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

const mockCheck = jest.fn();

jest.mock('../companyOperationalAccessRpcService', () => ({
  checkCompanyOperationalAccess: (...args: unknown[]) => mockCheck(...args),
  mapOperationalAccessCode: (code?: string) => `msg:${code}`,
}));

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({ from: jest.fn() }),
}));

import { validateGymSubscription } from '../subscriptionValidationMiddleware';

describe('subscriptionValidationMiddleware.validateGymSubscription (03.5)', () => {
  beforeEach(() => jest.clearAllMocks());

  it('permite somente com allowed explícito', async () => {
    mockCheck.mockResolvedValue({ allowed: true, code: 'operational_ok' });
    const res = await validateGymSubscription('c1');
    expect(res.hasAccess).toBe(true);
    expect(res.company).toBeUndefined();
  });

  it('nega forbidden (aluno consultando outra empresa)', async () => {
    mockCheck.mockResolvedValue({ allowed: false, code: 'forbidden' });
    const res = await validateGymSubscription('c-other');
    expect(res.hasAccess).toBe(false);
    expect(res.operationalCode).toBe('forbidden');
  });

  it('nega empresa suspensa via RPC', async () => {
    mockCheck.mockResolvedValue({ allowed: false, code: 'company_inactive' });
    expect((await validateGymSubscription('c1')).hasAccess).toBe(false);
  });

  it('rpc ausente', async () => {
    mockCheck.mockResolvedValue({ allowed: false, code: 'rpc_not_deployed' });
    expect((await validateGymSubscription('c1')).hasAccess).toBe(false);
  });

  it('resposta incompleta no serviço', async () => {
    mockCheck.mockResolvedValue({ allowed: false, code: 'check_failed' });
    expect((await validateGymSubscription('c1')).hasAccess).toBe(false);
  });
});