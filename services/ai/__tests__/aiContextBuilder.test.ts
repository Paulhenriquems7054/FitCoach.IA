import { CoachContextError } from '../../coach/coachContextErrors';
import {
  resolveAIContextAuthorized,
  resolvedCoachContextToAIContextScope,
} from '../context/AIContextBuilder';

const mockResolveCoachContext = jest.fn();

jest.mock('../../coach/resolveCoachContextService', () => ({
  resolveCoachContext: (...args: unknown[]) => mockResolveCoachContext(...args),
}));

describe('AIContextBuilder IA-A.5.5', () => {
  beforeEach(() => {
    mockResolveCoachContext.mockReset();
  });

  it('usa hints e não valida scope do cliente diretamente', async () => {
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

    const out = await resolveAIContextAuthorized({
      intent: 'student_company',
      companyIdHint: 'fake-from-ui',
    });

    expect(mockResolveCoachContext).toHaveBeenCalledWith({
      intent: 'student_company',
      companyIdHint: 'fake-from-ui',
    });
    expect(out.coachContext.companyId).toBe('real-co');
    expect(out.scope).toEqual({ kind: 'student_academy', companyId: 'real-co' });
    expect(out.scopeInstruction).toContain('real-co');
  });

  it('propaga erro de contexto não autorizado', async () => {
    mockResolveCoachContext.mockRejectedValue(
      new CoachContextError('LICENSE_NOT_FOUND', 'sem licença'),
    );
    await expect(
      resolveAIContextAuthorized({ intent: 'student_company', companyIdHint: 'x' }),
    ).rejects.toBeInstanceOf(CoachContextError);
  });

  it('mapeia staff para scope UI limitado', () => {
    const scope = resolvedCoachContextToAIContextScope({
      ok: true,
      code: 'OK',
      userId: 's1',
      contextKind: 'staff_company',
      companyId: 'co',
      linkSource: 'company_membership',
      membershipRole: 'instructor',
      seatRole: null,
      linkStatus: 'active',
      legacyAcademySubscriptionId: null,
      permittedActions: ['coach.chat'],
    });
    expect(scope.kind).toBe('student_personal');
  });
});