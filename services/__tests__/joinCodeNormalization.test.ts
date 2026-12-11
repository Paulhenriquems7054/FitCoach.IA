import {
  JOIN_CODE_MAX_LENGTH,
  JOIN_CODE_MIN_LENGTH,
  buildJoinCodeCandidates,
  isJoinCodeLengthValid,
  normalizeAcademyNameToJoinBase,
} from '../../utils/joinCodeNormalization';

describe('joinCodeNormalization', () => {
  it('normaliza exemplos da Fase 045 (nome completo)', () => {
    expect(normalizeAcademyNameToJoinBase('Academia X')).toBe('ACADEMIAX');
    expect(normalizeAcademyNameToJoinBase('Corpo Ativo')).toBe('CORPOATIVO');
    expect(normalizeAcademyNameToJoinBase('Academia São Lucas')).toBe('ACADEMIASAOLUCAS');
    expect(normalizeAcademyNameToJoinBase('Power Gym')).toBe('POWERGYM');
    expect(normalizeAcademyNameToJoinBase('Fitness Premium')).toBe('FITNESSPREMIUM');
  });

  it('remove pontuação e mantém maiúsculas', () => {
    expect(normalizeAcademyNameToJoinBase('  academia   x!@#  ')).toBe('ACADEMIAX');
  });

  it('nome vazio retorna string vazia', () => {
    expect(normalizeAcademyNameToJoinBase('')).toBe('');
    expect(normalizeAcademyNameToJoinBase('   ')).toBe('');
  });

  it('complementa com zero até o mínimo', () => {
    expect(normalizeAcademyNameToJoinBase('Gym')).toBe('GYM000');
    expect(normalizeAcademyNameToJoinBase('Gym').length).toBe(JOIN_CODE_MIN_LENGTH);
  });

  it('trunca nomes muito longos', () => {
    const long = 'A'.repeat(50);
    expect(normalizeAcademyNameToJoinBase(long).length).toBe(JOIN_CODE_MAX_LENGTH);
  });

  it('isJoinCodeLengthValid respeita limites', () => {
    expect(isJoinCodeLengthValid('ACADEMIAX')).toBe(true);
    expect(isJoinCodeLengthValid('GYM')).toBe(false);
    expect(isJoinCodeLengthValid('A'.repeat(33))).toBe(false);
  });

  it('buildJoinCodeCandidates gera sufixos numéricos', () => {
    const c = buildJoinCodeCandidates('ACADEMIAX', 4);
    expect(c).toEqual(['ACADEMIAX', 'ACADEMIAX2', 'ACADEMIAX3', 'ACADEMIAX4']);
  });
});