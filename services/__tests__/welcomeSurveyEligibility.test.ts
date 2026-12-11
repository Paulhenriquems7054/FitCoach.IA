import type { User } from '../../types';
import { shouldPromptWelcomeSurvey } from '../../utils/welcomeSurveyEligibility';

function baseUser(overrides: Partial<User> = {}): User {
  return {
    nome: 'Test',
    idade: 20,
    genero: 'Masculino',
    peso: 70,
    altura: 170,
    objetivo: 'perder peso',
    points: 0,
    disciplineScore: 0,
    completedChallengeIds: [],
    isAnonymized: false,
    weightHistory: [],
    role: 'user',
    subscription: 'free',
    ...overrides,
  };
}

describe('shouldPromptWelcomeSurvey', () => {
  it('super admin (RPC) não vê enquete mesmo com gym_role student no seed', () => {
    const u = baseUser({ username: 'admin123', gymRole: 'student' });
    expect(
      shouldPromptWelcomeSurvey(u, { isPlatformSuperAdmin: true }),
    ).toBe(false);
  });

  it('aluno academia com gym_id vê enquete', () => {
    const u = baseUser({
      gymRole: 'student',
      gymId: 'company-uuid',
      academyId: 'company-uuid',
      tenantRole: 'student',
    });
    expect(shouldPromptWelcomeSurvey(u)).toBe(true);
  });

  it('gym_role student sem vínculo (perfil técnico) não vê enquete', () => {
    const u = baseUser({ gymRole: 'student' });
    expect(shouldPromptWelcomeSurvey(u)).toBe(false);
  });

  it('B2C puro vê enquete', () => {
    const u = baseUser({ role: 'user' });
    expect(shouldPromptWelcomeSurvey(u)).toBe(true);
  });

  it('admin academia não vê enquete', () => {
    const u = baseUser({ gymRole: 'admin', gymId: 'x' });
    expect(shouldPromptWelcomeSurvey(u)).toBe(false);
  });

  it('e-mail administrativo pendente de claim não vê enquete', () => {
    const u = baseUser({ email: 'paulhenriquems7054@gmail.com' });
    expect(
      shouldPromptWelcomeSurvey(u, { pendingCompanyAdminClaim: true }),
    ).toBe(false);
  });
});