import {
  clearPendingAcademyJoinCode,
  getPendingAcademyJoinCode,
  setPendingAcademyJoinCode,
  shouldForceAcademyJoinAfterLogin,
} from '../../utils/pendingAcademyJoinCode';
import type { User } from '../../types';

function minimalUser(overrides: Partial<User> = {}): User {
  return {
    id: 'u1',
    username: 'test@example.com',
    email: 'test@example.com',
    nome: 'Test',
    ...overrides,
  } as User;
}

describe('pendingAcademyJoinCode', () => {
  beforeEach(() => {
    clearPendingAcademyJoinCode();
    sessionStorage.clear();
    localStorage.clear();
  });

  it('associa pendência ao e-mail e ignora para outro usuário', () => {
    setPendingAcademyJoinCode('ABC123', 'aluno@academia.com');
    expect(getPendingAcademyJoinCode('aluno@academia.com')).toBe('ABC123');
    expect(getPendingAcademyJoinCode('master@fitcoach.ia')).toBeNull();
  });

  it('remove pendência legada sem e-mail quando há usuário logado', () => {
    localStorage.setItem('fitcoach.pending_academy_join_code', 'OLD99');
    expect(getPendingAcademyJoinCode('oluaphms@gmail.com')).toBeNull();
    expect(localStorage.getItem('fitcoach.pending_academy_join_code')).toBeNull();
  });

  it('não força academy-join para super admin da plataforma', () => {
    setPendingAcademyJoinCode('XYZ', 'admin@fitcoach.ia');
    const user = minimalUser({ email: 'admin@fitcoach.ia' });
    expect(
      shouldForceAcademyJoinAfterLogin(user, {
        accountType: 'USER_B2C',
        redeemError: 'invalid_code',
        isPlatformSuperAdmin: true,
      }),
    ).toBe(false);
  });
});