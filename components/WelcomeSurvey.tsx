/**
 * Enquete de Boas-Vindas — FitCoach.IA (treinamento físico)
 *
 * Estrutura:
 * 1. Dados físicos
 * 2. Objetivo principal de treino
 * 3. Nível de atividade
 * 4. Saúde e limitações para treino
 * 5. Disponibilidade e rotina de treino
 * 6. Experiência com treino
 * 7. Suplementação (opcional)
 * 8. Metas
 *
 * Chaves `nutriIA_enquete_*` mantidas para compatibilidade com respostas salvas (FASE 031.2).
 */

import React, { useEffect, useMemo, useState } from 'react';
import { createPortal } from 'react-dom';
import { logger } from '../utils/logger';
import { useUser } from '../context/UserContext';
import { useAuthorization } from '../context/AuthorizationContext';
import { useRouter } from '../hooks/useRouter';
import { Goal } from '../types';
import { shouldPromptWelcomeSurvey } from '../utils/welcomeSurveyEligibility';

type QuestionType = 'text' | 'number' | 'choice' | 'choice-multiple' | 'choice-other' | 'time-list';

interface BaseQuestion {
  id: string;
  prompt: string;
  type: QuestionType;
  section: string;
  purpose?: string; // Propósito da pergunta para documentação
}

interface TextQuestion extends BaseQuestion {
  type: 'text';
  placeholder?: string;
}

interface NumberQuestion extends BaseQuestion {
  type: 'number';
  min?: number;
  max?: number;
  unit?: string; // Ex: 'cm', 'kg'
}

interface ChoiceQuestion extends BaseQuestion {
  type: 'choice';
  options: string[];
}

interface ChoiceMultipleQuestion extends BaseQuestion {
  type: 'choice-multiple';
  options: string[];
}

interface ChoiceOtherQuestion extends BaseQuestion {
  type: 'choice-other';
  options: string[];
  otherLabel: string;
}

interface TimeListQuestion extends BaseQuestion {
  type: 'time-list';
  maxItems?: number;
}

type Question =
  | TextQuestion
  | NumberQuestion
  | ChoiceQuestion
  | ChoiceMultipleQuestion
  | ChoiceOtherQuestion
  | TimeListQuestion;

type AnswerValue =
  | string
  | number
  | string[]
  | { option: string; other: string }
  | { times: string[] }
  | null;

const SURVEY_VERSION = 'v2'; // Atualizado para v2 com nova estrutura
const LEGACY_STORAGE_KEYS = ['nutriIA_enquete', 'enqueteRespondida', 'nutriIA_enquete_v1'];
// Função para obter a chave de storage específica do usuário E do domínio
const getStorageKey = (username?: string) => {
  const userSuffix = username ? `_${username}` : '';
  // Adicionar sufixo do domínio para evitar conflitos entre localhost e produção
  const domainSuffix = typeof window !== 'undefined' 
    ? `_${window.location.hostname.replace(/\./g, '_')}` 
    : '';
  return `nutriIA_enquete_${SURVEY_VERSION}${userSuffix}${domainSuffix}`;
};
const getStorageFlag = (username?: string) => {
  const userSuffix = username ? `_${username}` : '';
  // Adicionar sufixo do domínio para evitar conflitos entre localhost e produção
  const domainSuffix = typeof window !== 'undefined' 
    ? `_${window.location.hostname.replace(/\./g, '_')}` 
    : '';
  return `nutriIA_enquete_${SURVEY_VERSION}_done${userSuffix}${domainSuffix}`;
};

// Estrutura completa da enquete conforme especificação
const questions: Question[] = [
  // ============================================
  // 1. DADOS FÍSICOS
  // ============================================
  {
    id: 'sexo',
    prompt: 'Qual seu sexo?',
    type: 'choice',
    section: 'Dados Físicos',
    purpose: 'Volume e intensidade de treino',
    options: [
      'Masculino',
      'Feminino',
      'Prefiro não informar',
    ],
  },
  {
    id: 'idade',
    prompt: 'Qual sua idade?',
    type: 'number',
    section: 'Dados Físicos',
    purpose: 'Fórmulas de gasto calórico',
    min: 1,
    max: 120,
  },
  {
    id: 'altura',
    prompt: 'Qual sua altura (cm)?',
    type: 'number',
    section: 'Dados Físicos',
    min: 50,
    max: 250,
    unit: 'cm',
  },
  {
    id: 'peso',
    prompt: 'Qual seu peso atual (kg)?',
    type: 'number',
    section: 'Dados Físicos',
    min: 20,
    max: 300,
    unit: 'kg',
  },

  // ============================================
  // 2. OBJETIVO PRINCIPAL
  // ============================================
  {
    id: 'objetivo',
    prompt: 'Qual seu objetivo atual?',
    type: 'choice',
    section: 'Objetivo Principal',
    purpose: 'Prescrição de treino',
    options: [
      'Perder peso',
      'Ganhar massa muscular',
      'Manter peso',
      'Melhorar saúde geral',
    ],
  },

  // ============================================
  // 3. NÍVEL DE ATIVIDADE
  // ============================================
  {
    id: 'atividade',
    prompt: 'Qual seu nível de atividade diária?',
    type: 'choice',
    section: 'Nível de Atividade',
    purpose: 'Cálculo do fator de atividade',
    options: [
      'Sedentário',
      'Leve',
      'Moderado',
      'Intenso',
      'Atleta',
    ],
  },

  // ============================================
  // 4. SAÚDE E LIMITAÇÕES (IDs legados: restricoes, nao_gosta, prefere)
  // ============================================
  {
    id: 'restricoes',
    prompt: 'Você tem alguma limitação física ou lesão que afete o treino?',
    type: 'choice-multiple',
    section: 'Saúde e Limitações',
    purpose: 'Segurança e adaptação de exercícios',
    options: [
      'Nenhuma',
      'Joelho',
      'Coluna',
      'Ombro',
      'Cardíaca (acompanhamento médico)',
      'Outras',
    ],
  },
  {
    id: 'restricoes_outras',
    prompt: 'Descreva outras limitações (se selecionou "Outras"):',
    type: 'text',
    section: 'Saúde e Limitações',
    placeholder: 'Ex: Tendinite no punho, hérnia de disco controlada...',
  },
  {
    id: 'nao_gosta',
    prompt: 'Exercícios ou modalidades que você prefere evitar:',
    type: 'text',
    section: 'Saúde e Limitações',
    placeholder: 'Ex: Corrida, agachamento livre, crossfit...',
  },
  {
    id: 'prefere',
    prompt: 'Equipamentos ou ambiente disponível para treinar:',
    type: 'choice-multiple',
    section: 'Saúde e Limitações',
    options: [
      'Academia completa',
      'Halteres em casa',
      'Peso corporal',
      'Elásticos',
      'Cardio (esteira/bike)',
      'Parque/ar livre',
    ],
  },

  // ============================================
  // 5. DISPONIBILIDADE E ROTINA DE TREINO
  // ============================================
  {
    id: 'refeicoes_dia',
    prompt: 'Quantos dias por semana você pode treinar? (ID legado: refeicoes_dia)',
    type: 'choice',
    section: 'Rotina de Treino',
    options: [
      '2',
      '3',
      '4',
      '5+',
    ],
  },
  {
    id: 'horarios_refeicoes',
    prompt: 'Horários preferidos para treinar:',
    type: 'time-list',
    section: 'Rotina de Treino',
    maxItems: 6,
  },
  {
    id: 'cozinha',
    prompt: 'Sua rotina de treino é mais:',
    type: 'choice',
    section: 'Rotina de Treino',
    options: [
      'Em casa',
      'Na academia',
      'Mista (casa + academia)',
    ],
  },

  // ============================================
  // 6. TREINO
  // ============================================
  {
    id: 'treina',
    prompt: 'Você treina?',
    type: 'choice',
    section: 'Treino',
    options: [
      'Sim',
      'Não',
    ],
  },
  {
    id: 'frequencia_treino',
    prompt: 'Se sim, quantas vezes por semana?',
    type: 'number',
    section: 'Treino',
    min: 0,
    max: 7,
    unit: 'vezes/semana',
  },
  {
    id: 'nivel_treino',
    prompt: 'Nível de treino:',
    type: 'choice',
    section: 'Treino',
    options: [
      'Iniciante',
      'Intermediário',
      'Avançado',
    ],
  },

  // ============================================
  // 7. SUPLEMENTAÇÃO
  // ============================================
  {
    id: 'usa_suplementos',
    prompt: 'Você usa suplementos?',
    type: 'choice',
    section: 'Suplementação',
    options: [
      'Sim',
      'Não',
    ],
  },
  {
    id: 'quais_suplementos',
    prompt: 'Se sim, quais?',
    type: 'text',
    section: 'Suplementação',
    placeholder: 'Ex: Whey protein, creatina, multivitamínico...',
  },

  // ============================================
  // 8. METAS
  // ============================================
  {
    id: 'meta_peso',
    prompt: 'Qual é sua meta de peso?',
    type: 'number',
    section: 'Metas',
    min: 20,
    max: 300,
    unit: 'kg',
  },
  {
    id: 'prazo_meta',
    prompt: 'Prazo desejado para atingir a meta:',
    type: 'choice',
    section: 'Metas',
    options: [
      '4 semanas',
      '8 semanas',
      '12 semanas',
      'Sem prazo definido',
    ],
  },
];

// Agrupar perguntas por seção para exibição
const sections = questions.reduce<Record<string, Question[]>>((acc, question) => {
  if (!acc[question.section]) {
    acc[question.section] = [];
  }
  acc[question.section].push(question);
  return acc;
}, {});

const baseAnswers = questions.reduce<Record<string, AnswerValue>>((acc, question) => {
  if (question.type === 'number') {
    acc[question.id] = null;
  } else if (question.type === 'choice-multiple') {
    acc[question.id] = [];
  } else if (question.type === 'time-list') {
    acc[question.id] = { times: [] };
  } else {
    acc[question.id] = null;
  }
  return acc;
}, {});

type WelcomeSurveyProps = {
  showCompletedMessage?: boolean;
  onCompleted?: () => void;
};

const WelcomeSurvey: React.FC<WelcomeSurveyProps> = ({ showCompletedMessage = true, onCompleted }) => {
  const { setUser, user } = useUser();
  const { snapshot } = useAuthorization();
  const { path } = useRouter();
  const [step, setStep] = useState(0);
  const [answers, setAnswers] = useState<Record<string, AnswerValue>>(baseAnswers);
  const [showSurvey, setShowSurvey] = useState(false);
  const [showSummary, setShowSummary] = useState(false);
  const [mounted, setMounted] = useState(false);
  const [isChecking, setIsChecking] = useState(true);
  
  // Normalizar path para verificação
  const normalizedPath = !path || path === '' ? '/' : path;
  const isOnWelcomeSurveyPage = normalizedPath === '/welcome-survey';

  // Memoizar chaves de storage para evitar recálculos desnecessários
  const STORAGE_KEY = useMemo(() => getStorageKey(user?.username), [user?.username]);
  const STORAGE_FLAG = useMemo(() => getStorageFlag(user?.username), [user?.username]);

  useEffect(() => {
    setMounted(true);
    return () => setMounted(false);
  }, []);

  useEffect(() => {
    // Verificar se a enquete já foi respondida
    const checkSurveyStatus = () => {
      try {
        setIsChecking(true);
        
        // IMPORTANTE: Só mostrar a enquete se estiver na rota correta
        // Isso evita que apareça sobre outras páginas (como /login)
        if (!isOnWelcomeSurveyPage) {
          logger.debug(`WelcomeSurvey: Não está na rota /welcome-survey, não exibindo (path: ${normalizedPath})`, 'WelcomeSurvey');
          setShowSurvey(false);
          setIsChecking(false);
          return;
        }
        
        const ctx = snapshot.platform.context;
        const eligible = shouldPromptWelcomeSurvey(user ?? undefined, {
          isPlatformSuperAdmin: ctx.isPlatformSuperAdmin,
          isPlatformDeveloper: ctx.isPlatformDeveloper,
        });
        if (!eligible) {
          logger.debug(
            `WelcomeSurvey: perfil não elegível (tenantRole: ${user?.tenantRole}, gymRole: ${user?.gymRole}, academyId: ${user?.academyId})`,
            'WelcomeSurvey',
          );
          setShowSurvey(false);
          setIsChecking(false);
          return;
        }
        
        // Limpar versões antigas apenas se não houver username (compatibilidade)
        if (!user?.username) {
          LEGACY_STORAGE_KEYS.forEach((key) => localStorage.removeItem(key));
          // Limpar também flags antigas sem sufixo de domínio (migração)
          const oldFlag = `nutriIA_enquete_${SURVEY_VERSION}_done`;
          if (localStorage.getItem(oldFlag)) {
            // Se existe flag antiga, migrar para nova chave com domínio
            const newFlag = getStorageFlag();
            localStorage.setItem(newFlag, localStorage.getItem(oldFlag)!);
            localStorage.removeItem(oldFlag);
          }
        }
        const hasAnswered = localStorage.getItem(STORAGE_FLAG);
        const shouldShow = !hasAnswered && isOnWelcomeSurveyPage && eligible;
        logger.debug(
          `WelcomeSurvey: enquete (hasAnswered: ${!!hasAnswered}, shouldShow: ${shouldShow}, eligible: ${eligible}, path: ${normalizedPath})`,
          'WelcomeSurvey',
        );
        setShowSurvey(shouldShow);
      } catch (error) {
        logger.warn('Não foi possível acessar o localStorage', 'WelcomeSurvey', error);
        const ctx = snapshot.platform.context;
        const eligible = shouldPromptWelcomeSurvey(user ?? undefined, {
          isPlatformSuperAdmin: ctx.isPlatformSuperAdmin,
          isPlatformDeveloper: ctx.isPlatformDeveloper,
        });
        setShowSurvey(isOnWelcomeSurveyPage && eligible);
      } finally {
        setIsChecking(false);
      }
    };

    // Aguardar um pouco para garantir que o componente está montado e o DOM está pronto
    if (mounted && typeof window !== 'undefined' && document.body) {
      // Pequeno delay para garantir que tudo está pronto
      const timer = setTimeout(() => {
        checkSurveyStatus();
      }, 100);
      return () => clearTimeout(timer);
    }
  }, [
    user?.username,
    user?.tenantRole,
    user?.gymRole,
    user?.academyId,
    user?.gymId,
    snapshot.platform.context.isPlatformSuperAdmin,
    snapshot.platform.context.isPlatformDeveloper,
    STORAGE_FLAG,
    mounted,
    isOnWelcomeSurveyPage,
    normalizedPath,
  ]);

  // Lógica condicional: algumas perguntas só aparecem se outras foram respondidas
  const shouldShowQuestion = (question: Question): boolean => {
    // Se não treina, não precisa perguntar frequência e nível
    if (question.id === 'frequencia_treino' || question.id === 'nivel_treino') {
      return answers.treina === 'Sim';
    }
    
    // Se não usa suplementos, não precisa perguntar quais
    if (question.id === 'quais_suplementos') {
      return answers.usa_suplementos === 'Sim';
    }
    
    // Se não selecionou "Outras" em restrições, não precisa descrever
    if (question.id === 'restricoes_outras') {
      const restricoes = answers.restricoes as string[] || [];
      return restricoes.includes('Outras');
    }
    
    return true;
  };

  // Filtrar perguntas visíveis
  const visibleQuestions = useMemo(() => {
    return questions.filter(q => shouldShowQuestion(q));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [answers.treina, answers.usa_suplementos, answers.restricoes]);

  // Ajustar step quando perguntas visíveis mudam
  useEffect(() => {
    if (step >= visibleQuestions.length && visibleQuestions.length > 0) {
      setStep(visibleQuestions.length - 1);
    }
  }, [visibleQuestions.length, step]);

  // Encontrar a pergunta atual considerando apenas as visíveis
  const currentQuestion = useMemo(() => {
    if (visibleQuestions.length === 0) return questions[0];
    const validStep = Math.min(step, visibleQuestions.length - 1);
    return visibleQuestions[validStep] || visibleQuestions[0];
  }, [step, visibleQuestions]);

  const currentSection = useMemo(() => {
    const sectionQuestions = (sections[currentQuestion.section] || []).filter(q => shouldShowQuestion(q));
    const sectionIndex = sectionQuestions.findIndex(q => q.id === currentQuestion.id);
    return {
      name: currentQuestion.section,
      current: sectionIndex + 1,
      total: sectionQuestions.length,
    };
  }, [currentQuestion, answers]);

  const handleTextChange = (value: string) => {
    setAnswers((prev) => ({ ...prev, [currentQuestion.id]: value }));
  };

  const handleNumberChange = (value: number) => {
    setAnswers((prev) => ({ ...prev, [currentQuestion.id]: value }));
  };

  const handleChoiceSelect = (value: string) => {
    setAnswers((prev) => ({ ...prev, [currentQuestion.id]: value }));
  };

  const handleChoiceMultipleToggle = (value: string) => {
    setAnswers((prev) => {
      const current = (prev[currentQuestion.id] as string[]) || [];
      if (current.includes(value)) {
        return { ...prev, [currentQuestion.id]: current.filter(v => v !== value) };
      } else {
        return { ...prev, [currentQuestion.id]: [...current, value] };
      }
    });
  };

  const handleChoiceOther = (value: string, other: string) => {
    setAnswers((prev) => ({
      ...prev,
      [currentQuestion.id]: { option: value, other },
    }));
  };

  const handleTimeListAdd = (time: string) => {
    setAnswers((prev) => {
      const current = (prev[currentQuestion.id] as { times: string[] }) || { times: [] };
      if (!current.times.includes(time) && time.trim()) {
        return { ...prev, [currentQuestion.id]: { times: [...current.times, time.trim()] } };
      }
      return prev;
    });
  };

  const handleTimeListRemove = (time: string) => {
    setAnswers((prev) => {
      const current = (prev[currentQuestion.id] as { times: string[] }) || { times: [] };
      return { ...prev, [currentQuestion.id]: { times: current.times.filter(t => t !== time) } };
    });
  };

  const getAnswerForQuestion = (question: Question) => answers[question.id];

  const canProceed = () => {
    if (!shouldShowQuestion(currentQuestion)) {
      return true; // Pode prosseguir se a pergunta não deve ser mostrada
    }

    const value = answers[currentQuestion.id];
    if (value === null || value === undefined) return false;

    if (typeof value === 'string') {
      return value.trim().length > 0;
    }

    if (typeof value === 'number') {
      const numQuestion = currentQuestion as NumberQuestion;
      if (numQuestion.min !== undefined && value < numQuestion.min) return false;
      if (numQuestion.max !== undefined && value > numQuestion.max) return false;
      return true;
    }

    if (Array.isArray(value)) {
      // Para múltipla escolha, pelo menos uma opção deve estar selecionada
      return value.length > 0;
    }

    if (value && typeof value === 'object') {
      if ('times' in value) {
        // Para lista de horários, pelo menos um horário deve estar preenchido
        return (value as { times: string[] }).times.length > 0;
      }
      if ('option' in value) {
        // Para choice-other
        if (currentQuestion.type === 'choice-other') {
          const choiceOther = value as { option: string; other: string };
          if (choiceOther.option === (currentQuestion as ChoiceOtherQuestion).otherLabel) {
            return Boolean(choiceOther.other?.trim());
          }
        }
        return Boolean((value as { option: string }).option);
      }
    }

    return false;
  };

  const goNext = () => {
    if (!canProceed() && shouldShowQuestion(currentQuestion)) return;
    
    if (step >= visibleQuestions.length - 1) {
      finalizeSurvey();
    } else {
      setStep((prev) => prev + 1);
    }
  };

  const goBack = () => {
    setStep((prev) => Math.max(prev - 1, 0));
  };

  const finalizeSurvey = () => {
    // Limpar respostas condicionais não aplicáveis
    const cleanedAnswers: Record<string, AnswerValue> = { ...answers };
    
    if (answers.treina !== 'Sim') {
      cleanedAnswers.frequencia_treino = null;
      cleanedAnswers.nivel_treino = null;
    }
    
    if (answers.usa_suplementos !== 'Sim') {
      cleanedAnswers.quais_suplementos = null;
    }
    
    const restricoes = (answers.restricoes as string[]) || [];
    if (!restricoes.includes('Outras')) {
      cleanedAnswers.restricoes_outras = null;
    }

    const payload = {
      ...cleanedAnswers,
      completedAt: new Date().toISOString(),
      surveyVersion: SURVEY_VERSION,
    };

    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
      localStorage.setItem(STORAGE_FLAG, 'true');
      logger.info('Enquete salva com sucesso', 'WelcomeSurvey');
    } catch (error) {
      logger.error('Não foi possível salvar as respostas da enquete', 'WelcomeSurvey', error);
    }

    // Converter respostas da enquete para o formato do User
    try {
      const genero = (answers.sexo as string) || 'Masculino';
      const generoNormalized = genero === 'Prefiro não informar' ? 'Masculino' : genero;
      
      // Mapear objetivo
      let objetivo: Goal = Goal.MANTER_PESO;
      const objetivoStr = (answers.objetivo as string) || '';
      if (objetivoStr.includes('Perder peso')) {
        objetivo = Goal.PERDER_PESO;
      } else if (objetivoStr.includes('Ganhar massa')) {
        objetivo = Goal.GANHAR_MASSA;
      } else if (objetivoStr.includes('Manter peso')) {
        objetivo = Goal.MANTER_PESO;
      }

      // Atualizar perfil do usuário com dados da enquete
      const updatedUser = {
        ...user,
        idade: (answers.idade as number) || user.idade,
        genero: generoNormalized as 'Masculino' | 'Feminino',
        altura: (answers.altura as number) || user.altura,
        peso: (answers.peso as number) || user.peso,
        objetivo: objetivo,
      };

      // Atualizar contexto primeiro
      setUser(updatedUser);

      // Salvar no banco de dados (IndexedDB) de forma assíncrona
      (async () => {
        try {
          const { saveUser } = await import('../services/databaseService');
          await saveUser(updatedUser);
          logger.info('Dados da enquete salvos no IndexedDB', 'WelcomeSurvey');
        } catch (dbError) {
          logger.error('Erro ao salvar dados da enquete no IndexedDB', 'WelcomeSurvey', dbError);
        }

        // Se o usuário estiver autenticado no Supabase, salvar também lá
        try {
          const { saveUserToSupabase, getSupabaseClient } = await import('../services/supabaseService');
          const supabase = getSupabaseClient();
          const { data: { user: authUser } } = await supabase.auth.getUser();
          
          if (authUser) {
            await saveUserToSupabase(updatedUser);
            logger.info('Dados da enquete salvos no Supabase', 'WelcomeSurvey');
          }
        } catch (supabaseError) {
          // Se falhar ao salvar no Supabase, apenas logar o erro mas não bloquear
          logger.warn('Aviso: Não foi possível salvar dados da enquete no Supabase (continuando com salvamento local)', 'WelcomeSurvey', supabaseError);
        }
      })();

      logger.info('Perfil do usuário atualizado com dados da enquete', 'WelcomeSurvey');
    } catch (error) {
      logger.error('Erro ao atualizar perfil do usuário', 'WelcomeSurvey', error);
    }

    logger.info(`Respostas da Enquete FitCoach.IA: ${JSON.stringify(payload)}`, 'WelcomeSurvey');
    setShowSummary(true);
  };

  const handleFinishSummary = () => {
    setShowSurvey(false);
    setShowSummary(false);
    setTimeout(() => {
      onCompleted?.();
    }, 100);
  };

  // Redirecionar automaticamente se a enquete já foi respondida
  useEffect(() => {
    if (!showSurvey && onCompleted) {
      const timer = setTimeout(() => {
        onCompleted();
      }, 2000);
      return () => clearTimeout(timer);
    }
  }, [showSurvey, onCompleted]);

  if (!showSurvey) {
    if (!showCompletedMessage) {
      return null;
    }
    let savedData: any = null;
    try {
      const stored = localStorage.getItem(STORAGE_KEY);
      if (stored) {
        savedData = JSON.parse(stored);
      }
    } catch (_) {
      savedData = null;
    }

    return (
      <div className="max-w-2xl mx-auto space-y-6 text-center px-6 py-16 bg-white dark:bg-slate-900/60 rounded-2xl shadow-lg border border-emerald-50 dark:border-emerald-500/10">
        <h1 className="text-3xl font-bold text-emerald-600">
          Enquete já respondida
        </h1>
        <p className="text-slate-600 dark:text-slate-300">
          Obrigado! Você já personalizou sua experiência.
        </p>
        <p className="text-sm text-slate-500 dark:text-slate-400">
          Caso queira atualizar suas respostas posteriormente, limpe os dados do aplicativo no navegador.
        </p>
        {onCompleted && (
          <button
            type="button"
            onClick={() => onCompleted()}
            className="mt-6 inline-flex items-center justify-center rounded-full bg-emerald-500 px-6 py-3 font-semibold text-white shadow-lg transition hover:bg-emerald-600 hover:shadow-xl"
          >
            Continuar
          </button>
        )}
      </div>
    );
  }

  // Não renderizar até que a verificação esteja completa e o componente esteja montado
  // Também verificar se estamos no cliente e se document.body existe
  if (!mounted || isChecking || !showSurvey || typeof window === 'undefined' || !document.body) {
    return null;
  }

  const totalQuestions = visibleQuestions.length;
  const currentQuestionNumber = step + 1;

  const surveyContent = (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-emerald-500/20 backdrop-blur-sm p-2 sm:p-4 md:p-6 overflow-y-auto">
      <div className="w-full max-w-2xl bg-white dark:bg-slate-800 rounded-xl sm:rounded-2xl shadow-xl border border-emerald-100 dark:border-slate-700 my-auto max-h-[98vh] sm:max-h-[95vh] flex flex-col">
        <div className="h-2 bg-emerald-100 dark:bg-slate-700 flex-shrink-0">
          <div
            className="h-full bg-emerald-500 transition-all duration-300 ease-out"
            style={{
              width: `${
                ((showSummary ? totalQuestions : currentQuestionNumber) / totalQuestions) * 100
              }%`,
            }}
          />
        </div>

        <div className="px-4 sm:px-6 pt-4 sm:pt-6 text-center flex-shrink-0">
          <h2 className="text-xl sm:text-2xl font-semibold text-emerald-600 dark:text-emerald-400">
            👋 Bem-vindo ao FitCoach.IA
          </h2>
          <p className="mt-2 text-sm text-slate-500 dark:text-slate-400">
            Responda as perguntas para personalizarmos sua experiência!
          </p>
          <div className="mt-2 text-xs text-emerald-600 dark:text-emerald-400 font-medium">
            {currentSection.name} ({currentSection.current}/{currentSection.total})
          </div>
        </div>

        {!showSummary ? (
          <div className="px-4 sm:px-6 py-6 sm:py-8 space-y-4 sm:space-y-6 transition-all duration-300 overflow-y-auto flex-1">
            <div className="text-sm font-semibold text-emerald-500 dark:text-emerald-400">
              Pergunta {currentQuestionNumber}/{totalQuestions}
            </div>

            <h3 className="text-xl font-bold text-slate-700 dark:text-slate-200 text-center">
              {currentQuestion.prompt}
            </h3>

            {currentQuestion.type === 'text' && (
              <input
                type="text"
                placeholder={(currentQuestion as TextQuestion).placeholder}
                value={(getAnswerForQuestion(currentQuestion) as string) || ''}
                onChange={(event) => handleTextChange(event.target.value)}
                className="w-full rounded-xl border border-emerald-200 dark:border-slate-600 px-4 py-3 text-slate-700 dark:text-slate-200 bg-white dark:bg-slate-700 focus:border-emerald-500 focus:outline-none focus:ring-4 focus:ring-emerald-100 dark:focus:ring-emerald-900 transition"
              />
            )}

            {currentQuestion.type === 'number' && (
              <NumberQuestionContent
                question={currentQuestion as NumberQuestion}
                value={(answers[currentQuestion.id] as number) ?? null}
                onChange={(value) => handleNumberChange(value)}
              />
            )}

            {currentQuestion.type === 'choice' && (
              <div className="grid gap-3">
                {(currentQuestion as ChoiceQuestion).options.map((option) => {
                  const selected = answers[currentQuestion.id] === option;
                  return (
                    <button
                      key={option}
                      type="button"
                      onClick={() => handleChoiceSelect(option)}
                      className={`flex w-full items-center justify-between rounded-xl border px-4 py-3 text-left text-sm transition ${
                        selected
                          ? 'border-emerald-500 bg-emerald-50 dark:bg-emerald-900/30 text-emerald-700 dark:text-emerald-300 shadow-md'
                          : 'border-emerald-100 dark:border-slate-600 bg-white dark:bg-slate-700 text-slate-600 dark:text-slate-300 hover:border-emerald-300 hover:bg-emerald-50 dark:hover:bg-slate-600'
                      }`}
                    >
                      <span>{option}</span>
                      <span
                        className={`ml-3 h-4 w-4 rounded-full border-2 transition ${
                          selected
                            ? 'border-emerald-500 bg-emerald-500'
                            : 'border-emerald-200 dark:border-slate-500'
                        }`}
                      />
                    </button>
                  );
                })}
              </div>
            )}

            {currentQuestion.type === 'choice-multiple' && (
              <div className="grid gap-3">
                {(currentQuestion as ChoiceMultipleQuestion).options.map((option) => {
                  const selected = ((answers[currentQuestion.id] as string[]) || []).includes(option);
                  return (
                    <button
                      key={option}
                      type="button"
                      onClick={() => handleChoiceMultipleToggle(option)}
                      className={`flex w-full items-center justify-between rounded-xl border px-4 py-3 text-left text-sm transition ${
                        selected
                          ? 'border-emerald-500 bg-emerald-50 dark:bg-emerald-900/30 text-emerald-700 dark:text-emerald-300 shadow-md'
                          : 'border-emerald-100 dark:border-slate-600 bg-white dark:bg-slate-700 text-slate-600 dark:text-slate-300 hover:border-emerald-300 hover:bg-emerald-50 dark:hover:bg-slate-600'
                      }`}
                    >
                      <span>{option}</span>
                      <span
                        className={`ml-3 h-4 w-4 rounded border-2 transition ${
                          selected
                            ? 'border-emerald-500 bg-emerald-500'
                            : 'border-emerald-200 dark:border-slate-500'
                        }`}
                      >
                        {selected && (
                          <svg className="w-3 h-3 text-white" fill="currentColor" viewBox="0 0 20 20">
                            <path fillRule="evenodd" d="M16.707 5.293a1 1 0 010 1.414l-8 8a1 1 0 01-1.414 0l-4-4a1 1 0 011.414-1.414L8 12.586l7.293-7.293a1 1 0 011.414 0z" clipRule="evenodd" />
                          </svg>
                        )}
                      </span>
                    </button>
                  );
                })}
              </div>
            )}

            {currentQuestion.type === 'choice-other' && (
              <ChoiceOther
                question={currentQuestion as ChoiceOtherQuestion}
                currentValue={answers[currentQuestion.id]}
                onSelect={(value, other) => handleChoiceOther(value, other ?? '')}
              />
            )}

            {currentQuestion.type === 'time-list' && (
              <TimeListQuestionContent
                question={currentQuestion as TimeListQuestion}
                value={(answers[currentQuestion.id] as { times: string[] }) || { times: [] }}
                onAdd={handleTimeListAdd}
                onRemove={handleTimeListRemove}
              />
            )}
          </div>
        ) : (
          <div className="px-4 sm:px-6 py-6 sm:py-10 text-center space-y-4 sm:space-y-6 transition-all duration-300 flex-1">
            <div className="text-4xl">🎉</div>
            <h3 className="text-xl sm:text-2xl font-bold text-emerald-600 dark:text-emerald-400">
              Tudo pronto!
            </h3>
            <p className="text-sm sm:text-base text-slate-600 dark:text-slate-300">
              Com base nas suas respostas, o FitCoach.IA vai montar recomendações personalizadas para você.
            </p>
            <button
              type="button"
              onClick={handleFinishSummary}
              className="inline-flex items-center justify-center rounded-full bg-emerald-500 px-5 sm:px-6 py-2.5 sm:py-3 text-sm sm:text-base font-semibold text-white shadow-lg transition hover:bg-emerald-600 hover:shadow-xl"
            >
              Ver meu plano inicial
            </button>
          </div>
        )}

        {!showSummary && (
          <div className="flex items-center justify-between px-4 sm:px-6 pb-4 sm:pb-6 gap-2 flex-shrink-0 border-t border-slate-200 dark:border-slate-700 pt-4 sm:pt-6">
            <button
              type="button"
              onClick={goBack}
              disabled={step === 0}
              className="text-xs sm:text-sm font-semibold text-emerald-500 dark:text-emerald-400 transition disabled:text-slate-300 dark:disabled:text-slate-600 disabled:cursor-not-allowed px-2 sm:px-0"
            >
              ← Voltar
            </button>
            <button
              type="button"
              onClick={goNext}
              disabled={!canProceed() && shouldShowQuestion(currentQuestion)}
              className="inline-flex items-center justify-center rounded-full bg-emerald-500 px-4 sm:px-6 py-2 text-xs sm:text-sm font-semibold text-white shadow-md transition hover:bg-emerald-600 hover:shadow-lg disabled:bg-emerald-200 dark:disabled:bg-emerald-800 disabled:cursor-not-allowed disabled:shadow-none"
            >
              {step >= visibleQuestions.length - 1 ? 'Enviar →' : 'Próximo →'}
            </button>
          </div>
        )}
      </div>
    </div>
  );

  // Verificar novamente se estamos no cliente e se document.body existe
  if (typeof window === 'undefined' || !document.body) {
    logger.warn('WelcomeSurvey: document.body não está disponível', 'WelcomeSurvey');
    return null;
  }

  // Usar createPortal apenas se o body estiver disponível
  try {
    const portal = createPortal(surveyContent, document.body);
    logger.debug(`WelcomeSurvey: Portal criado com sucesso (mounted: ${mounted}, isChecking: ${isChecking}, showSurvey: ${showSurvey})`, 'WelcomeSurvey');
    return portal;
  } catch (error) {
    logger.error('Erro ao criar portal para WelcomeSurvey', 'WelcomeSurvey', error);
    // Em caso de erro, tentar renderizar diretamente (pode causar problemas de layout)
    // Mas é melhor do que não renderizar nada
    console.error('WelcomeSurvey: Erro ao criar portal, renderizando diretamente', error);
    return surveyContent;
  }
};

// Componente para perguntas numéricas
const NumberQuestionContent: React.FC<{
  question: NumberQuestion;
  value: number | null;
  onChange: (value: number) => void;
}> = ({ question, value, onChange }) => {
  const [inputValue, setInputValue] = useState(value?.toString() || '');

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const val = e.target.value;
    setInputValue(val);
    const num = parseFloat(val);
    if (!isNaN(num)) {
      onChange(num);
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex items-center gap-4">
        <input
          type="number"
          min={question.min}
          max={question.max}
          value={inputValue}
          onChange={handleChange}
          placeholder={`Ex: ${question.min || 0}`}
          className="w-full rounded-xl border border-emerald-200 dark:border-slate-600 px-4 py-3 text-slate-700 dark:text-slate-200 bg-white dark:bg-slate-700 focus:border-emerald-500 focus:outline-none focus:ring-4 focus:ring-emerald-100 dark:focus:ring-emerald-900 transition"
        />
        {question.unit && (
          <span className="text-sm font-medium text-slate-600 dark:text-slate-400 whitespace-nowrap">
            {question.unit}
          </span>
        )}
      </div>
      {question.min !== undefined && question.max !== undefined && (
        <div className="text-xs text-slate-500 dark:text-slate-400 text-center">
          Entre {question.min} e {question.max} {question.unit || ''}
        </div>
      )}
    </div>
  );
};

// Componente para lista de horários
const TimeListQuestionContent: React.FC<{
  question: TimeListQuestion;
  value: { times: string[] };
  onAdd: (time: string) => void;
  onRemove: (time: string) => void;
}> = ({ question, value, onAdd, onRemove }) => {
  const [newTime, setNewTime] = useState('');

  const handleAdd = () => {
    if (newTime.trim()) {
      onAdd(newTime);
      setNewTime('');
    }
  };

  const handleKeyPress = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter') {
      e.preventDefault();
      handleAdd();
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex gap-2">
        <input
          type="time"
          value={newTime}
          onChange={(e) => setNewTime(e.target.value)}
          onKeyPress={handleKeyPress}
          className="flex-1 rounded-xl border border-emerald-200 dark:border-slate-600 px-4 py-3 text-slate-700 dark:text-slate-200 bg-white dark:bg-slate-700 focus:border-emerald-500 focus:outline-none focus:ring-4 focus:ring-emerald-100 dark:focus:ring-emerald-900 transition"
        />
        <button
          type="button"
          onClick={handleAdd}
          disabled={!newTime.trim() || (question.maxItems && value.times.length >= question.maxItems)}
          className="px-4 py-3 rounded-xl bg-emerald-500 text-white font-semibold hover:bg-emerald-600 transition disabled:bg-emerald-200 dark:disabled:bg-emerald-800 disabled:cursor-not-allowed"
        >
          Adicionar
        </button>
      </div>
      {value.times.length > 0 && (
        <div className="space-y-2">
          <div className="text-sm font-medium text-slate-600 dark:text-slate-400">
            Horários adicionados:
          </div>
          <div className="flex flex-wrap gap-2">
            {value.times.map((time, index) => (
              <div
                key={index}
                className="flex items-center gap-2 px-3 py-2 bg-emerald-50 dark:bg-emerald-900/30 rounded-lg text-sm text-emerald-700 dark:text-emerald-300"
              >
                <span>{time}</span>
                <button
                  type="button"
                  onClick={() => onRemove(time)}
                  className="text-emerald-600 dark:text-emerald-400 hover:text-emerald-800 dark:hover:text-emerald-200"
                >
                  ×
                </button>
              </div>
            ))}
          </div>
        </div>
      )}
      {question.maxItems && value.times.length >= question.maxItems && (
        <p className="text-xs text-amber-600 dark:text-amber-400">
          Máximo de {question.maxItems} horários atingido
        </p>
      )}
    </div>
  );
};

// Componente para choice-other (mantido da versão anterior)
const ChoiceOther: React.FC<{
  question: ChoiceOtherQuestion;
  currentValue: AnswerValue;
  onSelect: (value: string, other?: string) => void;
}> = ({ question, currentValue, onSelect }) => {
  const isOtherSelected =
    currentValue && typeof currentValue === 'object' && 'option' in currentValue
      ? currentValue.option === question.otherLabel
      : false;
  const selectedValue =
    typeof currentValue === 'string'
      ? currentValue
      : currentValue && typeof currentValue === 'object' && 'option' in currentValue
        ? currentValue.option
        : '';
  const otherText =
    currentValue && typeof currentValue === 'object' && 'other' in currentValue && currentValue.other
      ? currentValue.other
      : '';

  return (
    <div className="space-y-4">
      <div className="grid gap-3">
        {question.options.map((option) => {
          const selected = selectedValue === option;
          return (
            <button
              key={option}
              type="button"
              onClick={() => onSelect(option)}
              className={`flex w-full items-center justify-between rounded-xl border px-4 py-3 text-left text-sm transition ${
                selected
                  ? 'border-emerald-500 bg-emerald-50 dark:bg-emerald-900/30 text-emerald-700 dark:text-emerald-300 shadow-md'
                  : 'border-emerald-100 dark:border-slate-600 bg-white dark:bg-slate-700 text-slate-600 dark:text-slate-300 hover:border-emerald-300 hover:bg-emerald-50 dark:hover:bg-slate-600'
              }`}
            >
              <span>{option}</span>
              <span
                className={`ml-3 h-4 w-4 rounded-full border-2 transition ${
                  selected ? 'border-emerald-500 bg-emerald-500' : 'border-emerald-200 dark:border-slate-500'
                }`}
              />
            </button>
          );
        })}
      </div>

      <div className="space-y-3 rounded-xl border border-emerald-100 dark:border-slate-600 bg-white dark:bg-slate-700 p-4">
        <button
          type="button"
          onClick={() => onSelect(question.otherLabel, otherText)}
          className={`flex w-full items-center justify-between rounded-lg border px-4 py-3 text-left text-sm transition ${
            isOtherSelected
              ? 'border-emerald-500 bg-emerald-50 dark:bg-emerald-900/30 text-emerald-700 dark:text-emerald-300 shadow-md'
              : 'border-transparent text-slate-600 dark:text-slate-300 hover:border-emerald-300 hover:bg-emerald-50 dark:hover:bg-slate-600'
          }`}
        >
          <span>{question.otherLabel}</span>
          <span
            className={`ml-3 h-4 w-4 rounded-full border-2 transition ${
              isOtherSelected
                ? 'border-emerald-500 bg-emerald-500'
                : 'border-emerald-200 dark:border-slate-500'
            }`}
          />
        </button>
        {isOtherSelected && (
          <input
            type="text"
            value={otherText}
            onChange={(event) => onSelect(question.otherLabel, event.target.value)}
            placeholder="Descreva"
            className="w-full rounded-lg border border-emerald-200 dark:border-slate-600 px-3 py-2 text-sm text-slate-600 dark:text-slate-200 bg-white dark:bg-slate-800 focus:border-emerald-500 focus:outline-none focus:ring-4 focus:ring-emerald-100 dark:focus:ring-emerald-900 transition"
          />
        )}
      </div>
    </div>
  );
};

export default WelcomeSurvey;







