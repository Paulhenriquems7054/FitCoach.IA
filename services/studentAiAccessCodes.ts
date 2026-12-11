/**
 * Códigos estáveis de autorização IA individual (alinhados à RPC assert_student_ai_individual_access).
 */

import {
  STUDENT_AI_BYOK_REQUIRED,
  STUDENT_AI_NOT_AUTHENTICATED,
  STUDENT_AI_NOT_OPTED_IN,
  STUDENT_AI_NOT_STUDENT,
  STUDENT_AI_POLICY_UNAVAILABLE,
  STUDENT_AI_ACCOUNT_ACCESS_BLOCKED,
  StudentAiPolicyError,
} from './studentAiPolicyErrors';

export const AI_ACCOUNT_ACCESS_BLOCKED = STUDENT_AI_ACCOUNT_ACCESS_BLOCKED;
export const AI_AUTHORIZATION_UNAVAILABLE = 'AI_AUTHORIZATION_UNAVAILABLE';
export const AI_OPT_IN_REQUIRED = 'AI_OPT_IN_REQUIRED';
export const STUDENT_PROFILE_REQUIRED = 'STUDENT_PROFILE_REQUIRED';
export const UNAUTHENTICATED = 'UNAUTHENTICATED';

export function mapBackendAccessCodeToPolicyError(code: string | undefined): StudentAiPolicyError {
  switch (code) {
    case UNAUTHENTICATED:
      return new StudentAiPolicyError(STUDENT_AI_NOT_AUTHENTICATED, 'Não autenticado');
    case STUDENT_PROFILE_REQUIRED:
    case 'PLATFORM_ROLE_FORBIDDEN':
      return new StudentAiPolicyError(STUDENT_AI_NOT_STUDENT, 'Perfil não elegível para IA individual');
    case AI_ACCOUNT_ACCESS_BLOCKED:
      return new StudentAiPolicyError(
        STUDENT_AI_ACCOUNT_ACCESS_BLOCKED,
        'Sua conta está com acesso bloqueado. A IA opcional não está disponível.',
      );
    case AI_OPT_IN_REQUIRED:
    case 'AI_OPT_IN_REVOKED':
      return new StudentAiPolicyError(STUDENT_AI_NOT_OPTED_IN, 'Adesão à IA não confirmada');
    case 'BYOK_NOT_CONFIGURED':
      return new StudentAiPolicyError(STUDENT_AI_BYOK_REQUIRED, 'Chave Gemini individual não configurada');
    case AI_AUTHORIZATION_UNAVAILABLE:
    default:
      return new StudentAiPolicyError(
        STUDENT_AI_POLICY_UNAVAILABLE,
        'Não foi possível validar o acesso à IA',
      );
  }
}