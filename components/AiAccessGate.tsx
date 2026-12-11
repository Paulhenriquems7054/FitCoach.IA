/**
 * Gate de IA — Fase IA-A.1: somente aluno + adesão de sessão + BYOK individual.
 */
import React, { useEffect, useState } from 'react';
import { useUser } from '../context/UserContext';
import { usePlatformAuthorization } from '../hooks/usePlatformAuthorization';
import { getStudentAiEligibility } from '../services/invokeAiWithPolicy';
import { isEligibleStudentForIndividualAi } from '../services/studentAiProfile';
import { StudentAiPolicyPrompt } from './StudentAiPolicyPrompt';

interface AiAccessGateProps {
  feature: 'chat' | 'voice' | 'vision' | 'plan';
  children: React.ReactNode;
}

const FEATURE_LABEL: Record<AiAccessGateProps['feature'], string> = {
  chat: 'Chat com IA',
  voice: 'Voz com IA',
  vision: 'Análise de imagem com IA',
  plan: 'Planos com IA',
};

export const AiAccessGate: React.FC<AiAccessGateProps> = ({ feature, children }) => {
  const { user } = useUser();
  const platformAuth = usePlatformAuthorization();
  const [allowed, setAllowed] = useState<boolean | null>(null);
  const [blockCode, setBlockCode] = useState<string | undefined>();
  const [blockMessage, setBlockMessage] = useState<string | undefined>();

  useEffect(() => {
    const check = async () => {
      if (platformAuth.loading) {
        setAllowed(false);
        return;
      }

      if (!user?.id) {
        setAllowed(false);
        setBlockCode('STUDENT_AI_NOT_AUTHENTICATED');
        return;
      }

      if (!isEligibleStudentForIndividualAi(user)) {
        setAllowed(false);
        setBlockCode('STUDENT_AI_NOT_STUDENT');
        return;
      }

      const eligibility = await getStudentAiEligibility();
      setAllowed(eligibility.allowed);
      setBlockCode(eligibility.code);
      setBlockMessage(eligibility.message);
    };

    check();
  }, [user, platformAuth.loading, platformAuth.ready, feature]);

  if (allowed === null) return null;

  if (!allowed) {
    return (
      <StudentAiPolicyPrompt
        code={blockCode}
        message={blockMessage}
        featureLabel={FEATURE_LABEL[feature]}
      />
    );
  }

  return <>{children}</>;
};