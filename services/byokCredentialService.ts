/**
 * Gestão BYOK via Edge Function (sem armazenar chave no cliente).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { BYOK_INVALID_KEY, ByokError } from './byokErrors';

export type ByokCredentialStatus = {
  configured: boolean;
  provider?: string;
  credential_hint?: string | null;
  default_model?: string | null;
  last_validated_at?: string | null;
  updated_at?: string | null;
};

export async function fetchByokCredentialStatus(): Promise<ByokCredentialStatus> {
  const supabase = getSupabaseClient();

  const { data: session } = await supabase.auth.getSession();
  if (!session.session) {
    return { configured: false };
  }

  const { data, error } = await supabase.rpc('get_ai_credential_status');
  if (!error && data && typeof data === 'object') {
    return data as ByokCredentialStatus;
  }

  const { data: fnData, error: fnError } = await supabase.functions.invoke('ai-byok-credential', {
    body: { action: 'status' },
  });

  if (fnError) {
    logger.warn('Falha ao obter status BYOK', 'byokCredentialService', fnError);
    return { configured: false };
  }

  return (fnData as ByokCredentialStatus) ?? { configured: false };
}

export async function validateAndSaveByokCredential(
  apiKey: string,
  defaultModel?: string | null,
): Promise<ByokCredentialStatus> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('ai-byok-credential', {
    body: {
      action: 'upsert',
      apiKey,
      defaultModel: defaultModel ?? null,
    },
  });

  if (error) {
    logger.error('Erro ao salvar credencial BYOK', 'byokCredentialService', error);
    throw new ByokError(BYOK_INVALID_KEY, 'Não foi possível salvar a chave. Verifique e tente novamente.');
  }

  if (data?.error === 'invalid_api_key') {
    throw new ByokError(BYOK_INVALID_KEY, 'Chave inválida ou sem permissão na API Gemini.');
  }

  if (data?.error) {
    throw new ByokError(BYOK_INVALID_KEY, 'Falha na configuração da chave.');
  }

  return (data?.status as ByokCredentialStatus) ?? { configured: true };
}

export async function revokeByokCredential(): Promise<void> {
  const supabase = getSupabaseClient();
  const { error } = await supabase.functions.invoke('ai-byok-credential', {
    body: { action: 'revoke' },
  });
  if (error) {
    throw new Error('Não foi possível revogar a chave.');
  }
}

export async function validateByokCredentialOnly(apiKey: string): Promise<boolean> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('ai-byok-credential', {
    body: { action: 'validate', apiKey },
  });
  if (error) return false;
  return data?.valid === true;
}