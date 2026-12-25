import type { User } from '../../types';
import {
  collectWelcomeSurveyDoneFlagKeys,
  getWelcomeSurveyDoneFlagKey,
  isWelcomeSurveyCompleted,
  markWelcomeSurveyCompleted,
} from '../../utils/welcomeSurveyStorage';

function baseUser(overrides: Partial<User> = {}): User {
  return {
    nome: 'Aluno',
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

describe('welcomeSurveyStorage', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('detecta flag legada só com username (LoginPage antigo)', () => {
    const user = baseUser({ id: 'uuid-1', username: 'aluno1' });
    localStorage.setItem('nutriIA_enquete_v2_done_aluno1', 'true');
    expect(isWelcomeSurveyCompleted(user)).toBe(true);
  });

  it('grava flag canônica por id e replica chaves de compatibilidade', () => {
    const user = baseUser({ id: 'uuid-2', username: 'aluno2' });
    markWelcomeSurveyCompleted(user);
    expect(localStorage.getItem(getWelcomeSurveyDoneFlagKey(user))).toBe('true');
    expect(
      collectWelcomeSurveyDoneFlagKeys(user).every((k) => localStorage.getItem(k) === 'true'),
    ).toBe(true);
    expect(isWelcomeSurveyCompleted(user)).toBe(true);
  });
});