import {
  getUserCompanyLinks,
  userHasCompanyAccess,
  listActiveStudentCompanies,
  canAccessCompanyAsStaff,
  isCompanySelectable,
} from '../userCompanyLinksService';

jest.mock('../supabaseService', () => ({
  getSupabaseClient: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { getSupabaseClient } from '../supabaseService';

describe('userCompanyLinksService', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('mapeia licenças e memberships da RPC', async () => {
    const rpc = jest.fn().mockResolvedValue({
      data: {
        ok: true,
        licenses: [{ company_id: 'c1', seat_role: 'student', status: 'active' }],
        memberships: [{ company_id: 'c2', role: 'personal_trainer', consumes_seat: false, status: 'active' }],
      },
      error: null,
    });
    (getSupabaseClient as jest.Mock).mockReturnValue({ rpc });

    const result = await getUserCompanyLinks();
    expect(result.ok).toBe(true);
    expect(result.links).toHaveLength(2);
    expect(rpc).toHaveBeenCalledWith('get_user_company_links');
  });

  it('userHasCompanyAccess verifica company_id', () => {
    const links = [
      { companyId: 'a', kind: 'student_license' as const, status: 'active' },
    ];
    expect(userHasCompanyAccess(links, 'a')).toBe(true);
    expect(userHasCompanyAccess(links, 'b')).toBe(false);
  });

  it('mantém duas academias ativas sem sobrescrever', () => {
    const links = [
      { companyId: 'A', kind: 'student_license' as const, status: 'active', seatRole: 'student' },
      { companyId: 'B', kind: 'student_license' as const, status: 'active', seatRole: 'student' },
    ];
    expect(listActiveStudentCompanies(links)).toEqual(['A', 'B']);
    expect(userHasCompanyAccess(links, 'A')).toBe(true);
    expect(userHasCompanyAccess(links, 'B')).toBe(true);
  });

  it('staff não consome vaga de aluno e é selecionável', () => {
    const links = [
      { companyId: 'G', kind: 'membership' as const, role: 'instructor', status: 'active' },
    ];
    expect(userHasCompanyAccess(links, 'G')).toBe(false);
    expect(canAccessCompanyAsStaff(links, 'G')).toBe(true);
    expect(isCompanySelectable(links, 'G')).toBe(true);
  });
});