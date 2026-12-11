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
    <Card className="my-4 border border-slate-200 dark:border-slate-700">
      <div className="p-6 space-y-4">
        <h3 className="text-lg font-semibold text-slate-900 dark:text-white">
          {featureLabel} (opcional)
        </h3>
        <p className="text-sm text-slate-600 dark:text-slate-400">{text}</p>
        <p className="text-xs text-slate-500 dark:text-slate-500">
          A IA não é obrigatória para treinos, histórico ou evolução. O uso utiliza sua chave
          pessoal do Google Gemini; custos podem ser cobrados na sua conta Google conforme as
          configurações do provedor. Academia e personal não são responsáveis por esse consumo.
        </p>
        <Button type="button" onClick={() => navigate('/configuracoes/ia')}>
          Configurar Minha IA
        </Button>
      </div>
    </Card>
  );
};