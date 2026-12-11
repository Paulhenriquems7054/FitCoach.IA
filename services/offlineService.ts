import type { User } from '../types';
import { Goal } from '../types';
import { logger } from '../utils/logger';

export { generateWellnessPlanOffline } from './wellnessOfflineService';

export const isOnline = (): boolean => {
  return typeof navigator !== 'undefined' && navigator.onLine;
};

interface ChatResponse {
  keywords: string[];
  responses: string[];
}

const chatResponses: ChatResponse[] = [
  {
    keywords: ['treino', 'academia', 'musculação', 'exercício', 'exercicio'],
    responses: [
      'Para evoluir no treino, priorize consistência, progressão de carga e técnica correta em cada exercício.',
      'Combine treino de força com mobilidade e descanso adequado para reduzir risco de lesão.',
      'Ajuste volume e intensidade conforme recuperação — mais nem sempre é melhor.',
    ],
  },
  {
    keywords: ['hipertrofia', 'ganhar massa', 'massa muscular'],
    responses: [
      'Hipertrofia exige treino de força progressivo, sono de qualidade e alimentação suficiente (consulte um nutricionista se precisar de dieta).',
      'Foque em exercícios compostos e progressão gradual nas séries.',
    ],
  },
  {
    keywords: ['emagrecer', 'perder peso', 'definição'],
    responses: [
      'Para composição corporal, combine treino de força com atividade aeróbica moderada e déficit calórico orientado por profissional.',
      'Mantenha proteína adequada para preservar massa magra durante o processo.',
    ],
  },
  {
    keywords: ['descanso', 'recuperação', 'sono', 'lesão'],
    responses: [
      'Recuperação é parte do treino: durma bem, hidrate-se e respeite dias de descanso.',
      'Dor persistente deve ser avaliada por profissional de saúde antes de aumentar carga.',
    ],
  },
  {
    keywords: ['suplemento', 'creatina', 'whey'],
    responses: [
      'Suplementos complementam treino e alimentação; creatina e whey são os mais estudados para performance e recuperação.',
      'Consulte um nutricionista antes de iniciar suplementação.',
    ],
  },
];

export const getOfflineChatResponse = (message: string, user: User): string => {
  const lowerMessage = message.toLowerCase();

  for (const responseSet of chatResponses) {
    const hasKeyword = responseSet.keywords.some((keyword) => lowerMessage.includes(keyword));
    if (hasKeyword) {
      return responseSet.responses[Math.floor(Math.random() * responseSet.responses.length)];
    }
  }

  const genericResponses = [
    `Olá ${user.nome}! Como posso ajudar com seu treino hoje?`,
    'Pergunte sobre exercícios, periodização, técnica ou recuperação. Estou no modo offline com respostas básicas.',
    `Com base no seu objetivo de ${user.objetivo}, posso orientar sobre treino. O que você gostaria de saber?`,
    'Conecte-se à internet para respostas mais detalhadas do coach de IA.',
  ];

  return genericResponses[Math.floor(Math.random() * genericResponses.length)];
};

export const generateWeeklyReportOffline = (user: User, language: 'pt' | 'en' | 'es' = 'pt'): string => {
  const langPrompts = {
    pt: {
      title: 'Relatório de Progresso Semanal',
      analysis: 'Análise de Progresso',
      strengths: 'Pontos Fortes',
      improvements: 'Pontos a Melhorar',
      tip: 'Dica da Semana',
      motivation: 'Mensagem Motivacional',
    },
    en: {
      title: 'Weekly Progress Report',
      analysis: 'Progress Analysis',
      strengths: 'Strengths',
      improvements: 'Areas for Improvement',
      tip: 'Tip of the Week',
      motivation: 'Motivational Message',
    },
    es: {
      title: 'Informe de Progreso Semanal',
      analysis: 'Análisis de Progreso',
      strengths: 'Puntos Fuertes',
      improvements: 'Áreas de Mejora',
      tip: 'Consejo de la Semana',
      motivation: 'Mensaje de Motivación',
    },
  };
  const t = langPrompts[language];

  const weightHistory = user.weightHistory || [];
  const totalCheckIns = weightHistory.length;
  const lastWeight = weightHistory.length > 0 ? weightHistory[weightHistory.length - 1].weight : user.peso;
  const firstWeight = weightHistory.length > 0 ? weightHistory[0].weight : user.peso;
  const weightVariation = lastWeight - firstWeight;
  const disciplineScore = user.disciplineScore || 0;

  const goalMessages = {
    [Goal.PERDER_PESO]: {
      analysis:
        weightVariation < 0
          ? `Parabéns! Você está no caminho certo para ${user.objetivo}. Continue com treino consistente e recuperação.`
          : `Persistência no treino é fundamental para ${user.objetivo}. Ajuste volume e intensidade com calma.`,
      strengths: [
        `${totalCheckIns} registro(s) de peso mostram comprometimento.`,
        `Disciplina de ${disciplineScore}% indica hábitos em formação.`,
      ],
      improvements: [
        'Inclua treino de força regular para manter metabolismo ativo.',
        'Revise carga e descanso entre sessões.',
      ],
      tip: 'Combine treino de força com caminhada ou cardio leve para potencializar resultados.',
      motivation: 'Cada treino conta. Continue firme! 💪',
    },
    [Goal.GANHAR_PESO]: {
      analysis:
        weightVariation > 0
          ? `Boa evolução rumo a ${user.objetivo}. Mantenha progressão de carga nos treinos.`
          : `Ganho de massa exige treino intenso e recuperação — siga consistente.`,
      strengths: [
        `Você registrou ${totalCheckIns} check-in(s) de peso.`,
        `Disciplina de ${disciplineScore}% apoia sua rotina.`,
      ],
      improvements: ['Priorize exercícios compostos.', 'Garanta sono adequado para recuperação muscular.'],
      tip: 'Progressão de carga nas séries principais é chave para hipertrofia.',
      motivation: 'Seu corpo responde ao que você repete. Continue! 🌟',
    },
    [Goal.MANTER_PESO]: {
      analysis:
        Math.abs(weightVariation) < 1
          ? 'Peso estável — ótimo sinal de equilíbrio entre treino e rotina.'
          : 'Pequenas variações são normais; foque na tendência e na consistência do treino.',
      strengths: [
        `${totalCheckIns} registro(s) de acompanhamento.`,
        `Disciplina de ${disciplineScore}% sustenta o equilíbrio.`,
      ],
      improvements: ['Mantenha frequência de treinos semanal.', 'Varie estímulos para evitar estagnação.'],
      tip: 'Alternar intensidade ao longo da semana ajuda a manter resultados.',
      motivation: 'Manter o ritmo é vitória diária. ⚖️',
    },
  };

  const messages = goalMessages[user.objetivo] || goalMessages[Goal.PERDER_PESO];

  const report = `
**${t.analysis}**

${messages.analysis}

**${t.strengths}**

${messages.strengths.map((s, i) => `${i + 1}. ${s}`).join('\n\n')}

**${t.improvements}**

${messages.improvements.map((item, idx) => `${idx + 1}. ${item}`).join('\n\n')}

**${t.tip}**

${messages.tip}

**${t.motivation}**

${messages.motivation}
  `.trim();

  logger.debug('Relatório semanal offline gerado', 'offlineService');
  return report;
};