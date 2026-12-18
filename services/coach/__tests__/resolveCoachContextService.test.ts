/**
 * Fase IA-A.5.5 — parse e contrato da RPC resolve_coach_context (mock).
 */

const mockRpc = jest.fn();

jest.mock('../../supabaseService', () => ({
  getSupabaseClient: () => ({
    rpc: (...args: unknown[]) => mockRpc(...args),
  }),
}));

jest.mock('../../../utils/logger', () => ({
  logger: { warn: jest.fn(), error: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import { resolveCoachContext } from '../resolveCoachContextService';
import { CoachContextError } from '../coachContextErrors';

describe('resolveCoachContextService', () => {
  beforeEach(() => {
    mockRpc.mockReset();
  });

  it('rejeita usuário não autenticado (RPC)', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, code: 'NOT_AUTHENTICATED' },
      error: null,
    });
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toBeInstanceOf(
      CoachContextError,
    );
  });

  it('resolve student_company com licença', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        code: 'OK',
        user_id: 'u1',
        context_kind: 'student_company',
        company_id: 'c1',
        link_source: 'company_license',
        membership_role: null,
        seat_role: 'student',
        link_status: 'active',
        legacy_academy_subscription_id: null,
        permitted_actions: ['coach.chat'],
      },
      error: null,
    });
    const ctx = await resolveCoachContext({
      intent: 'student_company',
      companyIdHint: 'c1',
    });
    expect(ctx.contextKind).toBe('student_company');
    expect(ctx.companyId).toBe('c1');
    expect(mockRpc).toHaveBeenCalledWith('resolve_coach_context', {
      p_intent: 'student_company',
      p_company_id_hint: 'c1',
    });
  });

  it('hint inválido em student_self retorna LICENSE_NOT_FOUND', async () => {
    mockRpc.mockResolvedValue({
      data: { ok: false, code: 'LICENSE_NOT_FOUND', user_id: 'u1' },
      error: null,
    });
    await expect(
      resolveCoachContext({ intent: 'student_self', companyIdHint: 'bad-co' }),
    ).rejects.toMatchObject({ code: 'LICENSE_NOT_FOUND' });
  });

  it('personal_client retorna PERSONAL_CLIENT_LINK_NOT_PROVEN', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: false,
        code: 'PERSONAL_CLIENT_LINK_NOT_PROVEN',
        user_id: 'u1',
      },
      error: null,
    });
    await expect(
      resolveCoachContext({ intent: 'personal_client', companyIdHint: 'x' }),
    ).rejects.toMatchObject({ code: 'PERSONAL_CLIENT_LINK_NOT_PROVEN' });
  });

  it('legacy B2B separado de company', async () => {
    mockRpc.mockResolvedValue({
      data: {
        ok: true,
        code: 'OK',
        user_id: 'u1',
        context_kind: 'legacy_b2b_academy',
        company_id: null,
        link_source: 'legacy_student_academy_link',
        membership_role: null,
        seat_role: 'student',
        link_status: 'active',
        legacy_academy_subscription_id: 'sub-1',
        permitted_actions: ['coach.chat'],
      },
      error: null,
    });
    const ctx = await resolveCoachContext({ intent: 'student_self' });
    expect(ctx.companyId).toBeNull();
    expect(ctx.legacyAcademySubscriptionId).toBe('sub-1');
  });

  it('falha RPC técnica', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'function not found' } });
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'COACH_CONTEXT_RPC_UNAVAILABLE',
    });
  });
});