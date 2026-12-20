/**
 * Edge: proxy Gemini BYOK — usa credencial do usuário autenticado (JWT).
 * Não aceita userId arbitrário no body.
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { AuthError, createServiceClient, requireAuthenticatedUser } from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';
import { getActiveCredential } from '../_shared/byok_credentials.ts';
import { sanitizeErrorMessage } from '../_shared/byok_crypto.ts';
import { geminiGenerateContent } from '../_shared/gemini_rest.ts';
import {
  assertImageWithinLimit,
  assertPromptWithinLimit,
  assertVideoWithinLimit,
  normalizeAndValidateModel,
} from '../_shared/ai_proxy_limits.ts';
import { consumeAiProxyRateLimit, releaseAiProxyRateLimit } from '../_shared/ai_proxy_rate.ts';
import {
  assertStudentAiIndividualAccess,
  studentAiAccessHttpStatus,
  studentAiAccessPublicCode,
} from '../_shared/student_ai_gate.ts';

type ProxyBody = {
  operation: 'text' | 'vision' | 'moderate' | 'grounded' | 'maps' | 'tts' | 'video' | 'image_edit' | 'live';
  feature?: string;
  model?: string;
  prompt?: string;
  systemInstruction?: string;
  responseMimeType?: string;
  responseSchema?: unknown;
  imageBase64?: string;
  imageMimeType?: string;
  videoBase64?: string;
  videoMimeType?: string;
  temperature?: number;
  latitude?: number;
  longitude?: number;
  voiceName?: string;
};

const DEFAULT_TEXT_MODEL = 'gemini-1.5-flash';

serve(async (req) => {
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: { ...getCorsHeaders(req), 'Content-Type': 'application/json' },
    });

  const rateLimitResponse = (code: string, retryAfter?: number) => {
    const headers: Record<string, string> = {
      ...getCorsHeaders(req),
      'Content-Type': 'application/json',
    };
    if (retryAfter != null) {
      headers['Retry-After'] = String(retryAfter);
    }
    return new Response(
      JSON.stringify({
        error: code,
        code: code === 'concurrent_limit_exceeded' ? 'AI_CONCURRENT_LIMIT' : 'AI_RATE_LIMIT',
        retry_after_seconds: retryAfter ?? 60,
      }),
      { status: 429, headers },
    );
  };

  const opt = handleOptions(req);
  if (opt) return opt;

  if (req.method !== 'POST') {
    return json({ error: 'method_not_allowed' }, 405);
  }

  let userId: string | null = null;
  let supabaseForRelease: ReturnType<typeof createServiceClient> | null = null;
  let rateSlotAcquired = false;

  try {
    const { user, supabaseAuth } = await requireAuthenticatedUser(req);
    userId = user.id;
    const supabase = createServiceClient();
    supabaseForRelease = supabase;

    const access = await assertStudentAiIndividualAccess(supabaseAuth, { requireByok: true });
    if (!access.allowed) {
      const code = studentAiAccessPublicCode(access.code);
      const status = studentAiAccessHttpStatus(access.code);
      return json(
        {
          error: code === 'BYOK_NOT_CONFIGURED' ? 'byok_not_configured' : code,
          code,
          message:
            code === 'BYOK_NOT_CONFIGURED'
              ? 'Configure sua chave Gemini em Configurações → IA.'
              : 'Acesso à IA individual não autorizado.',
        },
        status,
      );
    }

    const body = (await req.json()) as ProxyBody;
    const operation = body.operation ?? 'text';

    if (operation === 'live') {
      return json(
        {
          error: 'live_audio_not_available',
          code: 'BYOK_LIVE_PENDING',
          message:
            'Voz ao vivo (Gemini Live) requer relay WebSocket na Edge (FASE 047.2-B). Não use chave no navegador.',
          architecture_doc: 'docs/audits/FASE_047_2_B_RECURSOS_PENDENTES_BYOK.md',
        },
        501,
      );
    }

    if (operation === 'video') {
      return json(
        {
          error: 'video_not_available',
          code: 'BYOK_VIDEO_PENDING',
          message:
            'Análise de vídeo não está habilitada: limites de payload e custo não validados para BYOK v2.',
        },
        501,
      );
    }

    let rateResult;
    try {
      rateResult = await consumeAiProxyRateLimit(supabase, user.id, operation);
    } catch {
      return json({ error: 'rate_limit_unavailable', code: 'AI_RATE_LIMIT_UNAVAILABLE' }, 503);
    }

    if (!rateResult.allowed) {
      return rateLimitResponse(
        rateResult.code ?? 'rate_limit_exceeded',
        rateResult.retry_after_seconds,
      );
    }
    rateSlotAcquired = true;

    const cred = await getActiveCredential(supabase, user.id);
    if (!cred) {
      return json(
        {
          error: 'byok_not_configured',
          code: 'BYOK_NOT_CONFIGURED',
          message: 'Configure sua chave Gemini em Configurações → IA.',
        },
        403,
      );
    }

    let model: string;
    try {
      model = normalizeAndValidateModel(
        body.model?.trim() || cred.defaultModel?.trim() || DEFAULT_TEXT_MODEL,
        DEFAULT_TEXT_MODEL,
      );
    } catch {
      return json({ error: 'model_not_allowed' }, 400);
    }

    const prompt = body.prompt?.trim() ?? '';
    if (!prompt && operation !== 'tts' && operation !== 'image_edit') {
      return json({ error: 'prompt_required' }, 400);
    }

    try {
      assertPromptWithinLimit(prompt);
      assertImageWithinLimit(body.imageBase64);
      assertVideoWithinLimit(body.videoBase64);
    } catch (limitError) {
      const code = limitError instanceof Error ? limitError.message : 'payload_too_large';
      return json({ error: code }, 413);
    }

    if (operation === 'vision' || operation === 'image_edit') {
      if (!body.imageBase64 || !body.imageMimeType) {
        return json({ error: 'image_required' }, 400);
      }
    }

    const result = await geminiGenerateContent({
      apiKey: cred.apiKey,
      model,
      prompt: prompt ?? '',
      systemInstruction: body.systemInstruction,
      responseMimeType: body.responseMimeType,
      responseSchema: body.responseSchema,
      imageBase64: body.imageBase64,
      imageMimeType: body.imageMimeType,
      temperature: body.temperature,
      operation,
      latitude: body.latitude,
      longitude: body.longitude,
      voiceName: body.voiceName,
    });

    console.log(
      JSON.stringify({
        event: 'ai_proxy_ok',
        user_id: user.id,
        operation,
        feature: body.feature ?? null,
        model,
        grounding_partial: result.groundingPartial === true,
        has_audio: Boolean(result.audioBase64),
        has_image_out: Boolean(result.imageOutBase64),
      }),
    );

    if (operation === 'grounded') {
      return json({
        text: result.text,
        webResults: result.webResults,
        mapsResults: [],
        grounding_status: result.groundingPartial ? 'partial_no_chunks' : 'ok',
      });
    }

    if (operation === 'maps') {
      return json({
        text: result.text,
        webResults: [],
        mapsResults: result.mapsResults,
        grounding_status: result.groundingPartial ? 'partial_no_chunks' : 'ok',
      });
    }

    if (operation === 'tts') {
      if (!result.audioBase64) {
        return json(
          {
            error: 'tts_audio_missing',
            code: 'TTS_NOT_SUPPORTED',
            message:
              'O modelo não retornou áudio. Confirme se a chave BYOK tem acesso ao modelo TTS.',
          },
          502,
        );
      }
      return json({
        text: result.text,
        audioBase64: result.audioBase64,
        audioMimeType: result.audioMimeType ?? 'audio/mp3',
      });
    }

    if (operation === 'image_edit') {
      if (!result.imageOutBase64) {
        return json(
          {
            error: 'image_edit_output_missing',
            code: 'IMAGE_EDIT_FAILED',
            message: 'O modelo não retornou imagem editada.',
          },
          502,
        );
      }
      return json({
        text: result.text,
        imageBase64: result.imageOutBase64,
        imageMimeType: result.imageOutMimeType ?? 'image/png',
      });
    }

    return json({ text: result.text });
  } catch (e) {
    if (e instanceof AuthError) {
      return json({ error: e.message }, e.status);
    }
    const msg = e instanceof Error ? sanitizeErrorMessage(e.message) : 'internal_error';
    if (/^gemini_http_(400|401|403)$/.test(msg)) {
      return json(
        {
          error: 'invalid_api_key',
          code: 'BYOK_INVALID_KEY',
          message: 'Chave Gemini recusada pelo Google. Crie uma nova em AI Studio.',
        },
        400,
      );
    }
    if (/^gemini_http_404$/.test(msg)) {
      return json(
        {
          error: 'model_not_found',
          code: 'AI_PROXY_FAILED',
          message: 'Modelo não disponível para esta chave. Tente Gemini 1.5 Flash.',
        },
        400,
      );
    }
    return json({ error: msg, code: 'AI_PROXY_FAILED' }, 502);
  } finally {
    if (rateSlotAcquired && userId && supabaseForRelease) {
      await releaseAiProxyRateLimit(supabaseForRelease, userId);
    }
  }
});