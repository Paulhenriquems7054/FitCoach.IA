jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  previewCompanyJoinCode,
  redeemCompanyJoinCode,
  mapJoinCodeError,
  getOwnerJoinCode,
  rotateCompanyJoinCode,
} from '../joinCodeService';

const mockRpc = jest.fn();
const mockGetUser = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: mockRpc,
    auth: { getUser: mockGetUser },
  }),
}));

describe('joinCodeService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockGetUser.mockResolvedValue({ data: { user: { id: 'user-1' } }, error: null });
  });

  it('preview — código válido', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, company_display_name: 'Academia X', seats_available: 3 },
      error: null,
    });
    const result = await previewCompanyJoinCode('fc-abcd');
    expect(mockRpc).toHaveBeenCalledWith('preview_company_join_code', { p_code: 'fc-abcd' });
    expect(result.ok).toBe(true);
    expect(result.companyDisplayName).toBe('Academia X');
  });

  it('preview — invalid_code', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'invalid_code' }, error: null });
    const result = await previewCompanyJoinCode('x');
    expect(result.ok).toBe(false);
    expect(result.error).toBe('invalid_code');
  });

  it('redeem — não autenticado', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null }, error: null });
    const result = await redeemCompanyJoinCode('FC-123');
    expect(result.ok).toBe(false);
    expect(result.error).toBe('unauthorized');
    expect(mockRpc).not.toHaveBeenCalled();
  });

  it('redeem — sucesso', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, error: 'success', company_id: 'c-1', seats_remaining: 2 },
      error: null,
    });
    const result = await redeemCompanyJoinCode('FC-OK');
    expect(mockRpc).toHaveBeenCalledWith('redeem_company_join_code', { p_code: 'FC-OK' });
    expect(result.ok).toBe(true);
    expect(result.companyId).toBe('c-1');
  });

  it('mapJoinCodeError — mensagem genérica', () => {
    expect(mapJoinCodeError('no_available_seats')).toContain('vagas');
  });

  it('get_owner_join_code', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, join_code: 'FC-ABC', join_code_version: 2 },
      error: null,
    });
    const r = await getOwnerJoinCode('company-1');
    expect(r.ok).toBe(true);
    expect(r.joinCode).toBe('FC-ABC');
  });

  it('rotate — unauthorized', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'unauthorized' }, error: null });
    const r = await rotateCompanyJoinCode('company-1');
    expect(r.ok).toBe(false);
  });
});