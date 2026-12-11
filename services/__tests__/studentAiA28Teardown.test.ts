/**
 * IA-A.2.8 — encerramento pelo titular (mocks, sem Hosted/Gemini).
 */

const mockRpc = jest.fn();
const mockRevoke = jest.fn();
const mockGetSession = jest.fn();

jest.mock('../supabaseService', () => ({
  getSupabaseClient: () => ({
    auth: { getSession: mockGetSession },
    rpc: (...args: unknown[]) => mockRpc(...args),
  }),
}));

jest.mock('../byokCredentialService', () => ({
  revokeByokCredential: () => mockRevoke(),
}));

jest.mock('../../utils/logger', () => ({
  logger: { error: jest.fn(), warn: jest.fn(), info: jest.fn(), debug: jest.fn() },
}));

import * as fs from 'fs';
import * as path from 'path';
import {
  disableStudentAiIndividualFully,
  fetchStudentAiConsentStatus,
  optOutStudentAiIndividual,
  revokeByokCredentialOnly,
} from '../studentAiConsentService';

describe('migration 052 — opt-out sem gate de aluno', () => {
  const sqlPath = path.join(
    process.cwd(),
    'supabase',
    'migrations',
    '052_ia_a28_owner_teardown_consent_optout.sql',
  );

  it('opt-in mantém gate; opt-out só após ramo p_opted_in', () => {
    const sql = fs.readFileSync(sqlPath, 'utf8');
    const optInBlock = sql.match(/IF p_opted_in IS TRUE THEN[\s\S]*?END IF;\s*\n\s*-- Opt-out/)?.[0];
    expect(optInBlock).toBeDefined();
    expect(optInBlock).toContain('_student_ai_individual_profile_gate');
    expect(sql).toMatch(
      /-- Opt-out[\s\S]*INSERT INTO public\.student_ai_individual_consent/,
    );
    const afterOptOut = sql.slice(sql.indexOf('-- Opt-out'));
    expect(afterOptOut).not.toContain('_student_ai_individual_profile_gate');
  });
});

describe('fetchStudentAiConsentStatus — knowledge', () => {
  beforeEach(() => {
    mockGetSession.mockResolvedValue({ data: { session: { user: { id: 'u1' } } } });
    mockRpc.mockReset();
  });

  it('erro RPC → knowledge unknown (não opt-out confirmado)', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'down' } });
    const s = await fetchStudentAiConsentStatus();
    expect(s.knowledge).toBe('unknown');
    expect(s.opted_in).toBe(false);
  });

  it('sucesso → knowledge known', async () => {
    mockRpc.mockResolvedValue({
      data: { opted_in: true, terms_version: 'v1' },
      error: null,
    });
    const s = await fetchStudentAiConsentStatus();
    expect(s.knowledge).toBe('known');
    expect(s.opted_in).toBe(true);
  });
});

describe('opt-out e teardown — titular', () => {
  beforeEach(() => {
    mockRpc.mockReset();
    mockRevoke.mockReset();
    mockGetSession.mockResolvedValue({ data: { session: { user: { id: 'u1' } } } });
  });

  it('opt-out chama RPC com p_opted_in false', async () => {
    mockRpc.mockResolvedValue({ data: { success: true, opted_in: false }, error: null });
    const out = await optOutStudentAiIndividual();
    expect(out.success).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith('set_student_ai_individual_consent', {
      p_opted_in: false,
      p_terms_version: null,
    });
  });

  it('disableStudentAiIndividualFully — consent antes do revoke', async () => {
    const order: string[] = [];
    mockRpc.mockImplementation(async (name: string) => {
      order.push(name);
      return { data: { success: true }, error: null };
    });
    mockRevoke.mockImplementation(async () => {
      order.push('revoke_edge');
    });
    const r = await disableStudentAiIndividualFully();
    expect(r.consentRevoked).toBe(true);
    expect(r.credentialRevoked).toBe(true);
    expect(order[0]).toBe('set_student_ai_individual_consent');
    expect(order[1]).toBe('revoke_edge');
  });

  it('falha revoke após opt-out — consent permanece revogado', async () => {
    mockRpc.mockResolvedValue({ data: { success: true }, error: null });
    mockRevoke.mockRejectedValue(new Error('edge'));
    const r = await disableStudentAiIndividualFully();
    expect(r.consentRevoked).toBe(true);
    expect(r.credentialRevoked).toBe(false);
    expect(r.credentialError).toBe(true);
  });

  it('revoke isolado idempotente via serviço', async () => {
    mockRevoke.mockResolvedValue(undefined);
    const a = await revokeByokCredentialOnly();
    const b = await revokeByokCredentialOnly();
    expect(a.success).toBe(true);
    expect(b.success).toBe(true);
    expect(mockRevoke).toHaveBeenCalledTimes(2);
  });

  it('opt-out concorrente — ambas idempotentes no mock', async () => {
    mockRpc.mockResolvedValue({ data: { success: true, opted_in: false }, error: null });
    const [a, b] = await Promise.all([
      optOutStudentAiIndividual(),
      optOutStudentAiIndividual(),
    ]);
    expect(a.success && b.success).toBe(true);
    expect(mockRpc).toHaveBeenCalledTimes(2);
  });
});

describe('ai-byok-credential — revoke sem profile gate (inspeção estática)', () => {
  it('revoke não chama assertStudentAiProfileOnly', () => {
    const src = fs.readFileSync(
      path.join(process.cwd(), 'supabase', 'functions', 'ai-byok-credential', 'index.ts'),
      'utf8',
    );
    const revokeBlock = src.match(/if \(action === 'revoke'\)[\s\S]*?if \(action === 'upsert'/)?.[0];
    expect(revokeBlock).toBeDefined();
    expect(revokeBlock).not.toContain('assertStudentAiProfileOnly');
    expect(revokeBlock).toContain('revokeUserCredential');
  });
});