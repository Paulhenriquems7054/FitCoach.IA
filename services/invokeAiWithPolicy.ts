/**
 * Fase IA-A.1 / IA-A.2.4 — ponto autorizado para chamadas Gemini no cliente.
 * Autoridade: RPC assert_student_ai_individual_access (consentimento + perfil + BYOK).
 */

import type { User } from '../types';
import { getSupabaseClient } from './supabaseService';
import {
  invokeAiProxy,
  type AiTextRequest,
  type AiTextResponse,
} from './aiGatewayService';
import { isEligibleStudentForIndividualAi } from './studentAiProfile';
import { recordStudentAiTechnicalRequest } from './studentAiTechnicalMetrics';
import { assertStudentAiIndividualAccessRpc } from './studentAiConsentService';
import {
  StudentAiPolicyError,
  STUDENT_AI_NOT_AUTHENTICATED,
  STUDENT_AI_NOT_STUDENT,
  STUDENT_AI_POLICY_UNAVAILABLE,
  STUDENT_AI_PROFILE_MISMATCH,
  studentAiPolicyUserMessage,
} from './studentAiPolicyErrors';
import { logger } from '../utils/logger';
import {
  isPlatformDeveloperAuthorized,
  isPlatformSuperAdminAuthorized,
} from './platformAuthorizationService';

export type StudentAiPolicyContext = {
  authUserId: string;
  profile: User;
  byokConfigured: boolean;
};

export type StudentAiEligibility = {
  allowed: boolean;
  code?: string;
  message?: string;
};

async function resolveAuthenticatedProfile(): Promise<{ authUserId: string; profile: User }> {
  const supabase = getSupabaseClient();
  const {
    data: { user: authUser },
    error: authError,
  } = await supabase.auth.getUser();

  if (authError || !authUser?.id) {
    throw new StudentAiPolicyError(STUDENT_AI_NOT_AUTHENTICATED, 'Não autenticado');
  }

  const { authService } = await import('./supabaseService');
  const profile = await authService.getCurrentUserProfile();

  if (!profile?.id) {
    throw new StudentAiPolicyError(
      STUDENT_AI_POLICY_UNAVAILABLE,
      'Perfil indisponível para validação de IA',
    );
  }

  if (profile.id !== authUser.id) {
    throw new StudentAiPolicyError(STUDENT_AI_PROFILE_MISMATCH, 'Perfil inconsistente');
  }

  return { authUserId: authUser.id, profile };
}

/**
 * Valida política fail-closed — backend RPC como autoridade.
 */
export async function assertStudentAiPolicyOrThrow(
  options?: { expectedUserId?: string },
): Promise<StudentAiPolicyContext> {
  const { authUserId, profile } = await resolveAuthenticatedProfile();

  if (options?.expectedUserId && options.expectedUserId !== authUserId) {
    throw new StudentAiPolicyError(
      STUDENT_AI_PROFILE_MISMATCH,
      'Usuário da solicitação não corresponde à sessão autenticada',
    );
  }

  const platformDeveloper = isPlatformDeveloperAuthorized(authUserId);
  const platformSuperAdmin = isPlatformSuperAdminAuthorized(authUserId);

  if (profile.role === 'developer') {
    throw new StudentAiPolicyError(
      STUDENT_AI_NOT_STUDENT,
      'Somente alunos podem utilizar a IA opcional',
    );
  }

  if (
    !isEligibleStudentForIndividualAi(profile, {
      platformDeveloper,
      platformSuperAdmin,
    })
  ) {
    throw new StudentAiPolicyError(
      STUDENT_AI_NOT_STUDENT,
      'Somente alunos podem utilizar a IA opcional',
    );
  }

  await assertStudentAiIndividualAccessRpc(true);

  return { authUserId, profile, byokConfigured: true };
}

export async function getStudentAiEligibility(): Promise<StudentAiEligibility> {
  try {
    await assertStudentAiPolicyOrThrow();
    return { allowed: true };
  } catch (error) {
    if (error instanceof StudentAiPolicyError) {
      return {
        allowed: false,
        code: error.code,
        message: studentAiPolicyUserMessage(error.code),
      };
    }
    logger.warn('Falha ao avaliar elegibilidade IA', 'invokeAiWithPolicy', error);
    return {
      allowed: false,
      code: STUDENT_AI_POLICY_UNAVAILABLE,
      message: 'Não foi possível validar o acesso à IA.',
    };
  }
}

/**
 * Encaminha ao gateway após política individual do aluno.
 * Não debita cotas de academia, personal ou B2C.
 */
export async function invokeAiWithPolicy(
  request: AiTextRequest,
  options?: { expectedUserId?: string },
): Promise<AiTextResponse> {
  const ctx = await assertStudentAiPolicyOrThrow(options);
  recordStudentAiTechnicalRequest(ctx.authUserId, request.feature);
  return invokeAiProxy(request);
}