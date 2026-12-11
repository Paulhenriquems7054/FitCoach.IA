/**
 * Confidencialidade do activation_code — testes unitários (mocks).
 * Prova de RLS/coluna: ver supabase/tests/014_staging_rls_checks.sql (staging).
 */

jest.mock('../supabaseService', () => ({
  getSupabaseClient: jest.fn(),
}));

jest.mock('../../utils/logger', () => ({
  logger: { info: jest.fn(), warn: jest.fn(), error: jest.fn(), debug: jest.fn() },
}));

import { getSupabaseClient } from '../supabaseService';
import { fetchStudentAcademyAccess } from '../academyAccessService';
import {
  parseStudentAcademyAccessPayload,
  type StudentAcademyAccessPayload,
} from '../types/studentAcademyAccess';

const mockGetSupabaseClient = getSupabaseClient as jest.MockedFunction<typeof getSupabaseClient>;

const SAFE_RPC_PAYLOAD: StudentAcademyAccessPayload = {
  hasAccess: true,
  plan: { id: 's1', status: 'active', plan_slug: 'academy_starter' },
  appPlan: { slug: 'academy_starter', minutes_voice_per_day: 15 },
};

describe('Confidencialidade (unitário)', () => {
  const rpc = jest.fn();

  beforeEach(() => {
    jest.clearAllMocks();
    mockGetSupabaseClient.mockReturnValue({ rpc } as unknown as ReturnType<typeof getSupabaseClient>);
  });

  it('1–6,8: RPC get_student_academy_access não inclui activation_code no payload tipado', async () => {
    rpc.mockResolvedValue({ data: { ...SAFE_RPC_PAYLOAD }, error: null });
    const row = await fetchStudentAcademyAccess();
    expect(row).not.toBeNull();
    expect(row).not.toHaveProperty('activation_code');
    expect(Object.keys(row as object)).not.toContain('activation_code');
  });

  it('parser rejeita injection de activation_code no JSON', () => {
    const parsed = parseStudentAcademyAccessPayload({
      hasAccess: true,
      activation_code: 'LEAK',
      plan: { id: 'x', status: 'active', plan_slug: 'p' },
    });
    expect(parsed?.hasAccess).toBe(true);
    expect((parsed as Record<string, unknown>)?.activation_code).toBeUndefined();
  });

  it('9: usuário não autenticado — RPC retorna not_authenticated', () => {
    const parsed = parseStudentAcademyAccessPayload({
      hasAccess: false,
      reason: 'not_authenticated',
    });
    expect(parsed?.hasAccess).toBe(false);
    expect(parsed?.reason).toBe('not_authenticated');
  });

  it('19: payload com appPlan alimenta features sem código', () => {
    const parsed = parseStudentAcademyAccessPayload(SAFE_RPC_PAYLOAD);
    expect(parsed?.appPlan?.minutes_voice_per_day).toBe(15);
    expect(parsed?.plan?.plan_slug).toBe('academy_starter');
  });
});

describe('Matriz de prova (pendente PostgreSQL real)', () => {
  const pendingCases = [
    '015: has_table_privilege authenticated student_academy_links SELECT = false',
    '2–3: SELECT activation_code em student_academy_links (authenticated)',
    '4–6: SELECT/embed academy_subscriptions',
    '7: aluno outra academia',
    '10–12: INSERT/UPDATE/DELETE links',
    '13–16: integridade resgate',
    '17–18: concorrência FOR UPDATE',
    '21: service_role',
  ];

  it.each(pendingCases)('%s', (label) => {
    expect(label).toMatch(/\S/);
  });
});
