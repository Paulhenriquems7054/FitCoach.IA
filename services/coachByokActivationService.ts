/**
 * Ativação guiada BYOK — teste de conexão real via política existente (sem histórico de chat).
 */

import {
  ByokError,
  AI_RATE_LIMIT,
  BYOK_INVALID_KEY,
  BYOK_NOT_CONFIGURED,
} from './byokErrors';
import type { ByokCredentialStatus } from './byokCredentialService';
import {
  isStudentAiPolicyError,
  StudentAiPolicyError,
  studentAiPolicyUserMessage,
  STUDENT_AI_BYOK_REQUIRED,
  STUDENT_AI_NOT_OPTED_IN,
  STUDENT_AI_NOT_STUDENT,
} from './studentAiPolicyErrors';

export const BYOK_CONNECTION_TEST_FEATURE = 'byok_connection_test';
export const BYOK_CONNECTION_TEST_PROMPT = 'Responda com uma única palavra: OK';
export const DEFAULT_BYOK_ACTIVATION_MODEL = 'gemini-1.5-flash';

export type ConnectionTestStatus =
  | 'success'
  | 'invalid_key'
  | 'rate_limit'
  | 'unavailable'
  | 'configuration'
  | 'unknown';

export type ConnectionTestResult =
  | { ok: true }
  | { ok: false; status: ConnectionTestStatus; message: string };

export type CoachByokWizardStep = 1 | 2 | 3;

/** Identificador seguro da credencial ativa (sem chave em claro). */
export function buildByokCredentialFingerprint(status: ByokCredentialStatus): string {
  if (!status.configured) return 'none';
  return [
    status.provider ?? 'gemini',
    status.credential_hint ?? '',
    status.last_validated_at ?? '',
    status.updated_at ?? '',
    status.default_model ?? '',
  ].join('|');
}

/** Etapa após deep-link `wizard=1` (não força etapa 1). */
export function resolveWizardStepAfterDeepLink(
  loading: boolean,
  consentOptedIn: boolean,
  configured: boolean,
): CoachByokWizardStep | null {
  if (loading) return null;
  if (!consentOptedIn) return 2;
  if (!configured) return 2;
  return 3;
}

/** Navegação padrão sem deep-link. */
export function resolveWizardStepDefault(
  consentOptedIn: boolean,
  configured: boolean,
): CoachByokWizardStep {
  if (!consentOptedIn) return 1;
  if (!configured) return 2;
  return 3;
}

export function isConnectionTestValidForCredential(
  connectionTestStatus: 'idle' | 'testing' | ConnectionTestStatus,
  testedFingerprint: string | null,
  currentFingerprint: string,
): boolean {
  return (
    connectionTestStatus === 'success' &&
    testedFingerprint !== null &&
    testedFingerprint === currentFingerprint &&
    currentFingerprint !== 'none'
  );
}

const PROFILE_SYNC_HINT =
  'Seu perfil ainda não foi reconhecido pelo servidor para a IA opcional. Saia e entre de novo ou fale com a academia para confirmar seu cadastro de aluno. Treinos continuam normais.';

export function classifyConnectionTestError(error: unknown): ConnectionTestStatus {
  if (error instanceof ByokError) {
    if (error.code === BYOK_INVALID_KEY) return 'invalid_key';
    if (error.code === AI_RATE_LIMIT) return 'rate_limit';
    if (error.code === BYOK_NOT_CONFIGURED) return 'configuration';
    return 'unknown';
  }

  if (isStudentAiPolicyError(error)) {
    return 'configuration';
  }

  if (error instanceof StudentAiPolicyError) {
    return 'configuration';
  }

  const msg = String((error as Error)?.message ?? error ?? '').toLowerCase();
  if (
    msg.includes('fetch') ||
    msg.includes('network') ||
    msg.includes('failed to fetch') ||
    msg.includes('temporar') ||
    msg.includes('indispon') ||
    msg.includes('503')
  ) {
    return 'unavailable';
  }

  if (msg.includes('rate') || msg.includes('429') || msg.includes('muitas requis')) {
    return 'rate_limit';
  }

  if (
    msg.includes('invalid') ||
    msg.includes('api key') ||
    msg.includes('permission') ||
    msg.includes('403') ||
    msg.includes('401')
  ) {
    return 'invalid_key';
  }

  return 'unknown';
}

export function connectionTestUserMessage(
  status: ConnectionTestStatus,
  error?: unknown,
): string {
  switch (status) {
    case 'success':
      return 'Conexão com o Google Gemini validada.';
    case 'invalid_key':
      return 'Chave inválida ou sem permissão na API Gemini. Verifique a chave no Google AI Studio e tente substituí-la.';
    case 'rate_limit':
      return 'Limite de uso atingido (aplicação ou conta Google). Aguarde alguns minutos e tente novamente.';
    case 'unavailable':
      return 'Serviço temporariamente indisponível. Verifique sua internet e tente mais tarde.';
    case 'configuration': {
      if (isStudentAiPolicyError(error) || error instanceof StudentAiPolicyError) {
        const code = (error as StudentAiPolicyError).code;
        if (code === STUDENT_AI_NOT_STUDENT) {
          return PROFILE_SYNC_HINT;
        }
        if (code === STUDENT_AI_NOT_OPTED_IN) {
          return studentAiPolicyUserMessage(STUDENT_AI_NOT_OPTED_IN);
        }
        if (code === STUDENT_AI_BYOK_REQUIRED) {
          return studentAiPolicyUserMessage(STUDENT_AI_BYOK_REQUIRED);
        }
        return studentAiPolicyUserMessage(code);
      }
      return 'Conclua a adesão e salve sua chave antes de testar, ou atualize a página.';
    }
    case 'unknown':
    default:
      return 'Não foi possível validar a conexão. Tente novamente ou substitua a chave.';
  }
}

export async function testByokConnectionViaPolicy(
  model: string = DEFAULT_BYOK_ACTIVATION_MODEL,
): Promise<ConnectionTestResult> {
  try {
    const { invokeAiWithPolicy } = await import('./invokeAiWithPolicy');
    const data = await invokeAiWithPolicy({
      operation: 'text',
      feature: BYOK_CONNECTION_TEST_FEATURE,
      model: model.trim() || DEFAULT_BYOK_ACTIVATION_MODEL,
      prompt: BYOK_CONNECTION_TEST_PROMPT,
      temperature: 0,
    });

    if (data.text?.trim()) {
      return { ok: true };
    }
    return {
      ok: false,
      status: 'unknown',
      message: connectionTestUserMessage('unknown'),
    };
  } catch (error) {
    const status = classifyConnectionTestError(error);
    return {
      ok: false,
      status,
      message: connectionTestUserMessage(status, error),
    };
  }
}