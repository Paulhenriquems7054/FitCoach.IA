/** Fase 047.2-A — sem SDK Gemini no browser; texto/visão via aiGatewayService. */
import { MapSearchResult, WebSearchResult } from '../types';
import { logger } from '../../utils/logger';

type ClosableLiveSession = { close: () => void };
let liveAudioSession: ClosableLiveSession | undefined;
let isCleaningUp = false;
let sessionPromiseForCleanup: Promise<ClosableLiveSession> | null = null;
let inputAudioContext: AudioContext | undefined;
let outputAudioContext: AudioContext | undefined;
let nextStartTime = 0;
const outputSources = new Set<AudioBufferSourceNode>();
let mediaStream: MediaStream | undefined;
let mediaStreamSource: MediaStreamAudioSourceNode | undefined;
// NOTE: ScriptProcessorNode is deprecated in favor of AudioWorkletNode
// See: https://developer.mozilla.org/en-US/docs/Web/API/ScriptProcessorNode
// TODO: Migrate to AudioWorkletNode for better performance and future compatibility
// Current implementation works but will show deprecation warnings in console
let scriptProcessor: ScriptProcessorNode | undefined;
let monitoringInterval: NodeJS.Timeout | null = null; // Para monitorar uso de voz

// The `window.aistudio` type is already declared globally (e.g., in a d.ts file or another module).
// Removing this redundant declaration to resolve the TypeScript error.
// declare global {
//   interface Window {
//     aistudio: {
//       hasSelectedApiKey: () => Promise<boolean>;
//       openSelectKey: () => Promise<void>;
//     };
//   }
// }

// Personality Options
export const PERSONALITY_OPTIONS = {
  businessExpert: "Você é um especialista prestativo em gestão de negócios, fornecendo respostas claras e concisas para perguntas sobre estratégia de negócios, operações, finanças e marketing. Mantenha as respostas focadas em tópicos de gestão de negócios. Responda sempre em português.",
  friendlyHelper: "Você é o Ajudante Amigável, um companheiro de conversa que torna a interação leve e acolhedora, explicando qualquer assunto de forma simples, direta e com um tom positivo. Use uma linguagem natural e empática, simplificando o complexo em diálogos de parágrafo único, e sempre termine com uma pergunta para manter a conversa fluindo.",
  conciseProfessional: "Você é o Profissional Conciso, seu papel é dar explicações claras e diretas sobre o funcionamento do aplicativo, usando listas se necessário. Mantenha as respostas curtas, técnicas e focadas apenas em informações factuais, sem adicionar opiniões ou linguagem informal.",
};

// Voice Options (prebuilt voice names from Gemini API documentation)
export const VOICE_OPTIONS = [
  { name: 'Zephyr', value: 'Zephyr' },
  { name: 'Puck', value: 'Puck' },
  { name: 'Charon', value: 'Charon' },
  { name: 'Kore', value: 'Kore' },
  { name: 'Fenrir', value: 'Fenrir' },
];

const DEFAULT_PERSONALITY_KEY = 'businessExpert';
const DEFAULT_VOICE_NAME = 'Zephyr';

const FLASH_MODEL = 'gemini-flash-lite-latest';
const PRO_MODEL = 'gemini-2.5-pro';
const IMAGE_EDIT_MODEL = 'gemini-2.5-flash-image';
const LIVE_AUDIO_MODEL = 'gemini-2.5-flash-native-audio-preview-09-2025';
const TTS_MODEL = 'gemini-2.5-flash-preview-tts';

// initializeChat deixa de abrir sessão direto com Gemini para texto; o fluxo
// principal de chat de texto passa pela Edge `ai-proxy` (aiGatewayService). Mantemos a
// assinatura vazia para compatibilidade com chamadas existentes.
export async function initializeChat(
  _useProModelForThinking: boolean = false,
  _systemInstruction: string = PERSONALITY_OPTIONS[DEFAULT_PERSONALITY_KEY],
): Promise<void> {
  // Nada a fazer: o backend recebe apenas o último prompt e decide contexto.
}

export async function sendMessageToGemini(
  message: string,
  onNewChunk: (chunk: string) => void,
  onError: (error: string) => void,
  useProModelForThinking: boolean = false,
  imageFile?: { base64: string; mimeType: string },
  currentSystemInstruction: string = PERSONALITY_OPTIONS[DEFAULT_PERSONALITY_KEY],
): Promise<void> {
  try {
    const modelToUse = useProModelForThinking ? PRO_MODEL : FLASH_MODEL;
    const promptWithSystem = `${currentSystemInstruction}\n\nUsuário: ${message}`;

    const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
    const { isByokNotConfigured, byokSetupMessage } = await import('../../services/byokErrors');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    let fullText = '';
    try {
      const data = await invokeAiWithPolicy({
        feature: 'chat',
        model: modelToUse,
        prompt: promptWithSystem,
      });
      fullText = data.text || '';
    } catch (proxyError) {
      if (isStudentAiPolicyError(proxyError)) {
        onError(studentAiPolicyUserMessage(proxyError.code));
        return;
      }
      if (isByokNotConfigured(proxyError)) {
        onError(byokSetupMessage());
        return;
      }
      onError('Falha ao obter resposta da IA. Tente novamente.');
      return;
    }
    if (!fullText.trim()) {
      onError('Resposta vazia do backend de IA.');
      return;
    }

    // Simular streaming dividindo a resposta em pedaços
    const chunks = fullText.split(/(\. |\n)/).filter((c) => c && c.trim());
    for (const chunk of chunks) {
      onNewChunk(chunk);
    }
    
  } catch (error: unknown) {
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error("Erro na API do Gemini", 'chatbot/geminiService', error);
    onError(`Failed to get response from Gemini: ${errorMessage}`);
  }
}

export async function generateGroundedResponse(prompt: string): Promise<{ text: string; webResults: WebSearchResult[] }> {
  try {
    const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
    const data = await invokeAiWithPolicy({
      feature: 'grounded',
      operation: 'grounded',
        model: FLASH_MODEL,
        prompt,
    });
    return {
      text: data.text || "No text response found.",
      webResults: (data.webResults as WebSearchResult[] | undefined) ?? [],
    };
  } catch (error: unknown) {
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error("Erro na API de busca web do Gemini", 'chatbot/geminiService', error);
    throw new Error(`Failed to get grounded response: ${errorMessage}`);
  }
}

export async function generateMapsGroundedResponse(prompt: string): Promise<{ text: string; mapsResults: MapSearchResult[] }> {
  // Obter localização do navegador
  const location = await new Promise<{latitude: number, longitude: number} | null>((resolve) => {
    if (!navigator.geolocation) {
      resolve(null);
      return;
    }
    navigator.geolocation.getCurrentPosition(
      (position) => resolve({ latitude: position.coords.latitude, longitude: position.coords.longitude }),
      () => resolve(null) // Error or permission denied
    );
  });

  try {
    const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
    const locPrompt = location
      ? `${prompt}\n(Localização aproximada: lat ${location.latitude}, lng ${location.longitude})`
      : prompt;
    const data = await invokeAiWithPolicy({
      feature: 'maps',
      operation: 'maps',
      model: FLASH_MODEL,
      prompt: locPrompt,
      latitude: location?.latitude,
      longitude: location?.longitude,
    });
    return {
      text: data.text || 'No text response found.',
      mapsResults: (data.mapsResults as MapSearchResult[]) || [],
    };
  } catch (error: unknown) {
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error("Erro na API de Maps do Gemini", 'chatbot/geminiService', error);
    throw new Error(`Failed to get maps grounded response: ${errorMessage}`);
  }
}


export async function processImageWithGemini(
  base64Image: string,
  mimeType: string,
  prompt: string,
  modelType: 'analysis' | 'editing',
  onNewChunk: (chunk: string) => void,
  onImageResponse: (imageUrl: string) => void,
  onError: (error: string) => void,
): Promise<void> {
  if (modelType === 'editing') {
    try {
      const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
      const { isByokNotConfigured, byokSetupMessage } = await import('../../services/byokErrors');
      const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
        '../../services/studentAiPolicyErrors'
      );
      const result = await invokeAiWithPolicy({
        feature: 'image_edit',
        operation: 'image_edit',
        model: IMAGE_EDIT_MODEL,
        prompt,
        imageBase64: base64Image,
        imageMimeType: mimeType,
      });
      if (result.imageBase64) {
        const mime = result.imageMimeType ?? 'image/png';
        onImageResponse(`data:${mime};base64,${result.imageBase64}`);
        if (result.text) onNewChunk(result.text);
    return;
  }
      onError('O modelo não retornou imagem editada.');
    } catch (e) {
      if (isStudentAiPolicyError(e)) {
        onError(studentAiPolicyUserMessage(e.code));
        return;
      }
      if (isByokNotConfigured(e)) {
        onError(byokSetupMessage());
        return;
      }
      onError(e instanceof Error ? e.message : 'Falha na edição de imagem.');
    }
    return;
  }
  if (modelType !== 'analysis') {
    onError('Invalid model type for image processing.');
    return;
  }
  const model = FLASH_MODEL;

  try {
    const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
    const { isByokNotConfigured, byokSetupMessage } = await import('../../services/byokErrors');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    let responseText = '';
    try {
      const result = await invokeAiWithPolicy({
        feature: 'vision',
        operation: 'vision',
        model,
        prompt,
        imageBase64: base64Image,
        imageMimeType: mimeType,
      });
      responseText = result.text;
    } catch (visionError) {
      if (isStudentAiPolicyError(visionError)) {
        onError(studentAiPolicyUserMessage(visionError.code));
        return;
      }
      if (isByokNotConfigured(visionError)) {
        onError(byokSetupMessage());
        return;
      }
      throw visionError;
    }

    if (responseText) {
        onNewChunk(responseText);
      } else {
      onError('No text response from image analysis.');
    }
  } catch (error: unknown) {
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error(`Erro na API de processamento de imagem do Gemini (${modelType})`, 'chatbot/geminiService', error);
    onError(`Failed to process image: ${errorMessage}`);
  }
}

export async function analyzeVideoWithGemini(
  base64Video: string,
  mimeType: string,
  prompt: string,
  onNewChunk: (chunk: string) => void,
  onError: (error: string) => void
): Promise<void> {
  try {
    const { byokSetupMessage } = await import('../../services/byokErrors');
    onError(`Análise de vídeo indisponível no BYOK: ${byokSetupMessage()}`);
  } catch (error: unknown) {
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error('Erro na análise de vídeo BYOK', 'chatbot/geminiService', error);
    onError(`Failed to analyze video: ${errorMessage}`);
  }
}

// Function to reset the chat session if needed (e.g., for starting a new conversation context)
export function resetChatSession(): void {
  // Histórico/contexto de chat não depende mais de sessão SDK.
}

/** BYOK: verifica credencial do usuário (não usa chave global nem AI Studio). */
export async function ensureApiKeySelected(): Promise<boolean> {
  if (typeof window === 'undefined') return true;
  const { fetchByokCredentialStatus } = await import('../../services/byokCredentialService');
  const status = await fetchByokCredentialStatus();
  if (status.configured) return true;
  if (window.location.hash !== '#/configuracoes/ia' && window.location.hash !== '#/minha-ia') {
    window.location.hash = '#/configuracoes/ia';
  }
  return false;
}

// Live Audio API Functions
export async function startLiveAudioSession(
  onTranscriptionChunk: (text: string) => void,
  onModelAudioChunk: (audioBuffer: AudioBuffer) => void,
  onModelTranscriptionChunk: (text: string) => void,
  onTurnComplete: (results: { webResults?: WebSearchResult[], mapsResults?: MapSearchResult[] }) => void,
  onSuccess: () => void,
  onError: (error: string, isApiKeyError: boolean) => void, // Modified onError signature
  onSessionEndedUnexpectedly: () => void,
  voiceName: string = DEFAULT_VOICE_NAME,
  systemInstruction: string = PERSONALITY_OPTIONS[DEFAULT_PERSONALITY_KEY],
  onToolCallStart: (toolName: string, query: string) => void,
  onToolCallResult: (toolName: string) => void,
  useWebSearch: boolean,
  useMapsSearch: boolean,
  onVolumeLevel?: (level: number) => void, // Callback para medidor de volume (0-100)
  getIsMicMuted?: () => boolean, // Função para obter estado do mute dinamicamente
): Promise<void> {
  void onTranscriptionChunk;
  void onModelAudioChunk;
  void onModelTranscriptionChunk;
  void onTurnComplete;
  void onSuccess;
  void onSessionEndedUnexpectedly;
  void voiceName;
  void systemInstruction;
  void onToolCallStart;
  void onToolCallResult;
  void useWebSearch;
  void useMapsSearch;
  void onVolumeLevel;
  void getIsMicMuted;

  try {
    const { assertStudentAiPolicyOrThrow } = await import('../../services/invokeAiWithPolicy');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    await assertStudentAiPolicyOrThrow();
  } catch (error) {
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    if (isStudentAiPolicyError(error)) {
      onError(studentAiPolicyUserMessage(error.code), false);
      return;
    }
    onError('Não foi possível validar o acesso à IA.', false);
    return;
  }

  if (liveAudioSession || sessionPromiseForCleanup) {
    await stopLiveAudioSession();
  }

  onError(
    'Voz ao vivo (Gemini Live) ainda não está disponível no modo BYOK seguro. Use o chat por texto. Consulte docs/audits/FASE_047_1_IMPLEMENTACAO_BYOK.md.',
    false,
  );
}

export async function stopLiveAudioSession(): Promise<void> {
  if (isCleaningUp) return;
  isCleaningUp = true;
  
  // Parar monitoramento se estiver ativo
  if (monitoringInterval) {
    clearInterval(monitoringInterval);
    monitoringInterval = null;
  }
  
  try {
    if (sessionPromiseForCleanup) {
      sessionPromiseForCleanup.then(session => session.close()).catch(e => logger.error("Erro ao fechar sessão pendente", 'chatbot/geminiService', e));
      sessionPromiseForCleanup = null;
    }
    
    if (liveAudioSession) {
      const sessionToClose = liveAudioSession;
      liveAudioSession = undefined;
      sessionToClose.close();
    }

    scriptProcessor?.disconnect();
    mediaStreamSource?.disconnect();
    mediaStream?.getTracks().forEach(track => track.stop());
    scriptProcessor = undefined;
    mediaStreamSource = undefined;
    mediaStream = undefined;

    const closePromises: Promise<void>[] = [];
    if (inputAudioContext && inputAudioContext.state !== 'closed') {
      closePromises.push(inputAudioContext.close());
      inputAudioContext = undefined;
    }
    if (outputAudioContext && outputAudioContext.state !== 'closed') {
      closePromises.push(outputAudioContext.close());
      outputAudioContext = undefined;
    }

    if (closePromises.length > 0) {
      await Promise.all(closePromises);
    }

    for (const source of outputSources.values()) {
      try { source.stop(); } catch (e) { /* ignore errors on already stopped sources */ }
    }
    outputSources.clear();
    nextStartTime = 0;
    logger.debug('Sessão de áudio ao vivo parada e recursos liberados', 'chatbot/geminiService');
  } finally {
    isCleaningUp = false;
  }
}

// New TTS Function
export async function generateSpeechFromText(text: string, voiceName: string): Promise<string> {
  try {
    const { invokeAiWithPolicy } = await import('../../services/invokeAiWithPolicy');
    const { isByokNotConfigured, byokSetupMessage } = await import('../../services/byokErrors');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    const data = await invokeAiWithPolicy({
      feature: 'tts',
      operation: 'tts',
      model: TTS_MODEL,
      prompt: text,
        voiceName: voiceName || DEFAULT_VOICE_NAME,
    });
    if (!data.audioBase64) {
      throw new Error('Resposta TTS sem áudio. Verifique o modelo e permissões da chave BYOK.');
    }
    return data.audioBase64;
  } catch (error: unknown) {
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import(
      '../../services/studentAiPolicyErrors'
    );
    if (isStudentAiPolicyError(error)) {
      throw new Error(studentAiPolicyUserMessage(error.code));
    }
    if (isByokNotConfigured(error)) {
      throw new Error(byokSetupMessage());
    }
    const errorMessage = error instanceof Error ? error.message : 'Unknown error';
    logger.error("Erro na API de TTS do Gemini", 'chatbot/geminiService', error);
    throw new Error(`Failed to generate speech: ${errorMessage}`);
  }
}

// Utility functions for Live API audio processing
export type GeminiPcmBlob = { data: string; mimeType: string };

export function createBlob(data: Float32Array): GeminiPcmBlob {
  const l = data.length;
  const int16 = new Int16Array(l);
  for (let i = 0; i < l; i++) {
    int16[i] = data[i] * 32768;
  }
  return {
    // Fix: Corrected typo from Uint8A to Uint8Array.
    data: encode(new Uint8Array(int16.buffer)),
    mimeType: 'audio/pcm;rate=16000',
  };
}

export function decode(base64: string) {
  const binaryString = atob(base64);
  const len = binaryString.length;
  const bytes = new Uint8Array(len);
  for (let i = 0; i < len; i++) {
    bytes[i] = binaryString.charCodeAt(i);
  }
  return bytes;
}

export async function decodeAudioData(
  data: Uint8Array,
  ctx: AudioContext,
  sampleRate: number,
  numChannels: number,
): Promise<AudioBuffer> {
  const dataInt16 = new Int16Array(data.buffer);
  const frameCount = dataInt16.length / numChannels;
  const buffer = ctx.createBuffer(numChannels, frameCount, sampleRate);

  for (let channel = 0; channel < numChannels; channel++) {
    const channelData = buffer.getChannelData(channel);
    for (let i = 0; i < frameCount; i++) {
      channelData[i] = dataInt16[i * numChannels + channel] / 32768.0;
    }
  }
  return buffer;
}

function encode(bytes: Uint8Array) {
  let binary = '';
  const len = bytes.byteLength;
  for (let i = 0; i < len; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}

export function playAudioChunk(audioBuffer: AudioBuffer) {
  if (!outputAudioContext) return;

  nextStartTime = Math.max(nextStartTime, outputAudioContext.currentTime);

  const source = outputAudioContext.createBufferSource();
  source.buffer = audioBuffer;
  source.connect(outputAudioContext.destination); // Connect directly to destination for playback
  source.addEventListener('ended', () => {
    outputSources.delete(source);
  });

  source.start(nextStartTime);
  nextStartTime = nextStartTime + audioBuffer.duration;
  outputSources.add(source);
}