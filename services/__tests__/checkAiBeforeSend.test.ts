/**
 * Modelo A — Fase 1: fachada somente leitura.
 */

import type { User } from '../../types';
import { Goal } from '../../types';
import type { CheckAiBeforeSendDeps } from '../modelA/checkAiBeforeSendTypes';

jest.mock('../../utils/logger', () => ({
  logger: { warn: jest.fn(), error: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: jest.fn(),
  listActiveStudentCompanies: jest.fn(() => []),
  canAccessCompanyAsStaff: jest.fn(() => false),
  userHasCompanyAccess: jest.fn(() => false),
}));

jest.mock('../consumptionCompanyContext', () => ({
  resolveValidatedStudentCompanyId: jest.fn(),
  clearActiveCompanySession: jest.fn(),
}));

jest.mock('../companyOperationalAccessRpcService', () => ({
  checkCompanyOperationalAccess: jest.fn(),
}));

jest.mock('../invokeAiWithPolicy', () => ({
  getStudentAiEligibility: jest.fn(),
}));

jest.mock('../academiaLimitsService', () => ({
  verificarLimiteAntesUso: jest.fn(),
  consumirUso: jest.fn(),
}));

jest.mock('../aiGatewayService', () => ({
  invokeAiProxy: jest.fn(),
}));

const baseStudent = (): User => ({
  id: 'student-1',
  nome: 'Aluno',
  idade: 20,
  genero: 'Masculino',
  peso: 70,
  altura: 175,
  objetivo: Goal.PERDER_PESO,
  points: 0,
  disciplineScore: 0,
  completedChallengeIds: [],
  isAnonymized: false,
  weightHistory: [],
  role: 'user',
  subscription: 'free',
  gymRole: 'student',
  tenantRole: 'student',
});

function institutionalHappyDeps(
  overrides?: Partial<CheckAiBeforeSendDeps>,
): CheckAiBeforeSendDeps {
  return {
    getUserCompanyLinks: jest.fn().mockResolvedValue({
      ok: true,
      links: [
        {
          companyId: 'company-a',
          kind: 'student_license',
          status: 'active',
          seatRole: 'student',
        },
      ],
    }),
    listActiveStudentCompanies: jest.fn().mockReturnValue(['company-a']),
    resolveValidatedStudentCompanyId: jest.fn().mockResolvedValue('company-a'),
    checkCompanyOperationalAccess: jest.fn().mockResolvedValue({ allowed: true, code: 'operational_ok' }),
    readCoachVirtualEntitlement: jest.fn().mockResolvedValue({ confirmed: true, source: 'test' }),
    readAcademyAggregateBudget: jest.fn().mockResolvedValue({ exhausted: false, source: 'test' }),
    readPlatformBudget: jest.fn().mockResolvedValue({ exhausted: false, source: 'test' }),
    verificarLimiteAntesUso: jest.fn().mockResolvedValue({
      podeUsar: true,
      limiteAtual: 50,
      usadoAtual: 2,
      restante: 48,
      mensagem: '',
    }),
    getStudentAiEligibility: jest.fn().mockResolvedValue({ allowed: false, code: 'BYOK_NOT_CONFIGURED' }),
    rpc054Homologated: false,
    ...overrides,
  };
}

describe('checkAiBeforeSend — Modelo A Fase 1', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('1. aluno com licença e academia elegível → institutional_ready_for_ui, canSend false', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps(),
    );
    expect(out.mode).toBe('institutional');
    expect(out.reason).toBe('institutional_ready_for_ui');
    expect(out.status).toBe('pending_validation');
    expect(out.canDisplayCoach).toBe(true);
    expect(out.canSend).toBe(false);
    expect(out.context?.companyId).toBe('company-a');
  });

  it('2. aluno sem licença → institutional_license_required ou byok', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
        listActiveStudentCompanies: jest.fn().mockReturnValue([]),
      }),
    );
    expect(out.mode).toBe('byok');
    expect(out.institutionalBlockedReason).toBe('institutional_license_required');
    expect(out.canSend).toBe(false);
  });

  it('3. academia inativa → institutional_company_inactive', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        checkCompanyOperationalAccess: jest.fn().mockResolvedValue({
          allowed: false,
          code: 'access_not_released',
        }),
      }),
    );
    expect(out.mode).toBe('institutional');
    expect(out.reason).toBe('institutional_company_inactive');
    expect(out.canSend).toBe(false);
  });

  it('5. entitlement não confirmado → bloqueado; pode cair em BYOK se elegível', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        readCoachVirtualEntitlement: jest.fn().mockResolvedValue({ confirmed: false, source: 'stub' }),
        getStudentAiEligibility: jest.fn().mockResolvedValue({ allowed: true }),
      }),
    );
    expect(out.mode).toBe('byok');
    expect(out.institutionalBlockedReason).toBe('institutional_entitlement_unconfirmed');
    expect(out.canSend).toBe(true);
  });

  it('6. duas academias sem 054 → pending_validation', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        listActiveStudentCompanies: jest.fn().mockReturnValue(['c1', 'c2']),
        getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
      }),
    );
    expect(out.reason).toBe('institutional_pending_context_validation');
    expect(out.canSend).toBe(false);
  });

  it('7. links indisponíveis → institutional_status_unavailable', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: false, links: [] }),
      }),
    );
    expect(out.reason).toBe('institutional_status_unavailable');
  });

  it('8. limite individual atingido', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        verificarLimiteAntesUso: jest.fn().mockResolvedValue({
          podeUsar: false,
          limiteAtual: 10,
          usadoAtual: 10,
          restante: 0,
          mensagem: 'Limite',
        }),
      }),
    );
    expect(out.reason).toBe('institutional_quota_exhausted');
    expect(out.canSend).toBe(false);
  });

  it('9. limite agregado academia', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        readAcademyAggregateBudget: jest.fn().mockResolvedValue({ exhausted: true, source: 'test' }),
      }),
    );
    expect(out.reason).toBe('institutional_budget_exhausted');
  });

  it('10. orçamento global plataforma', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        readPlatformBudget: jest.fn().mockResolvedValue({ exhausted: true, source: 'test' }),
      }),
    );
    expect(out.reason).toBe('institutional_platform_budget_exhausted');
  });

  it('11. B2C com BYOK válido', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
        listActiveStudentCompanies: jest.fn().mockReturnValue([]),
        getStudentAiEligibility: jest.fn().mockResolvedValue({ allowed: true }),
      }),
    );
    expect(out.mode).toBe('byok');
    expect(out.reason).toBe('byok_ready');
    expect(out.canSend).toBe(true);
  });

  it('12. B2C sem BYOK', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        getUserCompanyLinks: jest.fn().mockResolvedValue({ ok: true, links: [] }),
        listActiveStudentCompanies: jest.fn().mockReturnValue([]),
      }),
    );
    expect(out.mode).toBe('byok');
    expect(out.reason).toBe('byok_not_configured');
    expect(out.canSend).toBe(false);
  });

  it('13. BYOK + vínculo institucional com entitlement pendente → BYOK', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        readCoachVirtualEntitlement: jest.fn().mockResolvedValue({ confirmed: false, source: 'stub' }),
        getStudentAiEligibility: jest.fn().mockResolvedValue({ allowed: true }),
      }),
    );
    expect(out.mode).toBe('byok');
    expect(out.canSend).toBe(true);
  });

  it('14. staff sem licença de aluno', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const admin = { ...baseStudent(), gymRole: 'admin' as const, tenantRole: 'admin_academy' as const };
    const out = await checkAiBeforeSend({ user: admin, intent: 'coach_text' }, institutionalHappyDeps());
    expect(out.reason).toBe('institutional_out_of_scope_staff');
    expect(out.canSend).toBe(false);
  });

  it('15. personal trainer fora do escopo', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const pt = { ...baseStudent(), tenantRole: 'personal_trainer' as const };
    const out = await checkAiBeforeSend({ user: pt, intent: 'coach_text' }, institutionalHappyDeps());
    expect(out.context?.kind).toBe('personal');
    expect(out.canSend).toBe(false);
  });

  it('16. preferência local explícita', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend({
      user: baseStudent(),
      intent: 'coach_text',
      explicitLocalPreference: true,
    });
    expect(out.mode).toBe('local');
    expect(out.reason).toBe('local_explicit');
    expect(out.canSend).toBe(true);
  });

  it('17. não aceita company_id do cliente — resolve só via links', async () => {
    const resolve = jest.fn().mockResolvedValue('company-a');
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({ resolveValidatedStudentCompanyId: resolve }),
    );
    expect(resolve).toHaveBeenCalledWith(null);
  });

  it('18. falha de serviço de consulta', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        verificarLimiteAntesUso: jest.fn().mockRejectedValue(new Error('rpc down')),
      }),
    );
    expect(out.reason).toBe('institutional_status_unavailable');
  });

  it('19. resposta incompleta de limite', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps({
        verificarLimiteAntesUso: jest.fn().mockResolvedValue({
          podeUsar: false,
          limiteAtual: 0,
          usadoAtual: 0,
          restante: 0,
          mensagem: '',
        }),
      }),
    );
    expect(out.reason).toBe('institutional_quota_exhausted');
  });

  it('20. consultas concorrentes sem efeitos colaterais', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const deps = institutionalHappyDeps();
    await Promise.all([
      checkAiBeforeSend({ user: baseStudent(), intent: 'coach_text' }, deps),
      checkAiBeforeSend({ user: baseStudent(), intent: 'coach_text' }, deps),
    ]);
    const { consumirUso } = await import('../academiaLimitsService');
    const { invokeAiProxy } = await import('../aiGatewayService');
    expect(consumirUso).not.toHaveBeenCalled();
    expect(invokeAiProxy).not.toHaveBeenCalled();
  });

  it('não declara RPC 054 homologada', async () => {
    const { MODEL_A_RPC_054_HOMOLOGATED } = await import('../modelA/checkAiBeforeSendTypes');
    expect(MODEL_A_RPC_054_HOMOLOGATED).toBe(false);
  });

  it('institucional nunca autoriza canSend', async () => {
    const { checkAiBeforeSend } = await import('../modelA/checkAiBeforeSend');
    const out = await checkAiBeforeSend(
      { user: baseStudent(), intent: 'coach_text' },
      institutionalHappyDeps(),
    );
    expect(out.mode).toBe('institutional');
    expect(out.canSend).toBe(false);
  });
});