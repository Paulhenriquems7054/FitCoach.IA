import { invokeAiProxy } from '../aiGatewayService';
import { AI_RATE_LIMIT, BYOK_NOT_CONFIGURED, ByokError } from '../byokErrors';

const invokeMock = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    functions: { invoke: invokeMock },
  }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { warn: jest.fn(), error: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

describe('aiGatewayService', () => {
  beforeEach(() => {
    invokeMock.mockReset();
  });

  it('propaga BYOK_NOT_CONFIGURED quando Edge retorna byok_not_configured', async () => {
    invokeMock.mockResolvedValue({
      data: { error: 'byok_not_configured', code: 'BYOK_NOT_CONFIGURED' },
      error: null,
    });
    await expect(
      invokeAiProxy({ feature: 'test', prompt: 'oi' }),
    ).rejects.toBeInstanceOf(ByokError);
    await expect(
      invokeAiProxy({ feature: 'test', prompt: 'oi' }),
    ).rejects.toMatchObject({ code: BYOK_NOT_CONFIGURED });
  });

  it('propaga AI_RATE_LIMIT quando Edge retorna 429', async () => {
    invokeMock.mockResolvedValue({
      data: { error: 'rate_limit_exceeded', code: 'AI_RATE_LIMIT' },
      error: null,
    });
    await expect(invokeAiProxy({ feature: 'test', prompt: 'x' })).rejects.toMatchObject({
      code: AI_RATE_LIMIT,
    });
  });

  it('retorna texto em sucesso', async () => {
    invokeMock.mockResolvedValue({
      data: { text: 'resposta' },
      error: null,
    });
    const out = await invokeAiProxy({ feature: 'chat', prompt: 'oi' });
    expect(out.text).toBe('resposta');
    expect(invokeMock).toHaveBeenCalledWith(
      'ai-proxy',
      expect.objectContaining({
        body: expect.objectContaining({ feature: 'chat', prompt: 'oi', operation: 'text' }),
      }),
    );
  });
});