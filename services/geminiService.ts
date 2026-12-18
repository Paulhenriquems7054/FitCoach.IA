import type { User, ModerationResult, WellnessPlan, ProgressAnalysis } from '../types';
import { generateWellnessPlanOffline, generateWeeklyReportOffline, isOnline } from './offlineService';
import { logger } from '../utils/logger';
import { invokeAiWithPolicy } from './invokeAiWithPolicy';
import { completeAI } from './ai';
import { isByokNotConfigured, byokSetupMessage } from './byokErrors';
import {
  isStudentAiPolicyError,
  studentAiPolicyUserMessage,
} from './studentAiPolicyErrors';

const moderationSchema = {
  type: 'OBJECT',
  properties: {
    is_safe: {
      type: 'BOOLEAN',
      description: 'True se o conteúdo for seguro e apropriado, False caso contrário.',
    },
    reason: {
      type: 'STRING',
      description:
        "Se não for seguro, explique brevemente o motivo. Se for seguro, retorne 'Conteúdo apropriado.'.",
    },
  },
  required: ['is_safe', 'reason'],
};

/** BYOK: não há chave no cliente. */
export async function getApiKey(_gymId?: string | null): Promise<string | null> {
  return null;
}

export async function getGeminiClient(): Promise<never> {
  throw new Error(byokSetupMessage());
}

export const moderateContent = async (
  content: string,
  user: User,
  _gymId?: string | null,
): Promise<ModerationResult> => {
  const prompt = `
        Você é um moderador de conteúdo para uma comunidade online de saúde e bem-estar.
        Analise o seguinte texto para determinar se ele é seguro e apropriado para a comunidade.
        Texto para análise:
        ---
        ${content}
        ---
        Responda estritamente no formato JSON.
    `;

  try {
    const { text } = await invokeAiWithPolicy(
      {
        feature: 'moderation',
        operation: 'moderate',
        model: 'gemini-1.5-flash',
        prompt,
        responseMimeType: 'application/json',
        responseSchema: moderationSchema,
        temperature: 0.1,
      },
      { expectedUserId: user.id as string },
    );
    return JSON.parse(text) as ModerationResult;
  } catch (error: unknown) {
    if (isStudentAiPolicyError(error)) {
      return { is_safe: false, reason: studentAiPolicyUserMessage(error.code) };
    }
    if (isByokNotConfigured(error)) {
      return { is_safe: false, reason: byokSetupMessage() };
    }
    logger.error('Erro ao moderar conteúdo via BYOK', 'geminiService', error);
    return { is_safe: false, reason: 'Falha ao conectar com o serviço de moderação.' };
  }
};

export const generateWeeklyReport = async (
  user: User,
  language: 'pt' | 'en' | 'es' = 'pt',
): Promise<string> => {
  logger.info('Usando modo offline: gerando relatório semanal local', 'geminiService');
  return generateWeeklyReportOffline(user, language);
};

export const generateWellnessPlan = async (user: User): Promise<WellnessPlan> => {
  logger.info('Usando modo offline: gerando plano de bem-estar local', 'geminiService');
  return generateWellnessPlanOffline(user);
};

export const getAICoachTip = async (user: User): Promise<string> => {
  const timeOfDay =
    new Date().getHours() < 12 ? 'manhã' : new Date().getHours() < 18 ? 'tarde' : 'noite';

  if (!isOnline()) {
    return `Bom ${timeOfDay}! Foque no seu treino e recuperação para o objetivo de ${user.objetivo}. Você consegue! 💪`;
  }

  const { isEligibleStudentForIndividualAi } = await import('./studentAiProfile');
  if (!isEligibleStudentForIndividualAi(user)) {
    return `Bom ${timeOfDay}! Foque no seu treino e recuperação para o objetivo de ${user.objetivo}. Você consegue! 💪`;
  }

  const prompt = `
        Aja como um coach de treino. Crie uma dica rápida, motivacional e acionável para ${user.nome}.
        Objetivo: "${user.objetivo}", período: ${timeOfDay}.
        Foque em exercício e recuperação — não em dietas.
        Seja breve (1-2 frases).
    `;

  try {
    // Fase IA-A.5.3 — fluxo piloto via AI Gateway (BYOK inalterado por baixo).
    const { text } = await completeAI(
      {
        providerId: 'gemini_byok',
        feature: 'coach_tip',
        prompt,
        scope: { kind: 'student_personal' },
        generation: { model: 'gemini-1.5-flash' },
      },
      { expectedUserId: user.id as string },
    );
    if (text.trim()) return text.trim();
  } catch (error) {
    if (isStudentAiPolicyError(error)) {
      return `Bom ${timeOfDay}! Foque no seu treino e recuperação para o objetivo de ${user.objetivo}. Você consegue! 💪`;
    }
    if (isByokNotConfigured(error)) {
      return `Bom ${timeOfDay}! Configure sua chave Gemini em Configurações → Minha IA para dicas personalizadas. 💪`;
    }
    logger.warn('Erro getAICoachTip BYOK', 'geminiService', error);
  }

  return `Bom ${timeOfDay}! Foque no seu treino e recuperação para o objetivo de ${user.objetivo}. Você consegue! 💪`;
};

export const analyzeProgress = async (user: User): Promise<ProgressAnalysis> => {
  const prompt = `
        Analise o histórico de peso do usuário para o objetivo de "${user.objetivo}".
        Histórico (data, peso em kg): ${JSON.stringify(user.weightHistory)}.
        Retorne JSON com tendência, análise, projeção, pontos fortes e melhorias.
    `;

  if (!isOnline()) {
    throw new Error('Conecte-se à internet para obter a análise de progresso.');
  }

  try {
    const { text } = await invokeAiWithPolicy(
      {
        feature: 'progress_analysis',
        model: 'gemini-1.5-flash',
        prompt,
        responseMimeType: 'application/json',
      },
      { expectedUserId: user.id as string },
    );
    if (!text.trim()) {
      throw new Error('Resposta vazia do serviço de IA.');
    }
    return JSON.parse(text) as ProgressAnalysis;
  } catch (error) {
    if (isStudentAiPolicyError(error)) {
      throw new Error(studentAiPolicyUserMessage(error.code));
    }
    if (isByokNotConfigured(error)) {
      throw new Error(byokSetupMessage());
    }
    logger.warn('Falha analyzeProgress BYOK', 'geminiService', error);
    throw new Error('Não foi possível gerar a análise de progresso.');
  }
};