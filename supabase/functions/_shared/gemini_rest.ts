/**
 * Chamadas REST ao Gemini (server-side only). Nunca logar apiKey.
 */

import { GEMINI_FETCH_TIMEOUT_MS, assertTtsInputWithinLimit } from './ai_proxy_limits.ts';

const GEMINI_BASE = 'https://generativelanguage.googleapis.com/v1beta';

export type WebGroundingResult = { uri: string; title: string };
export type MapsGroundingResult = { title: string; uri?: string };

export async function validateGeminiApiKey(apiKey: string): Promise<boolean> {
  const res = await fetch(`${GEMINI_BASE}/models`, {
    method: 'GET',
    headers: { 'x-goog-api-key': apiKey },
  });
  return res.ok;
}

export type GenerateContentParams = {
  apiKey: string;
  model: string;
  prompt: string;
  systemInstruction?: string;
  responseMimeType?: string;
  responseSchema?: unknown;
  imageBase64?: string;
  imageMimeType?: string;
  temperature?: number;
  operation?: string;
  latitude?: number;
  longitude?: number;
  voiceName?: string;
};

export type GenerateContentResult = {
  text: string;
  webResults: WebGroundingResult[];
  mapsResults: MapsGroundingResult[];
  audioBase64?: string;
  audioMimeType?: string;
  imageOutBase64?: string;
  imageOutMimeType?: string;
  groundingPartial?: boolean;
};

function parseGroundingFromResponse(json: Record<string, unknown>): {
  webResults: WebGroundingResult[];
  mapsResults: MapsGroundingResult[];
} {
  const webResults: WebGroundingResult[] = [];
  const mapsResults: MapsGroundingResult[] = [];
  const candidates = json?.candidates as Array<Record<string, unknown>> | undefined;
  const meta = candidates?.[0]?.groundingMetadata as Record<string, unknown> | undefined;
  const chunks = (meta?.groundingChunks as Array<Record<string, unknown>>) ?? [];
  for (const chunk of chunks) {
    const web = chunk.web as { uri?: string; title?: string } | undefined;
    if (web?.uri) {
      webResults.push({ uri: web.uri, title: web.title ?? web.uri });
    }
    const maps = chunk.maps as { uri?: string; title?: string } | undefined;
    if (maps?.title || maps?.uri) {
      mapsResults.push({ title: maps.title ?? 'Local', uri: maps.uri });
    }
  }
  const queries = meta?.webSearchQueries as string[] | undefined;
  if (webResults.length === 0 && queries?.length) {
    for (const q of queries.slice(0, 5)) {
      webResults.push({ uri: `https://www.google.com/search?q=${encodeURIComponent(q)}`, title: q });
    }
  }
  return { webResults, mapsResults };
}

function parsePartsFromResponse(json: Record<string, unknown>): {
  text: string;
  audioBase64?: string;
  audioMimeType?: string;
  imageOutBase64?: string;
  imageOutMimeType?: string;
} {
  const partsOut = (json?.candidates as Array<Record<string, unknown>> | undefined)?.[0]
    ?.content as { parts?: Array<Record<string, unknown>> } | undefined;
  const parts = partsOut?.parts;
  if (!Array.isArray(parts)) {
    throw new Error('gemini_empty_response');
  }
  let text = '';
  let audioBase64: string | undefined;
  let audioMimeType: string | undefined;
  let imageOutBase64: string | undefined;
  let imageOutMimeType: string | undefined;

  for (const p of parts) {
    if (typeof p.text === 'string') text += p.text;
    const inline = p.inlineData as { data?: string; mimeType?: string } | undefined;
    if (inline?.data) {
      const mime = inline.mimeType ?? '';
      if (mime.startsWith('audio/')) {
        audioBase64 = inline.data;
        audioMimeType = mime;
      } else if (mime.startsWith('image/')) {
        imageOutBase64 = inline.data;
        imageOutMimeType = mime;
      }
    }
  }
  return { text: text.trim(), audioBase64, audioMimeType, imageOutBase64, imageOutMimeType };
}

export async function geminiGenerateContent(params: GenerateContentParams): Promise<GenerateContentResult> {
  const modelId = params.model.replace(/^models\//, '');
  const url = `${GEMINI_BASE}/models/${modelId}:generateContent`;
  const operation = params.operation ?? 'text';

  const parts: Array<Record<string, unknown>> = [];
  if (params.imageBase64 && params.imageMimeType) {
    parts.push({
      inlineData: { mimeType: params.imageMimeType, data: params.imageBase64 },
    });
  }
  parts.push({ text: params.prompt });

  const body: Record<string, unknown> = {
    contents: [{ role: 'user', parts }],
  };

  if (params.systemInstruction) {
    body.systemInstruction = { parts: [{ text: params.systemInstruction }] };
  }

  const generationConfig: Record<string, unknown> = {};
  if (params.responseMimeType) generationConfig.responseMimeType = params.responseMimeType;
  if (params.responseSchema) generationConfig.responseSchema = params.responseSchema;
  if (params.temperature !== undefined) generationConfig.temperature = params.temperature;

  if (operation === 'tts') {
    assertTtsInputWithinLimit(params.prompt);
    generationConfig.responseModalities = ['AUDIO'];
    const voice = (params.voiceName || 'Kore').trim();
    generationConfig.speechConfig = {
      voiceConfig: { prebuiltVoiceConfig: { voiceName: voice } },
    };
  }

  if (Object.keys(generationConfig).length > 0) {
    body.generationConfig = generationConfig;
  }

  const tools: Array<Record<string, unknown>> = [];
  if (operation === 'grounded') {
    tools.push({ googleSearch: {} });
  }
  if (operation === 'maps') {
    const mapsTool: Record<string, unknown> = { googleMaps: {} };
    tools.push(mapsTool);
    if (params.latitude != null && params.longitude != null) {
      body.toolConfig = {
        retrievalConfig: {
          latLng: { latitude: params.latitude, longitude: params.longitude },
        },
      };
    }
  }
  if (tools.length > 0) {
    body.tools = tools;
  }

  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-goog-api-key': params.apiKey,
    },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(GEMINI_FETCH_TIMEOUT_MS),
  });

  if (!res.ok) {
    void (await res.text());
    throw new Error(`gemini_http_${res.status}`);
  }

  const json = (await res.json()) as Record<string, unknown>;
  const parsed = parsePartsFromResponse(json);
  const grounding = parseGroundingFromResponse(json);

  const groundingPartial =
    (operation === 'grounded' || operation === 'maps') &&
    grounding.webResults.length === 0 &&
    grounding.mapsResults.length === 0;

  return {
    text: parsed.text,
    webResults: grounding.webResults,
    mapsResults: grounding.mapsResults,
    audioBase64: parsed.audioBase64,
    audioMimeType: parsed.audioMimeType,
    imageOutBase64: parsed.imageOutBase64,
    imageOutMimeType: parsed.imageOutMimeType,
    groundingPartial,
  };
}