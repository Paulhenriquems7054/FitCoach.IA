/**
 * Fase IA-A.5.3 — AI Gateway, registry e BYOK provider.
 */

const mockInvokeAiWithPolicy = jest.fn();
const mockResolveCoachContext = jest.fn();

jest.mock('../../invokeAiWithPolicy', () => ({
  invokeAiWithPolicy: (...args: unknown[]) => mockInvokeAiWithPolicy(...args),
}));

jest.mock('../../coach/resolveCoachContextService', () => ({
  resolveCoachContext: (...args: unknown[]) => mockResolveCoachContext(...args),
}));

function mockCoachStudentSelf() {
  mockResolveCoachContext.mockResolvedValue({
    ok: true,
    code: 'OK',
    userId: 'u1',
    contextKind: 'student_b2c',
    companyId: null,
    linkSource: 'none',
    membershipRole: null,
    seatRole: null,
    linkStatus: null,
    legacyAcademySubscriptionId: null,
    permittedActions: ['coach.chat'],
  });
}

jest.mock('../../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import { StudentAiPolicyError, STUDENT_AI_NOT_STUDENT } from '../../studentAiPolicyErrors';
import { ByokError, BYOK_NOT_CONFIGURED } from '../../byokErrors';
import { completeAI } from '../AIGateway';
import { AI_INVALID_REQUEST } from '../errors';
import {
  resolveAIProvider,
  registerAIProvider,
  resetAIProviderRegistryForTests,
  setAIProviderEnabled,
} from '../AIProviderRegistry';
import { AI_PROVIDER_NOT_FOUND, AI_PROVIDER_NOT_ENABLED } from '../errors';
import { geminiBYOKProvider } from '../providers/GeminiBYOKProvider';
import type { AIProvider } from '../AIProvider';
import { CoachContextError } from '../../coach/coachContextErrors';

const baseRequest = {
  providerId: 'gemini_byok' as const,
  feature: 'test_feature',
  prompt: 'Olá',
  scope: { kind: 'student_personal' as const },
};

describe('validateAICompletionRequest via completeAI', () => {
  beforeEach(() => {
    mockInvokeAiWithPolicy.mockReset();
    mockResolveCoachContext.mockReset();
    resetAIProviderRegistryForTests();
    registerAIProvider(geminiBYOKProvider, { enabled: true });
    mockCoachStudentSelf();
    mockInvokeAiWithPolicy.mockResolvedValue({ text: 'ok' });
  });

  it('rejeita solicitação sem prompt', async () => {
    await expect(
      completeAI({ ...baseRequest, prompt: '  ' }),
    ).rejects.toMatchObject({ code: AI_INVALID_REQUEST });
    expect(mockInvokeAiWithPolicy).not.toHaveBeenCalled();
  });

  it('rejeita provider ollama (não operacional)', async () => {
    await expect(
      completeAI({ ...baseRequest, providerId: 'ollama' }),
    ).rejects.toMatchObject({ code: AI_INVALID_REQUEST });
  });

  it('encaminha gemini_byok e preserva metadados', async () => {
    const out = await completeAI({
      ...baseRequest,
      conversationId: 'conv-1',
      generation: { model: 'gemini-1.5-flash' },
      metadata: { surface: 'test' },
    });
    expect(mockInvokeAiWithPolicy).toHaveBeenCalledWith(
      expect.objectContaining({
        feature: 'test_feature',
        prompt: 'Olá',
        model: 'gemini-1.5-flash',
      }),
      undefined,
    );
    expect(out).toMatchObject({
      text: 'ok',
      providerId: 'gemini_byok',
      feature: 'test_feature',
      conversationId: 'conv-1',
      scope: { kind: 'student_personal' },
    });
  });

  it('propaga StudentAiPolicyError sem fallback', async () => {
    mockInvokeAiWithPolicy.mockRejectedValue(
      new StudentAiPolicyError(STUDENT_AI_NOT_STUDENT, 'não aluno'),
    );
    await expect(completeAI(baseRequest)).rejects.toBeInstanceOf(StudentAiPolicyError);
  });

  it('propaga ByokError sem fallback', async () => {
    mockInvokeAiWithPolicy.mockRejectedValue(
      new ByokError(BYOK_NOT_CONFIGURED, 'configure'),
    );
    await expect(completeAI(baseRequest)).rejects.toBeInstanceOf(ByokError);
  });
});

describe('AIProviderRegistry', () => {
  beforeEach(() => {
    resetAIProviderRegistryForTests();
    registerAIProvider(geminiBYOKProvider, { enabled: true });
  });

  it('resolve provider registrado', () => {
    expect(resolveAIProvider('gemini_byok').id).toBe('gemini_byok');
  });

  it('erro para provider inexistente', () => {
    expect(() => resolveAIProvider('platform_cloud')).toThrow(
      expect.objectContaining({ code: AI_PROVIDER_NOT_FOUND }),
    );
  });

  it('erro quando provider desabilitado', () => {
    setAIProviderEnabled('gemini_byok', false);
    expect(() => resolveAIProvider('gemini_byok')).toThrow(
      expect.objectContaining({ code: AI_PROVIDER_NOT_ENABLED }),
    );
  });
});

describe('resolveCoachContext via gateway', () => {
  beforeEach(() => {
    mockInvokeAiWithPolicy.mockReset();
    mockResolveCoachContext.mockReset();
    resetAIProviderRegistryForTests();
    registerAIProvider(geminiBYOKProvider, { enabled: true });
    mockInvokeAiWithPolicy.mockResolvedValue({ text: 'x' });
  });

  it('rejeita companyId não comprovado na RPC', async () => {
    mockResolveCoachContext.mockRejectedValue(
      new CoachContextError('LICENSE_NOT_FOUND', 'sem licença'),
    );
    await expect(
      completeAI({
        ...baseRequest,
        scope: { kind: 'student_academy', companyId: 'fake-co' },
      }),
    ).rejects.toBeInstanceOf(CoachContextError);
    expect(mockInvokeAiWithPolicy).not.toHaveBeenCalled();
  });

  it('aceita contexto resolvido pelo backend', async () => {
    mockResolveCoachContext.mockResolvedValue({
      ok: true,
      code: 'OK',
      userId: 'u1',
      contextKind: 'student_company',
      companyId: 'real-co',
      linkSource: 'company_license',
      membershipRole: null,
      seatRole: 'student',
      linkStatus: 'active',
      legacyAcademySubscriptionId: null,
      permittedActions: ['coach.chat'],
    });
    await completeAI({
      ...baseRequest,
      scope: { kind: 'student_academy', companyId: 'real-co' },
    });
    expect(mockInvokeAiWithPolicy).toHaveBeenCalled();
  });
});

describe('GeminiBYOKProvider delegação', () => {
  const fakeProvider: AIProvider = {
    id: 'gemini_byok',
    isAvailable: async () => true,
    complete: geminiBYOKProvider.complete,
  };

  beforeEach(() => {
    mockInvokeAiWithPolicy.mockReset();
    mockResolveCoachContext.mockReset();
    mockCoachStudentSelf();
  });

  it('chama invokeAiWithPolicy exatamente uma vez', async () => {
    mockInvokeAiWithPolicy.mockResolvedValue({ text: 'delegado' });
    const res = await fakeProvider.complete(baseRequest, { expectedUserId: 'u1' });
    expect(mockInvokeAiWithPolicy).toHaveBeenCalledTimes(1);
    expect(res.text).toBe('delegado');
  });
});