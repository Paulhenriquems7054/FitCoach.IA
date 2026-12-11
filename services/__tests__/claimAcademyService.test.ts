jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import {
  claimAcademyOwnership,
  mapClaimAcademyError,
} from '../claimAcademyService';

const mockRpc = jest.fn();
const mockGetUser = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: mockRpc,
    auth: { getUser: mockGetUser },
  }),
}));

describe('claimAcademyService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    mockGetUser.mockResolvedValue({ data: { user: { id: 'user-1' } }, error: null });
  });

  it('mensagem genérica para falhas que não revelam enumeração', () => {
    const generic = mapClaimAcademyError('invalid_code');
    expect(mapClaimAcademyError('email_mismatch')).toBe(generic);
    expect(mapClaimAcademyError('email_not_confirmed')).toBe(generic);
    expect(mapClaimAcademyError('owner_already_claimed')).toBe(generic);
    expect(mapClaimAcademyError('academy_unavailable')).toBe(generic);
  });

  it('ativação com sucesso', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, error: 'success', company_id: 'c1', company_name: 'Academia X' },
      error: null,
    });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.ok).toBe(true);
    expect(res.companyId).toBe('c1');
    expect(mockRpc).toHaveBeenCalledWith('redeem_master_code', { p_code: 'MASTER-ABC' });
  });

  it('falha do RPC mapeada para invalid_code (anti-enumeração)', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'email_mismatch' }, error: null });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.ok).toBe(false);
    expect(res.error).toBe('invalid_code');
  });

  it('erro PostgREST (função ausente) → rpc_not_deployed', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { code: 'PGRST202', message: 'Could not find the function public.redeem_master_code(p_code)' },
    });
    const res = await claimAcademyOwnership('ACADEMIA-E9C', 'user-1');
    expect(res.error).toBe('rpc_not_deployed');
  });

  it('erro PostgREST (trigger billing / RPC legada) → rpc_not_deployed ou claim_failed', async () => {
    mockRpc.mockResolvedValue({
      data: null,
      error: { message: 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente' },
    });
    const res = await claimAcademyOwnership('ACADEMIA-E9C', 'user-1');
    expect(['rpc_not_deployed', 'claim_failed']).toContain(res.error);
  });

  it('resposta legada 011 com companyId', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, companyId: 'legacy-co', isAdmin: true },
      error: null,
    });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.ok).toBe(true);
    expect(res.companyId).toBe('legacy-co');
  });

  it('já é proprietário', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: true, error: 'already_owner', company_id: 'c1', company_name: 'X' },
      error: null,
    });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.ok).toBe(true);
    expect(res.alreadyOwner).toBe(true);
  });

  it('usuário não autenticado', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null }, error: null });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.ok).toBe(false);
    expect(res.error).toBe('not_authenticated');
  });

  it('segue sessão Supabase se userId do contexto divergir', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: 'session-uuid' } }, error: null });
    mockRpc.mockResolvedValue({
      data: { ok: true, error: 'success', company_id: 'c1', company_name: 'X' },
      error: null,
    });
    const res = await claimAcademyOwnership('MASTER-ABC', 'indexeddb-outro-id');
    expect(res.ok).toBe(true);
    expect(res.companyId).toBe('c1');
  });

  it('rate limited', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'rate_limited' }, error: null });
    const res = await claimAcademyOwnership('MASTER-ABC', 'user-1');
    expect(res.error).toBe('rate_limited');
  });

  it('código inválido unificado', async () => {
    mockRpc.mockResolvedValue({ data: { ok: false, error: 'invalid_code' }, error: null });
    const res = await claimAcademyOwnership('X', 'user-1');
    expect(res.error).toBe('invalid_code');
  });

  it('não envia código no RPC além de p_code', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true, error: 'success', company_id: 'c1' }, error: null });
    await claimAcademyOwnership('  ab-cd  ', 'user-1');
    expect(mockRpc).toHaveBeenCalledWith('redeem_master_code', { p_code: 'ab-cd' });
  });
});