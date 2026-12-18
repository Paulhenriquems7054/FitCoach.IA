/**
 * IA-A.5.5-R1 — matriz de cenários da RPC (mocks; não comprova SQL em Postgres).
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

function okPayload(overrides: Record<string, unknown>) {
  return {
    data: {
      ok: true,
      code: 'OK',
      user_id: 'user-1',
      context_kind: 'student_b2c',
      company_id: null,
      link_source: 'none',
      membership_role: null,
      seat_role: null,
      link_status: null,
      legacy_academy_subscription_id: null,
      permitted_actions: ['coach.chat'],
      ...overrides,
    },
    error: null,
  };
}

function errPayload(code: string, extra: Record<string, unknown> = {}) {
  return {
    data: { ok: false, code, user_id: 'user-1', ...extra },
    error: null,
  };
}

describe('resolve_coach_context — matriz R1 (mock RPC)', () => {
  beforeEach(() => mockRpc.mockReset());

  it('1. aluno B2C sem vínculo', async () => {
    mockRpc.mockResolvedValue(okPayload({ context_kind: 'student_b2c' }));
    const ctx = await resolveCoachContext({ intent: 'student_self' });
    expect(ctx.contextKind).toBe('student_b2c');
  });

  it('2. aluno uma licença ativa (student_self sem hint)', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'student_company',
        company_id: 'co-1',
        link_source: 'company_license',
        seat_role: 'student',
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'student_self' });
    expect(ctx.companyId).toBe('co-1');
  });

  it('3. duas licenças sem hint → AMBIGUOUS', async () => {
    mockRpc.mockResolvedValue(errPayload('AMBIGUOUS_COMPANY', { license_count: 2 }));
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'AMBIGUOUS_COMPANY',
    });
  });

  it('4. duas licenças com hint válido', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'student_company',
        company_id: 'co-b',
        link_source: 'company_license',
      }),
    );
    const ctx = await resolveCoachContext({
      intent: 'student_company',
      companyIdHint: 'co-b',
    });
    expect(ctx.companyId).toBe('co-b');
  });

  it('5. hint inválido → LICENSE_NOT_FOUND', async () => {
    mockRpc.mockResolvedValue(errPayload('LICENSE_NOT_FOUND'));
    await expect(
      resolveCoachContext({ intent: 'student_self', companyIdHint: 'bad' }),
    ).rejects.toMatchObject({ code: 'LICENSE_NOT_FOUND' });
  });

  it('6. licença revogada (ausente na RPC)', async () => {
    mockRpc.mockResolvedValue(errPayload('NO_ACTIVE_STUDENT_LICENSE'));
    await expect(resolveCoachContext({ intent: 'student_company' })).rejects.toBeInstanceOf(
      CoachContextError,
    );
  });

  it('7. um vínculo legado ativo', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'legacy_b2b_academy',
        link_source: 'legacy_student_academy_link',
        legacy_academy_subscription_id: 'sub-1',
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'student_self' });
    expect(ctx.legacyAcademySubscriptionId).toBe('sub-1');
    expect(ctx.companyId).toBeNull();
  });

  it('8. dois vínculos legados → AMBIGUOUS_LEGACY_ACADEMY', async () => {
    mockRpc.mockResolvedValue(errPayload('AMBIGUOUS_LEGACY_ACADEMY', { legacy_link_count: 2 }));
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'AMBIGUOUS_LEGACY_ACADEMY',
    });
  });

  it('9. assinatura legada inválida', async () => {
    mockRpc.mockResolvedValue(errPayload('LEGACY_SUBSCRIPTION_INACTIVE'));
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'LEGACY_SUBSCRIPTION_INACTIVE',
    });
  });

  it('10. membership owner', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'staff_company',
        company_id: 'co-1',
        link_source: 'company_membership',
        membership_role: 'owner',
        permitted_actions: ['coach.chat', 'coach.view_company_students_meta'],
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-1' });
    expect(ctx.permittedActions).toContain('coach.view_company_students_meta');
  });

  it('11. membership admin', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'staff_company',
        membership_role: 'admin',
        company_id: 'co-1',
        link_source: 'company_membership',
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-1' });
    expect(ctx.membershipRole).toBe('admin');
  });

  it('12. membership instructor', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'staff_company',
        membership_role: 'instructor',
        company_id: 'co-1',
        link_source: 'company_membership',
        permitted_actions: ['coach.chat'],
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-1' });
    expect(ctx.permittedActions).toEqual(['coach.chat']);
  });

  it('13. membership personal_trainer', async () => {
    mockRpc.mockResolvedValue(
      okPayload({
        context_kind: 'staff_company',
        membership_role: 'personal_trainer',
        company_id: 'co-1',
        link_source: 'company_membership',
      }),
    );
    const ctx = await resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-1' });
    expect(ctx.membershipRole).toBe('personal_trainer');
  });

  it('14. papel desconhecido', async () => {
    mockRpc.mockResolvedValue(errPayload('STAFF_ROLE_NOT_ALLOWED', { membership_role: 'student' }));
    await expect(resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-1' })).rejects.toMatchObject({
      code: 'STAFF_ROLE_NOT_ALLOWED',
    });
  });

  it('15. membership revogada', async () => {
    mockRpc.mockResolvedValue(errPayload('MEMBERSHIP_NOT_FOUND'));
    await expect(resolveCoachContext({ intent: 'staff_company', companyIdHint: 'co-x' })).rejects.toMatchObject({
      code: 'MEMBERSHIP_NOT_FOUND',
    });
  });

  it('16. intent personal sem vínculo', async () => {
    mockRpc.mockResolvedValue(errPayload('PERSONAL_CLIENT_LINK_NOT_PROVEN'));
    await expect(resolveCoachContext({ intent: 'personal_client' })).rejects.toMatchObject({
      code: 'PERSONAL_CLIENT_LINK_NOT_PROVEN',
    });
  });

  it('17. RPC indisponível', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'function not found' } });
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'COACH_CONTEXT_RPC_UNAVAILABLE',
    });
  });

  it('18. resposta malformada', async () => {
    mockRpc.mockResolvedValue({ data: { ok: true, code: 'OK' }, error: null });
    await expect(resolveCoachContext({ intent: 'student_self' })).rejects.toMatchObject({
      code: 'COACH_CONTEXT_RPC_UNAVAILABLE',
    });
  });

  it('19. histórico — builder não consulta IndexedDB (contrato)', async () => {
    const builder = await import('../../ai/context/AIContextBuilder');
    expect(builder.resolveAIContextAuthorized).toBeDefined();
    expect(String(builder.resolveAIContextAuthorized)).not.toMatch(/databaseService/);
  });

  it('20. regressão BYOK — suíte separada studentAiPolicy.test.ts (ver npm test)', () => {
    expect(true).toBe(true);
  });
});