/**
 * Consentimento persistente IA individual — fonte de verdade no Postgres (RPC 050/052).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { STUDENT_AI_INDIVIDUAL_TERMS_VERSION } from './studentAiConsentConstants';

export type StudentAiConsentKnowledge = 'known' | 'unknown';

export type StudentAiConsentStatus = {
  /** false = opt-out confirmado ou nunca aderiu; true = adesão ativa no servidor */
  opted_in: boolean;
  terms_version?: string | null;
  opted_in_at?: string | null;
  opted_out_at?: string | null;
  updated_at?: string | null;
  /** unknown = falha ao consultar; não confundir com opt-out */
  knowledge: StudentAiConsentKnowledge;
};

export type StudentAiProfileGateStatus = {
  allowed: boolean;
  code?: string;
  knowledge: StudentAiConsentKnowledge;
};

/** Perfil no servidor (sem consentimento/BYOK) — espelha gate SQL pós-060. */
export async function fetchStudentAiProfileGateStatus(): Promise<StudentAiProfileGateStatus> {
  const supabase = getSupabaseClient();
  const { data: session } = await supabase.auth.getSession();
  if (!session.session) {
    return { allowed: false, code: 'UNAUTHENTICATED', knowledge: 'known' };
  }

  const { data, error } = await supabase.rpc('assert_student_ai_individual_profile_only');
  if (error) {
    logger.warn('Falha ao obter perfil IA no servidor', 'studentAiConsentService', error);
    return { allowed: false, knowledge: 'unknown' };
  }
  const payload = data as { allowed?: boolean; code?: string } | null;
  if (!payload || typeof payload !== 'object') {
    return { allowed: false, knowledge: 'unknown' };
  }
  return {
    allowed: payload.allowed === true,
    code: payload.code,
    knowledge: 'known',
  };
}

export async function fetchStudentAiConsentStatus(): Promise<StudentAiConsentStatus> {
  const supabase = getSupabaseClient();
  const { data: session } = await supabase.auth.getSession();
  if (!session.session) {
    return { opted_in: false, knowledge: 'known' };
  }

  const { data, error } = await supabase.rpc('get_student_ai_individual_consent_status');
  if (error) {
    logger.warn('Falha ao obter consentimento IA', 'studentAiConsentService', error);
    return { opted_in: false, knowledge: 'unknown' };
  }
  const payload = data as Omit<StudentAiConsentStatus, 'knowledge'> | null;
  if (!payload || typeof payload !== 'object') {
    return { opted_in: false, knowledge: 'unknown' };
  }
  return {
    opted_in: Boolean(payload.opted_in),
    terms_version: payload.terms_version,
    opted_in_at: payload.opted_in_at,
    opted_out_at: payload.opted_out_at,
    updated_at: payload.updated_at,
    knowledge: 'known',
  };
}

export async function prepareStudentAiByokProfile(): Promise<{
  allowed: boolean;
  code?: string;
  synced?: boolean;
  knowledge: StudentAiConsentKnowledge;
}> {
  const supabase = getSupabaseClient();
  const { data: session } = await supabase.auth.getSession();
  if (!session.session) {
    return { allowed: false, code: 'UNAUTHENTICATED', knowledge: 'known' };
  }

  const { data, error } = await supabase.rpc('prepare_student_ai_byok_profile');
  if (error) {
    const missing =
      error.code === 'PGRST202' ||
      /prepare_student_ai_byok_profile|Could not find the function/i.test(error.message ?? '');
    if (missing) {
      const fallback = await fetchStudentAiProfileGateStatus();
      return { ...fallback, synced: false };
    }
    logger.warn('Falha ao preparar perfil BYOK', 'studentAiConsentService', error);
    return { allowed: false, knowledge: 'unknown' };
  }
  const payload = data as {
    allowed?: boolean;
    code?: string;
    synced?: boolean;
  } | null;
  if (!payload || typeof payload !== 'object') {
    return { allowed: false, knowledge: 'unknown' };
  }
  return {
    allowed: payload.allowed === true,
    code: payload.code,
    synced: payload.synced,
    knowledge: 'known',
  };
}

export async function optInStudentAiIndividual(
  termsVersion: string = STUDENT_AI_INDIVIDUAL_TERMS_VERSION,
): Promise<{ success: boolean; code?: string }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('set_student_ai_individual_consent', {
    p_opted_in: true,
    p_terms_version: termsVersion,
  });
  if (error) {
    logger.error('Falha ao registrar adesão IA', 'studentAiConsentService', error);
    return { success: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }
  const payload = data as { success?: boolean; code?: string };
  return { success: payload?.success === true, code: payload?.code };
}

export async function optOutStudentAiIndividual(): Promise<{ success: boolean; code?: string }> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('set_student_ai_individual_consent', {
    p_opted_in: false,
    p_terms_version: null,
  });
  if (error) {
    logger.error('Falha ao revogar consentimento IA', 'studentAiConsentService', error);
    return { success: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }
  const payload = data as { success?: boolean; code?: string };
  return { success: payload?.success === true, code: payload?.code };
}

/**
 * Revoga somente a credencial BYOK (sem alterar consentimento).
 * Idempotente; titular via JWT na Edge.
 */
export async function revokeByokCredentialOnly(): Promise<{ success: boolean }> {
  try {
    const { revokeByokCredential } = await import('./byokCredentialService');
    await revokeByokCredential();
    return { success: true };
  } catch (e) {
    logger.warn('Revogação BYOK isolada falhou', 'studentAiConsentService', e);
    return { success: false };
  }
}

/**
 * Desativação segura: consentimento primeiro (bloqueia novas chamadas), depois BYOK.
 */
export async function disableStudentAiIndividualFully(): Promise<{
  consentRevoked: boolean;
  credentialRevoked: boolean;
  credentialError?: boolean;
}> {
  const consent = await optOutStudentAiIndividual();
  const consentRevoked = consent.success;

  try {
    const { revokeByokCredential } = await import('./byokCredentialService');
    await revokeByokCredential();
    return { consentRevoked, credentialRevoked: true };
  } catch (e) {
    logger.warn('BYOK revoke após opt-out falhou', 'studentAiConsentService', e);
    return { consentRevoked, credentialRevoked: false, credentialError: true };
  }
}

export async function assertStudentAiIndividualAccessRpc(requireByok = true): Promise<void> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('assert_student_ai_individual_access', {
    p_require_byok: requireByok,
  });
  if (error) {
    const { mapBackendAccessCodeToPolicyError } = await import('./studentAiAccessCodes');
    throw mapBackendAccessCodeToPolicyError('AI_AUTHORIZATION_UNAVAILABLE');
  }
  const payload = data as { allowed?: boolean; code?: string };
  if (!payload?.allowed) {
    const { mapBackendAccessCodeToPolicyError } = await import('./studentAiAccessCodes');
    throw mapBackendAccessCodeToPolicyError(payload.code);
  }
}