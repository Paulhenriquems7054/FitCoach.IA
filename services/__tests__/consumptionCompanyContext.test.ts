const mockGetLinks = jest.fn();

jest.mock('../userCompanyLinksService', () => ({
  getUserCompanyLinks: (...args: unknown[]) => mockGetLinks(...args),
  listActiveStudentCompanies: (links: Array<{ companyId: string; kind: string; status: string; seatRole?: string }>) =>
    links
      .filter(
        (l) =>
          l.kind === 'student_license' &&
          l.status === 'active' &&
          (!l.seatRole || l.seatRole === 'student'),
      )
      .map((l) => l.companyId),
  userHasCompanyAccess: (
    links: Array<{ companyId: string; kind: string; status: string; seatRole?: string }>,
    companyId: string,
  ) =>
    links.some(
      (l) =>
        l.companyId === companyId &&
        l.kind === 'student_license' &&
        l.status === 'active' &&
        (!l.seatRole || l.seatRole === 'student'),
    ),
}));

import {
  resolveValidatedStudentCompanyId,
  ACTIVE_COMPANY_STORAGE_KEY,
  clearActiveCompanySession,
} from '../consumptionCompanyContext';

describe('consumptionCompanyContext', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    sessionStorage.clear();
  });

  it('prefere tenant armazenado quando há licença ativa', async () => {
    mockGetLinks.mockResolvedValue({
      ok: true,
      links: [
        {
          companyId: 'A',
          kind: 'student_license',
          status: 'active',
          seatRole: 'student',
        },
        {
          companyId: 'B',
          kind: 'student_license',
          status: 'active',
          seatRole: 'student',
        },
      ],
    });
    sessionStorage.setItem(ACTIVE_COMPANY_STORAGE_KEY, 'B');

    const id = await resolveValidatedStudentCompanyId();
    expect(id).toBe('B');
  });

  it('rejeita stored inválido e usa primeira licença', async () => {
    mockGetLinks.mockResolvedValue({
      ok: true,
      links: [
        {
          companyId: 'A',
          kind: 'student_license',
          status: 'active',
          seatRole: 'student',
        },
      ],
    });
    sessionStorage.setItem(ACTIVE_COMPANY_STORAGE_KEY, 'X');

    const id = await resolveValidatedStudentCompanyId();
    expect(id).toBe('A');
  });

  it('clearActiveCompanySession remove storage', () => {
    sessionStorage.setItem(ACTIVE_COMPANY_STORAGE_KEY, 'A');
    clearActiveCompanySession();
    expect(sessionStorage.getItem(ACTIVE_COMPANY_STORAGE_KEY)).toBeNull();
  });
});