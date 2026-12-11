/** Fase IA-A.1 — erros de política de IA individual (aluno + BYOK). */

export const STUDENT_AI_NOT_AUTHENTICATED = 'STUDENT_AI_NOT_AUTHENTICATED';
export const STUDENT_AI_NOT_STUDENT = 'STUDENT_AI_NOT_STUDENT';
export const STUDENT_AI_NOT_OPTED_IN = 'STUDENT_AI_NOT_OPTED_IN';
export const STUDENT_AI_BYOK_REQUIRED = 'STUDENT_AI_BYOK_REQUIRED';
export const STUDENT_AI_PROFILE_MISMATCH = 'STUDENT_AI_PROFILE_MISMATCH';
export const STUDENT_AI_POLICY_UNAVAILABLE = 'STUDENT_AI_POLICY_UNAVAILABLE';
export const STUDENT_AI_ACCOUNT_ACCESS_BLOCKED = 'ACCOUNT_ACCESS_BLOCKED';

export class StudentAiPolicyError extends Error {
  code: string;

  constructor(code: string, message: string) {
    super(message);
    this.name = 'StudentAiPolicyError';
    this.code = code;
  }
}

export function isStudentAiPolicyError(error: unknown): error is StudentAiPolicyError {
  return error instanceof StudentAiPolicyError;
}

export function studentAiPolicyUserMessage(code: string): string {
  switch (code) {
    case STUDENT_AI_NOT_AUTHENTICATED:
      return 'Faça login para utilizar a IA.';
    case STUDENT_AI_NOT_STUDENT:
      return 'A IA opcional está disponível apenas para alunos. Treinos e demais recursos continuam normais.';
    case STUDENT_AI_NOT_OPTED_IN:
      return 'Ative o uso opcional da IA em Configurações → Minha IA e confirme que deseja utilizar sua chave Google.';
    case STUDENT_AI_BYOK_REQUIRED:
      return 'Cadastre sua chave pessoal do Google Gemini em Configurações → Minha IA. O uso pode gerar custos na sua conta Google.';
    case STUDENT_AI_ACCOUNT_ACCESS_BLOCKED:
      return 'Sua conta está com acesso bloqueado. A IA opcional não está disponível.';
    case STUDENT_AI_PROFILE_MISMATCH:
      return 'Contexto de usuário inconsistente. Recarregue a página.';
    default:
      return 'Não foi possível validar o acesso à IA. Tente novamente.';
  }
}