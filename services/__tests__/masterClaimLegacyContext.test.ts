import {
  blocksSecondCompanyOwnership,
  hasActiveProfessionalElsewhere,
  hasActiveStudentElsewhere,
  resolveGymIdAfterClaim,
  shouldPreserveLegacyGymPointers,
} from '../../utils/masterClaimLegacyContext';

describe('masterClaimLegacyContext (046.4)', () => {
  it('preserva gym_id quando aluno ativo em outra academia', () => {
    expect(
      shouldPreserveLegacyGymPointers({
        hasActiveStudentElsewhere: true,
        hasActiveProfessionalElsewhere: false,
        currentGymId: 'academy-a',
        claimedCompanyId: 'academy-b',
      }),
    ).toBe(true);

    expect(
      resolveGymIdAfterClaim({
        preserve: true,
        currentGymId: 'academy-a',
        claimedCompanyId: 'academy-b',
      }),
    ).toBe('academy-a');
  });

  it('preserva gym_id para personal trainer em academia + claim em outra', () => {
    expect(
      hasActiveProfessionalElsewhere({
        memberships: [
          { companyId: 'a', role: 'personal_trainer', status: 'active' },
        ],
        claimedCompanyId: 'b',
      }),
    ).toBe(true);

    expect(
      shouldPreserveLegacyGymPointers({
        hasActiveStudentElsewhere: false,
        hasActiveProfessionalElsewhere: true,
        currentGymId: 'a',
        claimedCompanyId: 'b',
      }),
    ).toBe(true);
  });

  it('preserva para tenant PT independente', () => {
    expect(
      hasActiveProfessionalElsewhere({
        memberships: [],
        claimedCompanyId: 'b',
        tenantRole: 'personal_trainer',
      }),
    ).toBe(true);
  });

  it('professor em múltiplas academias (membership instructor)', () => {
    expect(
      hasActiveStudentElsewhere({
        memberships: [
          { companyId: 'school-1', role: 'instructor', status: 'active' },
        ],
        licenses: [],
        claimedCompanyId: 'school-2',
      }),
    ).toBe(false);

    expect(
      hasActiveProfessionalElsewhere({
        memberships: [
          { companyId: 'school-1', role: 'instructor', status: 'active' },
        ],
        claimedCompanyId: 'school-2',
      }),
    ).toBe(true);
  });

  it('bloqueia segundo ownership real (owner_id outra empresa)', () => {
    expect(
      blocksSecondCompanyOwnership({
        ownedCompanyIds: ['c1'],
        claimedCompanyId: 'c2',
      }),
    ).toBe(true);

    expect(
      blocksSecondCompanyOwnership({
        ownedCompanyIds: ['c1'],
        claimedCompanyId: 'c1',
      }),
    ).toBe(false);
  });

  it('admin staff em outra academia não implica bloqueio de ownership no helper', () => {
    expect(
      hasActiveProfessionalElsewhere({
        memberships: [
          { companyId: 'a', role: 'admin', status: 'active' },
        ],
        claimedCompanyId: 'b',
      }),
    ).toBe(true);
  });

  it('atualiza gym_id quando não há vínculo a preservar', () => {
    expect(
      shouldPreserveLegacyGymPointers({
        hasActiveStudentElsewhere: false,
        hasActiveProfessionalElsewhere: false,
        currentGymId: 'academy-a',
        claimedCompanyId: 'academy-b',
      }),
    ).toBe(false);

    expect(
      resolveGymIdAfterClaim({
        preserve: false,
        currentGymId: 'academy-a',
        claimedCompanyId: 'academy-b',
      }),
    ).toBe('academy-b');
  });
});