/**
 * IA opcional — somente alunos com BYOK individual.
 */
import React from 'react';
import { Card } from './ui/Card';
import { Button } from './ui/Button';
import { useRouter } from '../hooks/useRouter';
import {
  STUDENT_AI_ACCOUNT_ACCESS_BLOCKED,
  STUDENT_AI_NOT_AUTHENTICATED,
  STUDENT_AI_NOT_STUDENT,
  studentAiPolicyUserMessage,
} from '../services/studentAiPolicyErrors';

interface StudentAiPolicyPromptProps {
  code?: string;
  message?: string;
  featureLabel?: string;
  /** Modal do FAB do coach: copy mais enxuta, sem repetir blocos técnicos. */
  variant?: 'standard' | 'coachModal';
  /** Ex.: fechar overlay do FAB após ir para Minha IA. */
  onDismiss?: () => void;
}

const FINE_PRINT =
  'A IA é opcional: treinos, histórico e evolução continuam normais sem ela. O uso depende da sua chave Gemini; limites e eventuais custos ficam na sua conta Google. Academia e personal não pagam esse consumo. Voz ao vivo (Gemini Live) não está disponível no BYOK nesta versão.';

function showsActivationFlow(code?: string): boolean {
  if (!code) return true;
  if (code === STUDENT_AI_NOT_AUTHENTICATED) return false;
  if (code === STUDENT_AI_ACCOUNT_ACCESS_BLOCKED) return false;
  return true;
}

function activationGuidance(code?: string): string {
  if (code === STUDENT_AI_NOT_STUDENT) {
    return 'Se você é aluno e esta mensagem apareceu, seu perfil pode ainda não estar reconhecido no servidor. Saia e entre de novo ou fale com a academia. Você também pode abrir Minha IA para conferir o status.';
  }
  return 'Em Minha IA, em poucos passos: confirme a adesão, cadastre sua chave e teste a conexão. O chat só libera depois que o servidor validar adesão, chave e perfil de aluno — salvar a chave sozinha não abre o chat automaticamente.';
}

export const StudentAiPolicyPrompt: React.FC<StudentAiPolicyPromptProps> = ({
  code,
  message,
  featureLabel = 'Inteligência Artificial',
  variant = 'standard',
  onDismiss,
}) => {
  const { navigate } = useRouter();
  const reason = message ?? (code ? studentAiPolicyUserMessage(code) : 'IA indisponível no momento.');
  const isCoachModal = variant === 'coachModal';
  const title =
    isCoachModal && featureLabel === 'Coach de treino'
      ? 'Ativar meu Coach Virtual'
      : `${featureLabel} (opcional)`;

  const goActivation = () => {
    if (typeof window !== 'undefined') {
      window.location.hash = '#/minha-ia?wizard=1';
    } else {
      navigate('/minha-ia');
    }
    onDismiss?.();
  };

  return (
    <Card
      className={`my-4 border border-slate-200 dark:border-slate-700 !translate-y-0 hover:!translate-y-0 ${
        isCoachModal ? 'border-0 shadow-none my-2' : ''
      }`}
    >
      <div className="p-6 space-y-3">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-white">{title}</h3>

        <p className="text-sm text-slate-700 dark:text-slate-300">{reason}</p>

        {showsActivationFlow(code) && (
          <p className="text-sm text-slate-600 dark:text-slate-400">{activationGuidance(code)}</p>
        )}

        <p className="text-xs text-slate-500 dark:text-slate-500">{FINE_PRINT}</p>

        {code === STUDENT_AI_NOT_AUTHENTICATED ? (
          <Button type="button" onClick={() => navigate('/login')}>
            Fazer login
          </Button>
        ) : showsActivationFlow(code) ? (
          <Button type="button" onClick={goActivation}>
            {isCoachModal ? 'Ir para Minha IA' : 'Ativar meu Coach Virtual'}
          </Button>
        ) : null}
      </div>
    </Card>
  );
};