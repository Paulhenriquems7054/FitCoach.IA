/** Fase 047.2-A — sem @google/genai no cliente; IA via aiGatewayService. */
import {
  WebSearchResult,
  MapSearchResult,
} from '../components/chatbot/assistantTypes';
import { getOfflineChatResponse, isOnline } from './offlineService';
import { getUser } from './databaseService';
import type { User } from '../types';
import { logger } from '../utils/logger';


// Tipos para Web Speech API
interface SpeechRecognition extends EventTarget {
  continuous: boolean;
  interimResults: boolean;
  lang: string;
  start(): void;
  stop(): void;
  abort(): void;
  onstart: (() => void) | null;
  onresult: ((event: SpeechRecognitionEvent) => void) | null;
  onerror: ((event: SpeechRecognitionErrorEvent) => void) | null;
  onend: (() => void) | null;
}

interface SpeechRecognitionEvent {
  resultIndex: number;
  results: SpeechRecognitionResultList;
}

interface SpeechRecognitionResultList {
  length: number;
  item(index: number): SpeechRecognitionResult;
  [index: number]: SpeechRecognitionResult;
}

interface SpeechRecognitionResult {
  length: number;
  item(index: number): SpeechRecognitionAlternative;
  [index: number]: SpeechRecognitionAlternative;
  isFinal: boolean;
}

interface SpeechRecognitionAlternative {
  transcript: string;
  confidence: number;
}

interface SpeechRecognitionErrorEvent extends Event {
  error: string;
  message?: string;
}

interface SpeechRecognitionConstructor {
  new (): SpeechRecognition;
}

declare var SpeechRecognition: SpeechRecognitionConstructor | undefined;
declare var webkitSpeechRecognition: SpeechRecognitionConstructor | undefined;

// ---------------------------------------------------------------------------
// Assistant profiles and voices
// ---------------------------------------------------------------------------

export const PERSONALITY_OPTIONS: Record<string, string> = {
  trainingCoach:
    'Você é o FitCoach.IA, um coach de treino especializado em planos de treinamento personalizados. Responda em português com empatia, focando em orientações de treino práticas, destacando exercícios, séries, repetições e hábitos de treino saudáveis. Não prescreva dietas nem planos alimentares.',
  friendlySupporter:
    'Você é a Apoiadora Amigável. Traga leveza e motivação ao responder. Explique conceitos de treino e recuperação de forma simples, com exemplos do dia a dia e incentivo positivo. Termine com uma sugestão de ação para o usuário continuar evoluindo.',
  clinicalSpecialist:
    'Você é a Especialista em Biomecânica e Fisiologia do Exercício. Ofereça respostas objetivas e baseadas em evidências sobre técnica, carga, volume e segurança. Quando necessário, recomende acompanhamento com profissionais habilitados. Responda em tom técnico e direto.',
};

export const VOICE_OPTIONS = [
  { name: 'Zephyr', value: 'Zephyr' },
  { name: 'Puck', value: 'Puck' },
  { name: 'Charon', value: 'Charon' },
  { name: 'Kore', value: 'Kore' },
  { name: 'Fenrir', value: 'Fenrir' },
];

const DEFAULT_PERSONALITY_KEY = 'trainingCoach';
const DEFAULT_VOICE_NAME = 'Zephyr';

// ---------------------------------------------------------------------------
// Gemini configuration
// ---------------------------------------------------------------------------

const FLASH_MODEL = 'gemini-flash-lite-latest';
const PRO_MODEL = 'gemini-2.5-pro';
const IMAGE_EDIT_MODEL = 'gemini-2.5-flash-image';
const LIVE_AUDIO_MODEL = 'gemini-2.5-flash-native-audio-preview-09-2025';
const TTS_MODEL = 'gemini-2.5-flash-preview-tts';

const CUSTOM_PROMPT_STORAGE_KEY = 'fitcoach.assistant.customPrompt';
const LEGACY_CUSTOM_PROMPT_STORAGE_KEY = 'nutria.assistant.customPrompt';

// ---------------------------------------------------------------------------
// Internal state
// ---------------------------------------------------------------------------

type AssistantTurn = { role: 'user' | 'model'; text: string };
let conversationHistory: AssistantTurn[] = [];
const MAX_ASSISTANT_HISTORY_TURNS = 8;

let liveAudioSession: { close: () => void } | undefined;
let inputAudioContext: AudioContext | undefined;
let outputAudioContext: AudioContext | undefined;
let mediaStream: MediaStream | undefined;
let mediaStreamSource: MediaStreamAudioSourceNode | undefined;
// NOTE: ScriptProcessorNode is deprecated in favor of AudioWorkletNode
// See: https://developer.mozilla.org/en-US/docs/Web/API/ScriptProcessorNode
// TODO: Migrate to AudioWorkletNode for better performance and future compatibility
// Current implementation works but will show deprecation warnings in console
let scriptProcessor: ScriptProcessorNode | undefined;
const outputSources = new Set<AudioBufferSourceNode>();
let nextStartTime = 0;
let webSpeechRecognition: SpeechRecognition | null = null;
let webSpeechFinalTranscript = '';
let webSpeechOnTranscriptionChunk: ((text: string) => void) | null = null;

let customPromptCache: string | null = null;
let lastInstructionSignature: string | null = null;

// ---------------------------------------------------------------------------
// Utilities
// ---------------------------------------------------------------------------

function loadCustomPrompt(): string {
  if (customPromptCache !== null) return customPromptCache;
  if (typeof window === 'undefined') {
    customPromptCache = '';
    return customPromptCache;
  }
  const stored =
    window.localStorage.getItem(CUSTOM_PROMPT_STORAGE_KEY) ??
    window.localStorage.getItem(LEGACY_CUSTOM_PROMPT_STORAGE_KEY);
  customPromptCache = stored || '';
  return customPromptCache;
}

function composeInstruction(personalityKey: string): string {
  const basePersonality =
    PERSONALITY_OPTIONS[personalityKey] ?? PERSONALITY_OPTIONS[DEFAULT_PERSONALITY_KEY];
  const extraContext = loadCustomPrompt();
  if (!extraContext) return basePersonality;
  return `${basePersonality}\n\nContexto personalizado do usuário:\n${extraContext}`;
}

function resetConversationHistory(): void {
  conversationHistory = [];
}

function appendConversationTurn(role: 'user' | 'model', text: string): void {
  const trimmed = text.trim();
  if (!trimmed) return;
  conversationHistory.push({ role, text: trimmed });
  while (conversationHistory.length > MAX_ASSISTANT_HISTORY_TURNS * 2) {
    conversationHistory.shift();
  }
}

function buildPromptWithHistory(systemInstruction: string, message: string): string {
  const historyText = conversationHistory
    .map((t) => `${t.role === 'user' ? 'Usuário' : 'Assistente'}: ${t.text}`)
    .join('\n');
  return historyText
    ? `${systemInstruction}\n\nHistórico recente:\n${historyText}\n\nUsuário: ${message}`
    : `${systemInstruction}\n\nUsuário: ${message}`;
}

async function invokeAssistantGateway(
  message: string,
  useProModelForThinking: boolean,
  personalityKey: string,
): Promise<string | null> {
  const { invokeAiWithPolicy } = await import('./invokeAiWithPolicy');
  const { isByokNotConfigured } = await import('./byokErrors');
  const { isStudentAiPolicyError } = await import('./studentAiPolicyErrors');
  const systemInstruction = composeInstruction(personalityKey);
  const modelToUse = useProModelForThinking ? PRO_MODEL : FLASH_MODEL;
  const prompt = buildPromptWithHistory(systemInstruction, message);
  try {
    const { text } = await invokeAiWithPolicy({
      feature: 'assistant_chat',
      model: modelToUse,
      prompt,
    });
    return text?.trim() || null;
  } catch (error) {
    if (isStudentAiPolicyError(error) || isByokNotConfigured(error)) return null;
    throw error;
  }
}

// ---------------------------------------------------------------------------
// Custom prompt helpers
// ---------------------------------------------------------------------------

export function getAssistantCustomPrompt(): string {
  return loadCustomPrompt();
}

export function setAssistantCustomPrompt(prompt: string): void {
  customPromptCache = prompt.trim();
  if (typeof window !== 'undefined') {
    window.localStorage.setItem(CUSTOM_PROMPT_STORAGE_KEY, customPromptCache);
  }
  resetAssistantSession();
}

// ---------------------------------------------------------------------------
// Chat session lifecycle
// ---------------------------------------------------------------------------

export async function initializeAssistantSession(
  useProModelForThinking: boolean = false,
  personalityKey: string = DEFAULT_PERSONALITY_KEY,
): Promise<void> {
  const systemInstruction = composeInstruction(personalityKey);
  const modelToUse = useProModelForThinking ? PRO_MODEL : FLASH_MODEL;
  const instructionSignature = `${modelToUse}::${systemInstruction}`;
  if (lastInstructionSignature !== instructionSignature) {
    resetConversationHistory();
    lastInstructionSignature = instructionSignature;
  }
}

export function resetAssistantSession(): void {
  lastInstructionSignature = null;
  resetConversationHistory();
}

// ---------------------------------------------------------------------------
// Conversational helpers
// ---------------------------------------------------------------------------

// Função auxiliar para obter dados do usuário do IndexedDB
async function getUserFromStorage(): Promise<User | null> {
  if (typeof window === 'undefined') return null;
  try {
    const user = await getUser();
    return user;
  } catch (e) {
    logger.warn('Erro ao ler dados do usuário', 'assistantService', e);
  return null;
  }
}

export async function sendAssistantMessage(
  message: string,
  onNewChunk: (chunk: string) => void,
  onError: (error: string) => void,
  useProModelForThinking: boolean = false,
  personalityKey: string = DEFAULT_PERSONALITY_KEY,
): Promise<void> {
  // Verificar se está offline
  // SEMPRE priorizar modo offline para app 100% offline
  // Tentar IA Local primeiro (Ollama), depois chat offline
  logger.info('Usando modo offline: chat local', 'assistantService');
  
  const user = await getUserFromStorage();
  if (!user) {
    onError('Dados do usuário não encontrados. Por favor, recarregue a página.');
    return;
  }

  // Tentar IA Local primeiro (via Ollama se disponível)
  try {
    const { generateResponse } = await import('./iaController');
    const localResponse = await generateResponse(
      message,
      `Você é o FitCoach.IA, um coach de treino especializado. Responda de forma amigável e educativa sobre treinos, exercícios, academia e saúde.`,
      async () => {
        if (!isOnline()) return null;
        try {
          await initializeAssistantSession(useProModelForThinking, personalityKey);
          appendConversationTurn('user', message);
          const text = await invokeAssistantGateway(message, useProModelForThinking, personalityKey);
          if (text) {
            appendConversationTurn('model', text);
            onNewChunk(text);
            return text;
          }
          return null;
        } catch (error) {
          logger.warn('Falha no gateway BYOK', 'assistantService', error);
          return null;
        }
      }
    );

    if (localResponse) {
      const alreadyStreamed = localResponse.length > 0 && isOnline();
      if (!alreadyStreamed) {
        const words = localResponse.split(' ');
        for (let i = 0; i < words.length; i++) {
          await new Promise((resolve) => setTimeout(resolve, 30));
          onNewChunk(words[i] + (i < words.length - 1 ? ' ' : ''));
        }
      }
      return;
    }
  } catch (error) {
    logger.warn('Falha ao usar IA Local, usando chat offline', 'assistantService', error);
  }

  // Fallback para chat offline (sempre funciona)
  const response = getOfflineChatResponse(message, user);
  const words = response.split(' ');
  for (let i = 0; i < words.length; i++) {
    await new Promise(resolve => setTimeout(resolve, 30));
    onNewChunk(words[i] + (i < words.length - 1 ? ' ' : ''));
  }
}

export async function generateGroundedResponse(prompt: string): Promise<{ text: string; webResults: WebSearchResult[] }> {
  const { invokeAiWithPolicy } = await import('./invokeAiWithPolicy');
  const { isByokNotConfigured, byokSetupMessage } = await import('./byokErrors');
  const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import('./studentAiPolicyErrors');
  try {
    const data = await invokeAiWithPolicy({
      feature: 'assistant_grounded',
      operation: 'grounded',
      model: FLASH_MODEL,
      prompt,
    });
    return { text: data.text || 'Não foi possível encontrar uma resposta.', webResults: [] };
  } catch (error: unknown) {
    if (isStudentAiPolicyError(error)) throw new Error(studentAiPolicyUserMessage(error.code));
    if (isByokNotConfigured(error)) throw new Error(byokSetupMessage());
    const errorMessage = error instanceof Error ? error.message : 'Falha ao buscar informações na web.';
    logger.error('Erro ao gerar resposta com busca web (BYOK)', 'assistantService', error);
    throw new Error(errorMessage);
  }
}

export async function generateMapsGroundedResponse(prompt: string): Promise<{ text: string; mapsResults: MapSearchResult[] }> {
  const location = await new Promise<{ latitude: number; longitude: number } | null>((resolve) => {
    if (!navigator.geolocation) {
      resolve(null);
      return;
    }
    navigator.geolocation.getCurrentPosition(
      (position) => resolve({ latitude: position.coords.latitude, longitude: position.coords.longitude }),
      () => resolve(null),
    );
  });

  try {
    const locPrompt = location
      ? `${prompt}\n(Localização: lat ${location.latitude}, lng ${location.longitude})`
      : prompt;
    const { invokeAiWithPolicy } = await import('./invokeAiWithPolicy');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import('./studentAiPolicyErrors');
    const data = await invokeAiWithPolicy({
      feature: 'assistant_maps',
      operation: 'maps',
      model: FLASH_MODEL,
      prompt: locPrompt,
      latitude: location?.latitude,
      longitude: location?.longitude,
    });
    const text = data.text ?? 'Não foi possível obter resultados do Maps.';
    const mapsResults = (data.mapsResults as MapSearchResult[]) ?? [];
    return { text, mapsResults };
  } catch (error: unknown) {
    const { isByokNotConfigured, byokSetupMessage } = await import('./byokErrors');
    const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import('./studentAiPolicyErrors');
    if (isStudentAiPolicyError(error)) throw new Error(studentAiPolicyUserMessage(error.code));
    if (isByokNotConfigured(error)) throw new Error(byokSetupMessage());
    const errorMessage = error instanceof Error ? error.message : 'Falha ao buscar informações no Maps.';
    logger.error('Erro ao gerar resposta Maps (BYOK)', 'assistantService', error);
    throw new Error(errorMessage);
  }
}

// ---------------------------------------------------------------------------
// Video helpers (treino / técnica — sem análise nutricional por foto)
// ---------------------------------------------------------------------------

export async function analyzeVideoWithAssistant(
  base64Video: string,
  mimeType: string,
  prompt: string,
  onNewChunk: (chunk: string) => void,
  onError: (error: string) => void,
): Promise<void> {
  void base64Video;
  void mimeType;
  void prompt;
  void onNewChunk;
  const { byokSetupMessage } = await import('./byokErrors');
  onError(`Análise de vídeo indisponível no BYOK seguro. ${byokSetupMessage()}`);
}

// ---------------------------------------------------------------------------
// BYOK credential gate (substitui Google AI Studio / chave global)
// ---------------------------------------------------------------------------

export async function ensureApiKeySelected(): Promise<boolean> {
  if (typeof window === 'undefined') return true;
  const { fetchByokCredentialStatus } = await import('./byokCredentialService');
  const status = await fetchByokCredentialStatus();
  if (status.configured) return true;
  if (window.location.hash !== '#/configuracoes/ia' && window.location.hash !== '#/minha-ia') {
    window.location.hash = '#/configuracoes/ia';
  }
  return false;
}

// ---------------------------------------------------------------------------
// Text-to-speech helper
// ---------------------------------------------------------------------------

export async function generateSpeechFromText(text: string, voiceName: string = DEFAULT_VOICE_NAME): Promise<string> {
  const { invokeAiWithPolicy } = await import('./invokeAiWithPolicy');
  const { isByokNotConfigured, byokSetupMessage } = await import('./byokErrors');
  const { isStudentAiPolicyError, studentAiPolicyUserMessage } = await import('./studentAiPolicyErrors');
  try {
    const data = await invokeAiWithPolicy({
      feature: 'assistant_tts',
      operation: 'tts',
    model: TTS_MODEL,
      prompt: text,
      voiceName,
    });
    if (!data.audioBase64) {
      throw new Error('Resposta TTS sem áudio.');
    }
    return data.audioBase64;
  } catch (error) {
    if (isStudentAiPolicyError(error)) throw new Error(studentAiPolicyUserMessage(error.code));
    if (isByokNotConfigured(error)) throw new Error(byokSetupMessage());
    throw error;
  }
}

// ---------------------------------------------------------------------------
// Live audio session helpers
// ---------------------------------------------------------------------------

export async function startAssistantAudioSession(
  onTranscriptionChunk: (text: string) => void,
  onModelAudioChunk: (audioBuffer: AudioBuffer) => void,
  onModelTranscriptionChunk: (text: string) => void,
  onTurnComplete: () => void,
  onError: (error: string) => void,
): Promise<void> {
  void onModelAudioChunk;
  void onModelTranscriptionChunk;
  void onTurnComplete;
  if (liveAudioSession || webSpeechRecognition) {
    return;
  }

  // Verificar se o navegador suporta acesso ao microfone
  if (typeof navigator === 'undefined' || !navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
    onError('Seu navegador não suporta acesso ao microfone. Por favor, use um navegador moderno (Chrome, Edge, Firefox ou Safari).');
    return;
  }

  // Verificar permissão do microfone (apenas para log). **Não** bloqueamos aqui,
  // para permitir que o navegador mostre o popup de permissão normalmente
  // quando chamarmos getUserMedia / Web Speech API.
  try {
    const permissionStatus = await navigator.permissions.query({ name: 'microphone' as PermissionName });
    logger.info(`Status da permissão do microfone: ${permissionStatus.state}`, 'assistantService');
  } catch (permError) {
    // Alguns navegadores não suportam navigator.permissions.query; seguir normalmente.
    logger.debug('Não foi possível verificar permissão do microfone (navegador pode não suportar)', 'assistantService');
  }

  // Verificar se Web Speech API está disponível
  const SpeechRecognition = (window as any).SpeechRecognition || (window as any).webkitSpeechRecognition;
  const useWebSpeech = !!SpeechRecognition; // Sempre tentar Web Speech primeiro se disponível

  // Tentar usar Web Speech API primeiro (mais confiável para captura de áudio)
  if (useWebSpeech) {
    try {
      // Tentar solicitar permissão do microfone antes de iniciar Web Speech API
      try {
        const testStream = await navigator.mediaDevices.getUserMedia({ audio: true });
        testStream.getTracks().forEach(track => track.stop()); // Parar o stream de teste
        logger.debug('Permissão do microfone confirmada', 'assistantService');
      } catch (mediaError: any) {
        const errorName = mediaError?.name || mediaError?.message || 'unknown';
        if (errorName === 'NotAllowedError' || errorName.includes('not-allowed') || mediaError?.message?.includes('permission')) {
          onError('Permissão do microfone negada. Por favor, permita o acesso ao microfone nas configurações do navegador e tente novamente.');
          return;
        } else if (errorName === 'NotFoundError' || errorName.includes('not-found')) {
          onError('Nenhum microfone encontrado. Verifique se o microfone está conectado.');
          return;
        } else if (errorName === 'NotReadableError' || errorName.includes('not-readable')) {
          onError('Não foi possível acessar o microfone. Verifique se ele não está sendo usado por outro aplicativo.');
          return;
        }
        // Se for outro erro, continuar e deixar a Web Speech API tentar
        logger.warn('Erro ao verificar permissão do microfone, continuando...', 'assistantService', mediaError);
      }
      
      logger.info('Iniciando Web Speech API para reconhecimento de voz', 'assistantService');
      webSpeechRecognition = new SpeechRecognition();
      webSpeechRecognition.continuous = true;
      webSpeechRecognition.interimResults = true;
      webSpeechRecognition.lang = 'pt-BR';
      webSpeechFinalTranscript = '';
      webSpeechOnTranscriptionChunk = onTranscriptionChunk;

      webSpeechRecognition.onresult = (event: SpeechRecognitionEvent) => {
        let interimTranscript = '';
        
        for (let i = event.resultIndex; i < event.results.length; i++) {
          const transcript = event.results[i][0].transcript;
          if (event.results[i].isFinal) {
            webSpeechFinalTranscript += transcript + ' ';
            logger.debug(`Transcrição final recebida: ${transcript}`, 'assistantService');
          } else {
            interimTranscript += transcript;
          }
        }

        // Enviar transcrição completa (final + interim)
        const fullTranscript = webSpeechFinalTranscript + interimTranscript;
        if (fullTranscript.trim() && webSpeechOnTranscriptionChunk) {
          logger.debug(`Enviando transcrição: ${fullTranscript}`, 'assistantService');
          webSpeechOnTranscriptionChunk(fullTranscript);
        }
      };

      webSpeechRecognition.onerror = (event: SpeechRecognitionErrorEvent) => {
        const errorType = event?.error || (event as any)?.type || 'unknown';
        const errorMsg = event?.message || '';
        
        // Log do erro com informações estruturadas
        try {
          logger.error(`Erro na Web Speech API: ${errorType}`, 'assistantService', {
            error: errorType,
            message: errorMsg,
            errorCode: (event as any)?.errorCode,
          });
        } catch (logError) {
          // Se houver erro ao fazer log, apenas logar a mensagem básica
          console.error(`[assistantService] Erro na Web Speech API: ${errorType}`);
        }
        
        // Ignorar erro de "no-speech" - é normal quando não há fala
        if (errorType === 'no-speech') {
          logger.debug('Erro "no-speech" ignorado (normal quando não há fala)', 'assistantService');
          return;
        }
        
        // Tratamento específico para cada tipo de erro
        let errorMessage = '';
        let shouldStop = true;
        
        switch (errorType) {
          case 'not-allowed':
            errorMessage = 'Permissão do microfone negada. Por favor, permita o acesso ao microfone nas configurações do navegador e tente novamente.';
            break;
          case 'audio-capture':
            errorMessage = 'Não foi possível capturar áudio. Verifique se o microfone está conectado, funcionando e não está sendo usado por outro aplicativo.';
            break;
          case 'aborted':
            errorMessage = 'Reconhecimento de voz foi interrompido.';
            shouldStop = false; // Não parar se foi apenas interrompido
            break;
          case 'network':
            errorMessage = 'Erro de rede no reconhecimento de voz. Verifique sua conexão com a internet.';
            break;
          case 'service-not-allowed':
            errorMessage = 'Serviço de reconhecimento de voz não permitido. Verifique as configurações do navegador.';
            break;
          case 'bad-grammar':
            errorMessage = 'Erro na gramática do reconhecimento de voz.';
            shouldStop = false;
            break;
          case 'language-not-supported':
            errorMessage = 'Idioma não suportado. Verifique se o navegador suporta português (pt-BR).';
            break;
          default:
            errorMessage = `Erro no reconhecimento de voz: ${errorType}. ${errorMsg ? `Detalhes: ${errorMsg}` : 'Verifique se o microfone está conectado e funcionando.'}`;
        }
        
        if (errorMessage) {
          onError(errorMessage);
        }
        
        if (shouldStop) {
          stopAssistantAudioSession();
        }
      };

      webSpeechRecognition.onstart = () => {
        logger.info('Web Speech API iniciado com sucesso, aguardando fala...', 'assistantService');
      };

      webSpeechRecognition.onend = () => {
        logger.debug('Web Speech API encerrado, reiniciando se necessário...', 'assistantService');
        // Se ainda estiver gravando, reiniciar automaticamente
        if (webSpeechRecognition) {
          try {
            webSpeechRecognition.start();
            logger.debug('Web Speech API reiniciado', 'assistantService');
          } catch (e) {
            // Pode falhar se já estiver iniciado, ignorar
            logger.debug('Web Speech API já estava iniciado', 'assistantService');
          }
        }
      };

      webSpeechRecognition.start();
      logger.info('Web Speech API iniciado, aguardando captura de áudio...', 'assistantService');
      // Notificar que a captura iniciou
      onTranscriptionChunk(''); // Enviar string vazia para indicar que está ouvindo
      return;
    } catch (error: unknown) {
      const errorMsg = error instanceof Error ? error.message : 'Erro desconhecido';
      logger.warn('Falha ao iniciar Web Speech API', 'assistantService', error);
    }
  }

  const { byokSetupMessage } = await import('./byokErrors');
  onError(
    `Gemini Live Audio não está disponível no BYOK. ${byokSetupMessage()} Use um navegador com Web Speech API (Chrome/Edge) apenas para transcrição local, ou o chat por texto.`,
  );
}

export function stopAssistantAudioSession(): void {
  // Parar Web Speech Recognition se estiver ativo
  if (webSpeechRecognition) {
    try {
      webSpeechRecognition.stop();
      // Enviar transcrição final se houver
      if (webSpeechFinalTranscript.trim() && webSpeechOnTranscriptionChunk) {
        webSpeechOnTranscriptionChunk(webSpeechFinalTranscript.trim());
      }
      webSpeechRecognition = null;
      webSpeechFinalTranscript = '';
      webSpeechOnTranscriptionChunk = null;
    } catch (error) {
      logger.warn('Erro ao parar Web Speech Recognition', 'assistantService', error);
    }
  }

  if (liveAudioSession) {
    try {
      liveAudioSession.close();
    } catch (error) {
      logger.warn('Erro ao encerrar sessão de áudio', 'assistantService', error);
    }
  }

  liveAudioSession = undefined;

  if (scriptProcessor) {
    scriptProcessor.disconnect();
    scriptProcessor.onaudioprocess = null;
    scriptProcessor = undefined;
  }

  if (mediaStreamSource) {
    mediaStreamSource.disconnect();
    mediaStreamSource = undefined;
  }

  if (inputAudioContext) {
    inputAudioContext.close();
    inputAudioContext = undefined;
  }

  if (outputAudioContext) {
    outputAudioContext.close();
    outputAudioContext = undefined;
  }

  if (mediaStream) {
    mediaStream.getTracks().forEach((track) => track.stop());
    mediaStream = undefined;
  }

  for (const source of outputSources) {
    try {
      source.stop();
    } catch (error) {
      logger.warn('Erro ao parar source de áudio', 'assistantService', error);
    }
  }

  outputSources.clear();
  nextStartTime = 0;
}

export function playAssistantAudioChunk(audioBuffer: AudioBuffer): void {
  if (!outputAudioContext) return;

  nextStartTime = Math.max(nextStartTime, outputAudioContext.currentTime);

  const source = outputAudioContext.createBufferSource();
  source.buffer = audioBuffer;
  source.connect(outputAudioContext.destination);
  source.addEventListener('ended', () => outputSources.delete(source));
  source.start(nextStartTime);
  nextStartTime += audioBuffer.duration;
  outputSources.add(source);
}



