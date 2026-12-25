/**
 * Gestão BYOK via Edge Function (sem armazenar chave no cliente).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { BYOK_EDGE_UNAVAILABLE, BYOK_INVALID_KEY, AI_RATE_LIMIT, ByokError } from './byokErrors';
import {
  describeGeminiKeyFormatIssue,
  normalizeGeminiApiKeyInput,
  validateGeminiApiKeyStructural,
} from './byokKeyStructural';

type InvokePayload = Record<string, unknown>;

async function readInvokePayload(data: unknown, error: unknown): Promise<InvokePayload | null> {
  const tryParseResponse = async (res: Response): Promise<InvokePayload | null> => {
    try {
      const json = (await res.clone().json()) as unknown;
      if (json && typeof json === 'object' && !Array.isArray(json)) {
        return json as InvokePayload;
      }
    } catch {
      return null;
    }
    return null;
  };

  let merged: InvokePayload | null = null;

  if (data && typeof data === 'object' && !Array.isArray(data)) {
    merged = { ...(data as InvokePayload) };
  }

  if (error && typeof error === 'object') {
    const errObj = error as { name?: string; context?: unknown };
    const ctx = errObj.context;
    let fromCtx: InvokePayload | null = null;
    if (ctx instanceof Response) {
      fromCtx = await tryParseResponse(ctx);
    } else if (
      (errObj.name === 'FunctionsHttpError' || errObj.name === 'FunctionsRelayError') &&
      ctx &&
      typeof ctx === 'object' &&
      'json' in ctx &&
      typeof (ctx as Response).json === 'function'
    ) {
      fromCtx = await tryParseResponse(ctx as Response);
    }
    if (fromCtx) {
      merged = { ...fromCtx, ...merged };
    }
  }

  return merged;
}

function messageForByokInvokeFailure(
  payload: InvokePayload | null,
  error: unknown,
): { code: string; message: string } {
  const errStr = error instanceof Error ? error.message : String(error ?? '');
  const errCode = typeof payload?.code === 'string' ? payload.code : undefined;
  const errKey = typeof payload?.error === 'string' ? payload.error : undefined;

  if (errKey === 'invalid_api_key_format') {
    return {
      code: BYOK_INVALID_KEY,
      message:
        'Formato de chave inválido. Use chave do AI Studio (AIza… ou AQ.…), em aistudio.google.com/apikey, sem espaços ou aspas.',
    };
  }
  if (errKey === 'invalid_api_key' || errCode === 'BYOK_INVALID_KEY') {
    const serverMsg =
      typeof payload?.message === 'string' && payload.message.trim() ? payload.message.trim() : null;
    if (serverMsg) {
      return { code: BYOK_INVALID_KEY, message: serverMsg };
    }
    return {
      code: BYOK_INVALID_KEY,
      message:
        'Não foi possível salvar a chave no servidor. Se você usa chave AQ. do AI Studio, a Edge ai-byok-credential no Supabase provavelmente está desatualizada: no PowerShell, na pasta do projeto, rode npm run deploy:byok-edges e tente de novo. Depois use o teste de conexão (etapa 3).',
    };
  }
  if (errKey === 'encryption_not_configured' || errStr.includes('AI_CREDENTIALS_ENCRYPTION_KEY')) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'A criptografia BYOK não está configurada no Supabase. Em Edge Functions → Secrets, defina AI_CREDENTIALS_ENCRYPTION_KEY (base64 com 32 bytes).',
    };
  }
  if (errCode === 'AI_OPT_IN_REQUIRED' || errCode === 'AI_OPT_IN_REVOKED') {
    return {
      code: BYOK_INVALID_KEY,
      message: 'Confirme a adesão à IA (etapa 2) antes de salvar a chave.',
    };
  }
  if (errCode === 'STUDENT_PROFILE_REQUIRED') {
    return {
      code: BYOK_INVALID_KEY,
      message:
        'Perfil não autorizado no servidor para BYOK. Recarregue a página ou aplique a migration 061 no Supabase.',
    };
  }
  if (errKey === 'operation_not_allowed') {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'O servidor não reconhece a operação de salvar chave BYOK. Aplique a migration 051_ia_a26_byok_rate_profile_gate_fix.sql no Supabase (SQL Editor) e faça redeploy da Edge ai-byok-credential.',
    };
  }
  if (errKey === 'concurrent_limit_exceeded') {
    return {
      code: AI_RATE_LIMIT,
      message:
        'Há chamadas de IA em andamento no servidor. Aguarde ~30 segundos e tente salvar a chave de novo.',
    };
  }
  if (errCode === 'AI_RATE_LIMIT' || errKey === 'rate_limit_exceeded') {
    const retrySec =
      typeof payload?.retry_after_seconds === 'number' && payload.retry_after_seconds > 0
        ? payload.retry_after_seconds
        : 60;
    return {
      code: AI_RATE_LIMIT,
      message: `Muitas tentativas de salvar a chave neste minuto (limite do servidor). Aguarde ${retrySec} segundos e tente de novo.`,
    };
  }
  if (errStr.includes('SUPABASE_SECRET_KEYS') || errStr.includes('SUPABASE_PUBLISHABLE_KEYS')) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'Configuração de chaves da Edge incompleta. No Supabase, confira os secrets padrão SUPABASE_SECRET_KEYS / SUPABASE_PUBLISHABLE_KEYS ou adicione ALLOW_LEGACY_SUPABASE_API_KEYS=true.',
    };
  }
  if (
    errKey === 'credential_insert_failed' ||
    errKey === 'credential_update_failed' ||
    errKey === 'credential_lookup_failed'
  ) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'Não foi possível gravar a credencial no banco (service role / tabela user_ai_credentials). Confira migration 030 e logs da Edge.',
    };
  }
  if (/404|not found|functions\/v1\/ai-byok-credential.*404/i.test(errStr)) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'A Edge Function ai-byok-credential não está publicada. Rode: npx supabase functions deploy ai-byok-credential --project-ref SEU_REF',
    };
  }
  if (/non-2xx|edge function returned/i.test(errStr) && (errCode || errKey)) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message: `Servidor BYOK respondeu: ${errCode ?? errKey}. Abra F12 → Rede → ai-byok-credential para detalhes.`,
    };
  }
  if (errKey === 'rate_limit_unavailable' || errKey === 'rate_limit_rpc_failed') {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'Rate limit BYOK indisponível. Aplique a migration 031 no Supabase (ai_proxy_rate_limit_consume).',
    };
  }
  if (errKey === 'supabase_keys_not_configured' || errKey === 'Supabase configuration error') {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'Edge sem chave admin: adicione o secret ALLOW_LEGACY_SUPABASE_API_KEYS=true e confira SUPABASE_SECRET_KEYS no painel.',
    };
  }
  if (/failed to send a request to the edge function/i.test(errStr)) {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'O navegador bloqueou a chamada à Edge (CORS/rede). Rode o deploy recente de ai-byok-credential ou teste pelo domínio do APP_URL configurado no Supabase.',
    };
  }
  if (errKey === 'Missing Authorization Bearer token' || errKey === 'Invalid or expired token') {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message: 'Sessão expirada. Saia e entre de novo, depois tente salvar a chave.',
    };
  }
  if (errKey === 'status_failed' || errCode === 'AI_AUTHORIZATION_UNAVAILABLE') {
    return {
      code: BYOK_EDGE_UNAVAILABLE,
      message:
        'O servidor não conseguiu validar BYOK (RPC ou Edge indisponível). Confira migrations 030/031 e o deploy das Edge Functions.',
    };
  }
  const hint = [errCode, errKey, errStr && errStr.length < 120 ? errStr : null]
    .filter(Boolean)
    .join(' — ');
  return {
    code: BYOK_EDGE_UNAVAILABLE,
    message: hint
      ? `Não foi possível salvar a chave (${hint}). Veja Logs da Edge ai-byok-credential no Supabase.`
      : 'Não foi possível salvar a chave. Veja F12 → Rede → ai-byok-credential e Logs da Edge no Supabase.',
  };
}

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
  const normalizedKey = normalizeGeminiApiKeyInput(apiKey);
  const structural = validateGeminiApiKeyStructural(normalizedKey);
  if (!structural.valid) {
    throw new ByokError(BYOK_INVALID_KEY, describeGeminiKeyFormatIssue(apiKey));
  }

  const supabase = getSupabaseClient();
  const { data, error } = await supabase.functions.invoke('ai-byok-credential', {
    body: {
      action: 'upsert',
      apiKey: normalizedKey,
      defaultModel: defaultModel ?? null,
    },
  });

  const payload = await readInvokePayload(data, error);

  if (error || payload?.success !== true) {
    if (payload?.success === true) {
      return (payload.status as ByokCredentialStatus) ?? { configured: true };
    }
    const failure = messageForByokInvokeFailure(payload, error);
    logger.error('Erro ao salvar credencial BYOK', 'byokCredentialService', {
      error,
      payload,
      code: failure.code,
    });
    throw new ByokError(failure.code, failure.message);
  }

  return (payload?.status as ByokCredentialStatus) ?? { configured: true };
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