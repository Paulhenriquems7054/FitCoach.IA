/**
 * Fase IA-A.2.4 — política individual aluno + consentimento RPC + BYOK (mocks).
 */

const mockGetUser = jest.fn();
const mockGetProfile = jest.fn();
const mockInvokeAiProxy = jest.fn();
const mockRpc = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    auth: { getUser: mockGetUser },
    rpc: (...args: unknown[]) => mockRpc(...args),
  }),
  authService: {
    getCurrentUserProfile: () => mockGetProfile(),
  },
}));

jest.mock('../aiGatewayService', () => ({
  invokeAiProxy: (...args: unknown[]) => mockInvokeAiProxy(...args),
}));

jest.mock('../platformAuthorizationService', () => ({
  isPlatformDeveloperAuthorized: () => false,
  isPlatformSuperAdminAuthorized: () => false,
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import {
  STUDENT_AI_NOT_STUDENT,
  STUDENT_AI_NOT_OPTED_IN,
  STUDENT_AI_BYOK_REQUIRED,
  STUDENT_AI_PROFILE_MISMATCH,
  STUDENT_AI_POLICY_UNAVAILABLE,
} from '../studentAiPolicyErrors';
import { resetStudentAiTechnicalMetricsForTests } from '../studentAiTechnicalMetrics';
import { isEligibleStudentForIndividualAi } from '../studentAiProfile';

const studentUser = {
  id: '11111111-1111-4111-8111-111111111111',
  tenantRole: 'student',
  gymRole: 'student',
  username: 'aluno',
};

const gymAdminUser = {
  id: '22222222-2222-4222-8222-222222222222',
  tenantRole: 'admin_academy',
  gymRole: 'admin',
};

function mockAccessAllowed(allowed: boolean, code?: string) {
  mockRpc.mockImplementation((name: string) => {
    if (name === 'assert_student_ai_individual_access') {
      return Promise.resolve({
        data: allowed ? { allowed: true } : { allowed: false, code },
        error: null,
      });
    }
    return Promise.resolve({ data: null, error: null });
  });
}

describe('studentAiProfile', () => {
  it('aluno elegível', () => {
    expect(isEligibleStudentForIndividualAi(studentUser as any)).toBe(true);
  });
  it('admin academia bloqueado', () => {
    expect(isEligibleStudentForIndividualAi(gymAdminUser as any)).toBe(false);
  });
  it('aluno + papel bloqueador: bloqueado', () => {
    expect(
      isEligibleStudentForIndividualAi({
        id: 'x',
        tenantRole: 'student',
        gymRole: 'trainer',
      } as any),
    ).toBe(false);
  });
  it('access_blocked bloqueia', () => {
    expect(
      isEligibleStudentForIndividualAi({
        ...studentUser,
        accessBlocked: true,
      } as any),
    ).toBe(false);
  });
  it('developer plataforma bloqueado', () => {
    expect(
      isEligibleStudentForIndividualAi(studentUser as any, { platformDeveloper: true }),
    ).toBe(false);
  });
});

describe('invokeAiWithPolicy', () => {
  beforeEach(() => {
    jest.resetModules();
    mockGetUser.mockReset();
    mockGetProfile.mockReset();
    mockInvokeAiProxy.mockReset();
    mockRpc.mockReset();
    resetStudentAiTechnicalMetricsForTests();
  });

  async function loadPolicy() {
    return import('../invokeAiWithPolicy');
  }

  it('bloqueia sem autenticação', async () => {
    mockGetUser.mockResolvedValue({ data: { user: null } });
    const { assertStudentAiPolicyOrThrow } = await loadPolicy();
    await expect(assertStudentAiPolicyOrThrow()).rejects.toMatchObject({
      code: 'STUDENT_AI_NOT_AUTHENTICATED',
    });
    expect(mockInvokeAiProxy).not.toHaveBeenCalled();
  });

  it('bloqueia perfil não-aluno', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: gymAdminUser.id } } });
    mockGetProfile.mockResolvedValue(gymAdminUser);
    const { assertStudentAiPolicyOrThrow } = await loadPolicy();
    await expect(assertStudentAiPolicyOrThrow()).rejects.toMatchObject({
      code: STUDENT_AI_NOT_STUDENT,
    });
  });

  it('bloqueia aluno sem consentimento (RPC)', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: studentUser.id } } });
    mockGetProfile.mockResolvedValue(studentUser);
    mockAccessAllowed(false, 'AI_OPT_IN_REQUIRED');
    const { assertStudentAiPolicyOrThrow } = await loadPolicy();
    await expect(assertStudentAiPolicyOrThrow()).rejects.toMatchObject({
      code: STUDENT_AI_NOT_OPTED_IN,
    });
  });

  it('bloqueia aluno sem BYOK (RPC)', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: studentUser.id } } });
    mockGetProfile.mockResolvedValue(studentUser);
    mockAccessAllowed(false, 'BYOK_NOT_CONFIGURED');
    const { assertStudentAiPolicyOrThrow } = await loadPolicy();
    await expect(assertStudentAiPolicyOrThrow()).rejects.toMatchObject({
      code: STUDENT_AI_BYOK_REQUIRED,
    });
  });

  it('aluno autorizado chama invokeAiProxy', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: studentUser.id } } });
    mockGetProfile.mockResolvedValue(studentUser);
    mockAccessAllowed(true);
    mockInvokeAiProxy.mockResolvedValue({ text: 'ok' });

    const { invokeAiWithPolicy } = await loadPolicy();
    const out = await invokeAiWithPolicy({ feature: 'chat', prompt: 'oi' });
    expect(out.text).toBe('ok');
    expect(mockInvokeAiProxy).toHaveBeenCalledTimes(1);
    expect(mockRpc).toHaveBeenCalledWith('assert_student_ai_individual_access', {
      p_require_byok: true,
    });
  });

  it('RPC indisponível fail-closed', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: studentUser.id } } });
    mockGetProfile.mockResolvedValue(studentUser);
    mockRpc.mockResolvedValue({ data: null, error: { message: 'down' } });
    const { assertStudentAiPolicyOrThrow } = await loadPolicy();
    await expect(assertStudentAiPolicyOrThrow()).rejects.toMatchObject({
      code: STUDENT_AI_POLICY_UNAVAILABLE,
    });
  });

  it('rejeita expectedUserId diferente da sessão', async () => {
    mockGetUser.mockResolvedValue({ data: { user: { id: studentUser.id } } });
    mockGetProfile.mockResolvedValue(studentUser);
    mockAccessAllowed(true);
    const { invokeAiWithPolicy } = await loadPolicy();
    await expect(
      invokeAiWithPolicy({ feature: 'chat', prompt: 'x' }, { expectedUserId: 'outro-id' }),
    ).rejects.toMatchObject({ code: STUDENT_AI_PROFILE_MISMATCH });
    expect(mockInvokeAiProxy).not.toHaveBeenCalled();
  });
});