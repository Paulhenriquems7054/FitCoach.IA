/**
 * IA opcional — somente alunos com BYOK individual.
 */
import React from 'react';
import { Card } from './ui/Card';
import { Button } from './ui/Button';
import { useRouter } from '../hooks/useRouter';
import { studentAiPolicyUserMessage } from '../services/studentAiPolicyErrors';

interface StudentAiPolicyPromptProps {
  code?: string;
  message?: string;
  featureLabel?: string;
}

export const StudentAiPolicyPrompt: React.FC<StudentAiPolicyPromptProps> = ({
  code,
  message,
  featureLabel = 'Inteligência Artificial',
}) => {
  const { navigate } = useRouter();
  const text = message ?? (code ? studentAiPolicyUserMessage(code) : 'IA indisponível.');

  return (
    <Card className="my-4 border border-slate-200 dark:border-slate-700 !translate-y-0 hover:!translate-y-0">
      <div className="p-6 space-y-4">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-white">
          {featureLabel} (opcional)
        </h3>
        <p className="text-sm text-slate-600 dark:text-slate-400">{text}</p>
        <p className="text-xs text-slate-500 dark:text-slate-500">
          A IA não é obrigatória para treinos, histórico ou evolução. O uso utiliza sua chave
          pessoal do Google Gemini; limites e eventuais custos seguem sua conta Google. Academia e
          personal não são responsáveis por esse consumo. Voz ao vivo (Gemini Live) não está
          disponível no BYOK nesta versão.
        </p>
        <p className="text-sm text-slate-600 dark:text-slate-400">
          Conclua a ativação em três passos na página Minha IA — obter chave, configurar e testar a
          conexão.
        </p>
        <Button
          type="button"
          onClick={() => {
            if (typeof window !== 'undefined') {
              window.location.hash = '#/minha-ia?wizard=1';
            } else {
              navigate('/minha-ia');
            }
          }}
        >
          Ativar meu Coach Virtual
        </Button>
      </div>
    </Card>
  );
};