jest.mock('../supabaseService', () => ({
  getSupabaseClient: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { getSupabaseClient } from '../supabaseService';
import {
  previewAcademyActivationCode,
  validateAndActivateCode,
  DEPRECATED_ACADEMY_013_MESSAGE,
} from '../activationCodeService';

const mockGetSupabaseClient = getSupabaseClient as jest.MockedFunction<typeof getSupabaseClient>;

describe('activationCodeService (RPC 013 descontinuado — 024.7)', () => {
  const rpc = jest.fn();
  const getUser = jest.fn();

  beforeEach(() => {
    jest.clearAllMocks();
    mockGetSupabaseClient.mockReturnValue({
      rpc,
      auth: { getUser },
    } as unknown as ReturnType<typeof getSupabaseClient>);
  });

  it('rejeita join code FC- sem chamar RPC 013', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'u1' } }, error: null });
    const result = await validateAndActivateCode('u1', 'FC-ABC1234567');
    expect(result.success).toBe(false);
    expect(result.error).toBe(DEPRECATED_ACADEMY_013_MESSAGE);
    expect(rpc).not.toHaveBeenCalled();
  });

  it('rejeita ativação se userId não for o autenticado', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'u1' } }, error: null });
    const result = await validateAndActivateCode('u2', 'ACAD-X');
    expect(result.success).toBe(false);
    expect(result.error).toMatch(/autenticado/i);
    expect(rpc).not.toHaveBeenCalled();
  });

  it('não chama redeem_academy_activation_code (fluxo join_code obrigatório)', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'u1' } }, error: null });
    const result = await validateAndActivateCode('u1', 'acad-1');
    expect(rpc).not.toHaveBeenCalled();
    expect(result.success).toBe(false);
    expect(result.error).toBe(DEPRECATED_ACADEMY_013_MESSAGE);
  });

  it('preview não chama RPC e retorna mensagem de join_code', async () => {
    const result = await previewAcademyActivationCode('qualquer');
    expect(rpc).not.toHaveBeenCalled();
    expect(result.valid).toBe(false);
    expect(result.error).toBe(DEPRECATED_ACADEMY_013_MESSAGE);
  });
});