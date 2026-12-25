/**
 * IA-A.2.4 — testes de hardening (mocks, sem Gemini/Hosted).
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

import { normalizeGeminiApiKeyInput, validateGeminiApiKeyStructural } from '../byokKeyStructural';
import { mapBackendAccessCodeToPolicyError } from '../studentAiAccessCodes';
import {
  optInStudentAiIndividual,
  optOutStudentAiIndividual,
  disableStudentAiIndividualFully,
} from '../studentAiConsentService';
import { clearStudentAiLocalUiState } from '../studentAiLocalUi';
import {
  enableStudentAiOptInSession,
  isStudentAiOptedInSession,
} from '../studentAiOptInSession';

describe('byokKeyStructural', () => {
  it('aceita formato AIza válido', () => {
    expect(
      validateGeminiApiKeyStructural('AIzaSyD' + 'a'.repeat(30)).valid,
    ).toBe(true);
  });
  it('rejeita chave curta', () => {
    expect(validateGeminiApiKeyStructural('AIza123').valid).toBe(false);
  });
  it('normaliza aspas e quebras de linha', () => {
    const raw = '  "AIzaSyD' + 'a'.repeat(30) + '"  ';
    const normalized = normalizeGeminiApiKeyInput(raw);
    expect(validateGeminiApiKeyStructural(normalized).valid).toBe(true);
  });
  it('extrai AIza de texto com rótulo', () => {
    const key = 'AIzaSyD' + 'b'.repeat(30);
    expect(validateGeminiApiKeyStructural(`API Key: ${key}`).valid).toBe(true);
  });
  it('aceita chave auth AQ. do AI Studio (2026+)', () => {
    const key = 'AQ.' + 'AbCdEfGhIj'.repeat(4);
    expect(validateGeminiApiKeyStructural(key).valid).toBe(true);
  });
});

describe('mapBackendAccessCodeToPolicyError', () => {
  it('mapeia opt-in', () => {
    expect(mapBackendAccessCodeToPolicyError('AI_OPT_IN_REQUIRED').code).toBe(
      'STUDENT_AI_NOT_OPTED_IN',
    );
  });
  it('mapeia perfil', () => {
    expect(mapBackendAccessCodeToPolicyError('STUDENT_PROFILE_REQUIRED').code).toBe(
      'STUDENT_AI_NOT_STUDENT',
    );
  });
});

describe('studentAiConsentService', () => {
  beforeEach(() => {
    mockRpc.mockReset();
    mockRevoke.mockReset();
    mockGetSession.mockResolvedValue({ data: { session: { user: { id: 'u1' } } } });
  });

  it('fetch consent com erro retorna knowledge unknown', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'x' } });
    const { fetchStudentAiConsentStatus } = await import('../studentAiConsentService');
    const s = await fetchStudentAiConsentStatus();
    expect(s.knowledge).toBe('unknown');
  });

  it('opt-in chama RPC com versão dos termos', async () => {
    mockRpc.mockResolvedValue({ data: { success: true, opted_in: true }, error: null });
    const out = await optInStudentAiIndividual('fitcoach-ia-individual-byok-v1');
    expect(out.success).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith('set_student_ai_individual_consent', {
      p_opted_in: true,
      p_terms_version: 'fitcoach-ia-individual-byok-v1',
    });
  });

  it('opt-out idempotente via RPC', async () => {
    mockRpc.mockResolvedValue({ data: { success: true, opted_in: false }, error: null });
    const out = await optOutStudentAiIndividual();
    expect(out.success).toBe(true);
    expect(mockRpc).toHaveBeenCalledWith('set_student_ai_individual_consent', {
      p_opted_in: false,
      p_terms_version: null,
    });
  });

  it('disableStudentAiIndividualFully revoga consent antes do BYOK', async () => {
    const order: string[] = [];
    mockRpc.mockImplementation(async (name: string) => {
      order.push(name);
      return { data: { success: true }, error: null };
    });
    mockRevoke.mockImplementation(async () => {
      order.push('revoke_edge');
    });
    const result = await disableStudentAiIndividualFully();
    expect(result.consentRevoked).toBe(true);
    expect(result.credentialRevoked).toBe(true);
    expect(order[0]).toBe('set_student_ai_individual_consent');
    expect(order[1]).toBe('revoke_edge');
  });

  it('falha BYOK mantém consent revogado', async () => {
    mockRpc.mockResolvedValue({ data: { success: true }, error: null });
    mockRevoke.mockRejectedValue(new Error('edge down'));
    const result = await disableStudentAiIndividualFully();
    expect(result.consentRevoked).toBe(true);
    expect(result.credentialRevoked).toBe(false);
    expect(result.credentialError).toBe(true);
  });
});

describe('logout / troca de usuário (UI local)', () => {
  it('limpa sessionStorage legado', () => {
    const id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
    enableStudentAiOptInSession(id);
    expect(isStudentAiOptedInSession(id)).toBe(true);
    clearStudentAiLocalUiState(id);
    expect(isStudentAiOptedInSession(id)).toBe(false);
  });
});