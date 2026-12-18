/**
 * Testes — ativação BYOK (teste de conexão + helpers wizard).
 */

import {
  BYOK_CONNECTION_TEST_FEATURE,
  buildByokCredentialFingerprint,
  classifyConnectionTestError,
  connectionTestUserMessage,
  isConnectionTestValidForCredential,
  resolveWizardStepAfterDeepLink,
  resolveWizardStepDefault,
  testByokConnectionViaPolicy,
} from '../coachByokActivationService';
import { ByokError, AI_RATE_LIMIT, BYOK_INVALID_KEY, BYOK_NOT_CONFIGURED } from '../byokErrors';
import {
  StudentAiPolicyError,
  STUDENT_AI_NOT_STUDENT,
  STUDENT_AI_NOT_OPTED_IN,
  STUDENT_AI_BYOK_REQUIRED,
} from '../studentAiPolicyErrors';

const mockInvokeAiWithPolicy = jest.fn();

jest.mock('../invokeAiWithPolicy', () => ({
  invokeAiWithPolicy: (...args: unknown[]) => mockInvokeAiWithPolicy(...args),
}));

describe('buildByokCredentialFingerprint', () => {
  it('none quando não configurado', () => {
    expect(buildByokCredentialFingerprint({ configured: false })).toBe('none');
  });
  it('muda quando hint ou updated_at mudam', () => {
    const a = buildByokCredentialFingerprint({
      configured: true,
      credential_hint: '1234',
      updated_at: 't1',
    });
    const b = buildByokCredentialFingerprint({
      configured: true,
      credential_hint: '5678',
      updated_at: 't1',
    });
    expect(a).not.toBe(b);
  });
});

describe('isConnectionTestValidForCredential', () => {
  it('válido só com fingerprint igual', () => {
    expect(
      isConnectionTestValidForCredential('success', 'fp1', 'fp1'),
    ).toBe(true);
    expect(
      isConnectionTestValidForCredential('success', 'fp1', 'fp2'),
    ).toBe(false);
  });
});

describe('resolveWizardStepAfterDeepLink', () => {
  it('null enquanto carrega', () => {
    expect(resolveWizardStepAfterDeepLink(true, true, true)).toBeNull();
  });
  it('etapa 2 sem consentimento', () => {
    expect(resolveWizardStepAfterDeepLink(false, false, false)).toBe(2);
  });
  it('etapa 3 quando configurado', () => {
    expect(resolveWizardStepAfterDeepLink(false, true, true)).toBe(3);
  });
});

describe('resolveWizardStepDefault', () => {
  it('etapa 1 sem consent', () => {
    expect(resolveWizardStepDefault(false, false)).toBe(1);
  });
});

describe('classifyConnectionTestError', () => {
  it('mapeia chave inválida', () => {
    expect(classifyConnectionTestError(new ByokError(BYOK_INVALID_KEY, 'x'))).toBe('invalid_key');
  });
  it('mapeia rate limit e concorrência (mesmo código cliente)', () => {
    expect(classifyConnectionTestError(new ByokError(AI_RATE_LIMIT, 'x'))).toBe('rate_limit');
  });
  it('mapeia BYOK não configurado', () => {
    expect(classifyConnectionTestError(new ByokError(BYOK_NOT_CONFIGURED, 'x'))).toBe(
      'configuration',
    );
  });
  it('mapeia política como configuração', () => {
    expect(
      classifyConnectionTestError(
        new StudentAiPolicyError(STUDENT_AI_NOT_STUDENT, 'somente alunos'),
      ),
    ).toBe('configuration');
  });
});

describe('connectionTestUserMessage', () => {
  it('mensagem de perfil para NOT_STUDENT', () => {
    const msg = connectionTestUserMessage(
      'configuration',
      new StudentAiPolicyError(STUDENT_AI_NOT_STUDENT, ''),
    );
    expect(msg).toContain('perfil');
  });
  it('opt-in requerido', () => {
    const msg = connectionTestUserMessage(
      'configuration',
      new StudentAiPolicyError(STUDENT_AI_NOT_OPTED_IN, ''),
    );
    expect(msg).toMatch(/adesão|Minha IA/i);
  });
  it('BYOK requerido', () => {
    const msg = connectionTestUserMessage(
      'configuration',
      new StudentAiPolicyError(STUDENT_AI_BYOK_REQUIRED, ''),
    );
    expect(msg).toMatch(/chave|Gemini/i);
  });
});

describe('testByokConnectionViaPolicy', () => {
  beforeEach(() => {
    mockInvokeAiWithPolicy.mockReset();
  });

  it('sucesso com texto na resposta', async () => {
    mockInvokeAiWithPolicy.mockResolvedValue({ text: 'OK' });
    const out = await testByokConnectionViaPolicy('gemini-1.5-flash');
    expect(out).toEqual({ ok: true });
    expect(mockInvokeAiWithPolicy).toHaveBeenCalledWith(
      expect.objectContaining({
        feature: BYOK_CONNECTION_TEST_FEATURE,
        operation: 'text',
        model: 'gemini-1.5-flash',
        temperature: 0,
      }),
    );
  });

  it('falha em resposta vazia', async () => {
    mockInvokeAiWithPolicy.mockResolvedValue({ text: '   ' });
    const out = await testByokConnectionViaPolicy();
    expect(out.ok).toBe(false);
    if (!out.ok) expect(out.status).toBe('unknown');
  });

  it('falha amigável em rate limit', async () => {
    mockInvokeAiWithPolicy.mockRejectedValue(new ByokError(AI_RATE_LIMIT, 'limite'));
    const out = await testByokConnectionViaPolicy();
    expect(out.ok).toBe(false);
    if (!out.ok) {
      expect(out.status).toBe('rate_limit');
      expect(out.message).toMatch(/limite/i);
    }
  });

  it('falha chave inválida', async () => {
    mockInvokeAiWithPolicy.mockRejectedValue(new ByokError(BYOK_INVALID_KEY, 'bad'));
    const out = await testByokConnectionViaPolicy();
    expect(out.ok).toBe(false);
    if (!out.ok) expect(out.status).toBe('invalid_key');
  });

  it('falha perfil não elegível', async () => {
    mockInvokeAiWithPolicy.mockRejectedValue(
      new StudentAiPolicyError(STUDENT_AI_NOT_STUDENT, ''),
    );
    const out = await testByokConnectionViaPolicy();
    expect(out.ok).toBe(false);
    if (!out.ok) expect(out.status).toBe('configuration');
  });
});