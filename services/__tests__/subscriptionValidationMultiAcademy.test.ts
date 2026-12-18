const mockSingle = jest.fn();
const mockRpcLinks = jest.fn();
const mockFrom = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    from: mockFrom,
    auth: { getUser: jest.fn().mockResolvedValue({ data: { user: { id: 'u1' } } }) },
    rpc: mockRpcLinks,
  }),
}));

jest.mock('../../utils/logger', () => ({
  logger: { warn: jest.fn(), error: jest.fn(), info: jest.fn() },
}));

describe('validateUserAccess — multiacademia', () => {
  beforeEach(() => {
    jest.resetModules();
    mockFrom.mockReset();
    mockSingle.mockReset();
    mockRpcLinks.mockReset();
  });

  it('valida licença ativa em company via RPC links antes de gym_id', async () => {
    mockRpcLinks.mockImplementation((fn: string) => {
      if (fn === 'check_company_operational_access') {
        return Promise.resolve({
          data: { ok: true, allowed: true, code: 'operational_ok' },
          error: null,
        });
      }
      return Promise.resolve({ data: null, error: null });
    });

    mockFrom.mockImplementation((table: string) => {
      if (table === 'users') {
        return {
          select: jest.fn().mockReturnThis(),
          eq: jest.fn().mockReturnThis(),
          single: jest.fn().mockResolvedValue({
            data: {
              gym_id: 'legacy-gym',
              subscription_status: 'inactive',
              expiry_date: null,
              access_blocked: false,
            },
            error: null,
          }),
        };
      }
      if (table === 'companies') {
        return {
          select: jest.fn().mockReturnThis(),
          eq: jest.fn().mockReturnThis(),
          single: jest.fn().mockResolvedValue({
            data: { id: 'company-a', status: 'active', payment_status: 'paid' },
            error: null,
          }),
        };
      }
      return { select: jest.fn() };
    });

    jest.doMock('../userCompanyLinksService', () => ({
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
      userHasCompanyAccess: jest.fn(),
      canAccessCompanyAsStaff: jest.fn(),
    }));

    const { validateUserAccess } = await import('../subscriptionValidationMiddleware');
    const result = await validateUserAccess('u1');
    expect(result.hasAccess).toBe(true);
  });
});