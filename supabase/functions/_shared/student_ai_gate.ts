import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2';

export type StudentAiAccessPayload = {
  allowed: boolean;
  code?: string;
};

const HTTP_BY_CODE: Record<string, number> = {
  UNAUTHENTICATED: 401,
  STUDENT_PROFILE_REQUIRED: 403,
  ACCOUNT_ACCESS_BLOCKED: 403,
  AI_OPT_IN_REQUIRED: 403,
  AI_OPT_IN_REVOKED: 403,
  BYOK_NOT_CONFIGURED: 403,
  TERMS_VERSION_REQUIRED: 400,
};

export async function assertStudentAiIndividualAccess(
  supabaseAuth: SupabaseClient,
  options?: { requireByok?: boolean },
): Promise<StudentAiAccessPayload> {
  const requireByok = options?.requireByok !== false;
  const { data, error } = await supabaseAuth.rpc('assert_student_ai_individual_access', {
    p_require_byok: requireByok,
  });

  if (error) {
    return { allowed: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }

  const payload = data as StudentAiAccessPayload | null;
  if (!payload || typeof payload.allowed !== 'boolean') {
    return { allowed: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }
  return payload;
}

/** Perfil aluno elegível — sem consentimento nem BYOK (status / validate estrutural). */
export async function assertStudentAiProfileOnly(
  supabaseAuth: SupabaseClient,
): Promise<StudentAiAccessPayload> {
  const { data, error } = await supabaseAuth.rpc('assert_student_ai_individual_profile_only');

  if (error) {
    return { allowed: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }

  const payload = data as StudentAiAccessPayload | null;
  if (!payload || typeof payload.allowed !== 'boolean') {
    return { allowed: false, code: 'AI_AUTHORIZATION_UNAVAILABLE' };
  }
  return payload;
}

export function studentAiAccessHttpStatus(code: string | undefined): number {
  if (!code) return 503;
  return HTTP_BY_CODE[code] ?? (code === 'AI_AUTHORIZATION_UNAVAILABLE' ? 503 : 403);
}

export function studentAiAccessPublicCode(code: string | undefined): string {
  return code ?? 'AI_AUTHORIZATION_UNAVAILABLE';
}