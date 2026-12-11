jest.mock('../supabaseService', () => ({
  getSupabaseClient: jest.fn(),
}));

jest.mock('../academyAccessService', () => ({
  fetchStudentAcademyAccess: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { getSupabaseClient } from '../supabaseService';
import { fetchStudentAcademyAccess } from '../academyAccessService';
import { checkUserAccess } from '../subscriptionService';

const mockGetSupabaseClient = getSupabaseClient as jest.MockedFunction<typeof getSupabaseClient>;
const mockFetchAcademy = fetchStudentAcademyAccess as jest.MockedFunction<
  typeof fetchStudentAcademyAccess
>;

describe('checkUserAccess — academia via RPC 014', () => {
  const from = jest.fn();
  const getUser = jest.fn();

  beforeEach(() => {
    jest.clearAllMocks();
    mockGetSupabaseClient.mockReturnValue({
      from,
      auth: { getUser },
    } as unknown as ReturnType<typeof getSupabaseClient>);
    from.mockImplementation((table: string) => {
      const chain = {
        select: jest.fn().mockReturnThis(),
        eq: jest.fn().mockReturnThis(),
        single: jest.fn().mockResolvedValue({ data: null, error: { code: 'PGRST116' } }),
      };
      if (table === 'user_subscriptions') {
        return chain;
      }
      return chain;
    });
  });

  it('concede acesso quando RPC retorna hasAccess e plano ativo', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'u1' } }, error: null });
    mockFetchAcademy.mockResolvedValue({
      hasAccess: true,
      plan: { id: 'sub-1', status: 'active', plan_slug: 'academy_starter' },
      appPlan: { slug: 'academy_starter', minutes_voice_per_day: 20 },
    });

    const result = await checkUserAccess('u1', 'a@test.com');

    expect(result.hasAccess).toBe(true);
    expect(result.source).toBe('academy');
    expect(result.features.voiceMinutesDaily).toBe(20);
    expect(mockFetchAcademy).toHaveBeenCalled();
    expect(from).not.toHaveBeenCalledWith('student_academy_links');
  });

  it('nega acesso se assinatura academia inativa na RPC', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'u1' } }, error: null });
    mockFetchAcademy.mockResolvedValue({
      hasAccess: false,
      academySubscriptionId: 'sub-1',
      subscriptionStatus: 'canceled',
    });

    const result = await checkUserAccess('u1', 'a@test.com');

    expect(result.hasAccess).toBe(false);
    expect(result.source).toBe(null);
  });

  it('não chama RPC academia se userId diferente do JWT', async () => {
    getUser.mockResolvedValue({ data: { user: { id: 'other' } }, error: null });

    const result = await checkUserAccess('u1', 'a@test.com');

    expect(mockFetchAcademy).not.toHaveBeenCalled();
    expect(result.hasAccess).toBe(false);
  });
});
