/**
 * Edge: gestão BYOK (cadastro, validação, revogação, status).
 * Identidade somente via JWT; ignora userId no body.
 * IA-A.2.4 — gate RPC + validação estrutural (sem chamada Gemini no upsert).
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import {
  AuthError,
  createServiceClient,
  requireAuthenticatedUser,
} from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';
import {
  revokeUserCredential,
  upsertUserCredential,
} from '../_shared/byok_credentials.ts';
import { sanitizeErrorMessage } from '../_shared/byok_crypto.ts';
import {
  normalizeGeminiApiKeyInput,
  validateGeminiApiKeyStructural,
} from '../_shared/gemini_key_structural.ts';
import { validateGeminiApiKey } from '../_shared/gemini_rest.ts';
import {
  assertStudentAiIndividualAccess,
  assertStudentAiProfileOnly,
  studentAiAccessHttpStatus,
  studentAiAccessPublicCode,
} from '../_shared/student_ai_gate.ts';
import { consumeAiProxyRateLimit } from '../_shared/ai_proxy_rate.ts';

type ActionBody = {
  action?: 'upsert' | 'revoke' | 'status' | 'validate';
  apiKey?: string;
  defaultModel?: string | null;
  userId?: string;
};

const DEFAULT_MODEL = 'gemini-1.5-flash';

serve(async (req) => {
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: { ...getCorsHeaders(req), 'Content-Type': 'application/json' },
    });

  const accessDenied = (body: { allowed: false; code?: string }) => {
    const code = studentAiAccessPublicCode(body.code);
    return json({ error: code, code }, studentAiAccessHttpStatus(body.code));
  };

  const opt = handleOptions(req);
  if (opt) return opt;

  try {
    const { user, supabaseAuth } = await requireAuthenticatedUser(req);
    const supabase = createServiceClient();

    let body: ActionBody = {};
    if (req.method === 'POST') {
      body = (await req.json()) as ActionBody;
    }
    void body.userId;

    const action =
      body.action ??
      (req.method === 'GET' ? 'status' : undefined);

    if (!action) {
      return json({ error: 'action_required' }, 400);
    }

    if (action === 'status') {
      const profileGate = await assertStudentAiProfileOnly(supabaseAuth);
      if (!profileGate.allowed) {
        return accessDenied(profileGate);
      }
      const { data, error } = await supabaseAuth.rpc('get_ai_credential_status');
      if (error) {
        return json({ error: 'status_failed', code: 'AI_AUTHORIZATION_UNAVAILABLE' }, 503);
      }
      return json(data);
    }

    if (action === 'revoke') {
      const revoked = await revokeUserCredential(supabase, user.id);
      return json({ success: true, revoked });
    }

    if (action === 'upsert' || action === 'validate') {
      if (action === 'upsert') {
        const gate = await assertStudentAiIndividualAccess(supabaseAuth, { requireByok: false });
        if (!gate.allowed) return accessDenied(gate);
      } else {
        const gate = await assertStudentAiProfileOnly(supabaseAuth);
        if (!gate.allowed) return accessDenied(gate);
      }

      const rateOp = action === 'upsert' ? 'byok_upsert' : 'byok_validate';
      try {
        const rate = await consumeAiProxyRateLimit(supabase, user.id, rateOp);
        if (!rate.allowed) {
          const rateCode = rate.code ?? 'rate_limit_exceeded';
          if (rateCode === 'operation_not_allowed') {
            return json(
              {
                error: rateCode,
                code: 'AI_AUTHORIZATION_UNAVAILABLE',
                detail: 'apply_migration_051',
              },
              503,
            );
          }
          return json(
            {
              error: rateCode,
              code: 'AI_RATE_LIMIT',
              retry_after_seconds: rate.retry_after_seconds ?? (rateCode === 'concurrent_limit_exceeded' ? 30 : 60),
            },
            429,
          );
        }
      } catch {
        return json({ error: 'rate_limit_unavailable', code: 'AI_AUTHORIZATION_UNAVAILABLE' }, 503);
      }

      const apiKey = normalizeGeminiApiKeyInput(body.apiKey ?? '');
      if (!apiKey) {
        return json({ error: 'api_key_required', code: 'BYOK_INVALID_KEY' }, 400);
      }

      const structural = validateGeminiApiKeyStructural(apiKey);
      if (!structural.valid) {
        return json(
          {
            error: structural.code ?? 'invalid_api_key_format',
            valid: false,
            code: 'BYOK_INVALID_KEY',
          },
          400,
        );
      }

      if (action === 'validate') {
        const liveOk = await validateGeminiApiKey(apiKey);
        if (!liveOk) {
          return json({ error: 'invalid_api_key', valid: false, code: 'BYOK_INVALID_KEY' }, 400);
        }
        return json({ valid: true });
      }

      const defaultModel =
        (body.defaultModel && body.defaultModel.trim()) || DEFAULT_MODEL;

      const liveOk = await validateGeminiApiKey(apiKey);
      if (!liveOk) {
        return json(
          {
            error: 'invalid_api_key',
            code: 'BYOK_INVALID_KEY',
            detail: 'google_api_rejected',
          },
          400,
        );
      }

      const validatedAt = new Date().toISOString();
      await upsertUserCredential(supabase, user.id, apiKey, defaultModel, validatedAt);

      const { data: status } = await supabaseAuth.rpc('get_ai_credential_status');
      return json({ success: true, status });
    }

    return json({ error: 'unknown_action' }, 400);
  } catch (e) {
    if (e instanceof AuthError) {
      return json({ error: e.message, code: 'UNAUTHENTICATED' }, e.status);
    }
    const msg = e instanceof Error ? sanitizeErrorMessage(e.message) : 'internal_error';
    let code = msg;
    if (msg.includes('AI_CREDENTIALS_ENCRYPTION_KEY')) code = 'encryption_not_configured';
    if (msg.includes('Supabase configuration') || msg.includes('SUPABASE_SECRET_KEYS')) {
      code = 'supabase_keys_not_configured';
    }
    return json({ error: code, code }, 500);
  }
});