
import React, { useState } from 'react';
import Header from '../Header';
import Sidebar from './Sidebar.tsx';
import { useOnlineStatus } from '../../hooks/useOnlineStatus';
import { useI18n } from '../../context/I18nContext';
import { TrainingCoachAssistant } from '../chatbot/TrainingCoachAssistant.tsx';
import { useAutoLogout } from '../../hooks/useAutoLogout';
import { AccessBlockChecker } from '../AccessBlockChecker';
import { TrialExpiredChecker } from '../TrialExpiredChecker';
import { TrialExpiredPaywall } from '../TrialExpiredPaywall';
import { AiTrialCounter } from '../AiTrialCounter';
import { useUser } from '../../context/UserContext';
import { getAccountType } from '../../utils/accountType';
import { isCoachUiVisible, isEligibleStudentForIndividualAi } from '../../services/studentAiProfile';
import { getStudentAiEligibility } from '../../services/invokeAiWithPolicy';
import { getSupabaseClient } from '../../services/supabaseService';

export const Layout: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [coachAssistantOpen, setCoachAssistantOpen] = useState(false);
  const isOnline = useOnlineStatus();
  const { t } = useI18n();
  const { user } = useUser();
  
  // Logout automático após 30 minutos de inatividade
  useAutoLogout(30);

  // Se o aluno está bloqueado, não renderizar o layout normal
  const isBlocked = user.gymRole === 'student' && user.accessBlocked;
  const accountType = getAccountType(user);
  
  /** Perfil aluno elegível ao Coach (FAB visível); chat só com BYOK + opt-in (IA-A.1). */
  const [hasCompanyStudentLink, setHasCompanyStudentLink] = React.useState(false);
  const showCoachForStudent =
    Boolean(user?.id) &&
    (isCoachUiVisible(user) || hasCompanyStudentLink);
  const [hasAiAccess, setHasAiAccess] = React.useState(false);
  const [aiBlockCode, setAiBlockCode] = React.useState<string | undefined>();
  const [aiBlockMessage, setAiBlockMessage] = React.useState<string | undefined>();

  React.useEffect(() => {
    let cancelled = false;
    const loadCompanyLinks = async () => {
      if (!user?.id) {
        setHasCompanyStudentLink(false);
        return;
      }
      try {
        const supabase = getSupabaseClient();
        const { data, error } = await supabase.rpc('get_user_company_links');
        if (cancelled || error || !data || typeof data !== 'object') {
          if (!cancelled) setHasCompanyStudentLink(false);
          return;
        }
        const row = data as { ok?: boolean; licenses?: unknown[] };
        const licenses = Array.isArray(row.licenses) ? row.licenses : [];
        setHasCompanyStudentLink(Boolean(row.ok) && licenses.length > 0);
      } catch {
        if (!cancelled) setHasCompanyStudentLink(false);
      }
    };
    void loadCompanyLinks();
    return () => {
      cancelled = true;
    };
  }, [user?.id]);

  React.useEffect(() => {
    const checkAiAccess = async () => {
      if (!showCoachForStudent) {
        setHasAiAccess(false);
        setAiBlockCode(undefined);
        setAiBlockMessage(undefined);
        return;
      }
      try {
        const eligibility = await getStudentAiEligibility();
        setHasAiAccess(eligibility.allowed);
        setAiBlockCode(eligibility.code);
        setAiBlockMessage(eligibility.message);
      } catch {
        setHasAiAccess(false);
        setAiBlockCode(undefined);
        setAiBlockMessage(undefined);
      }
    };

    checkAiAccess();
    const interval = setInterval(checkAiAccess, 60000);
    return () => clearInterval(interval);
  }, [user, showCoachForStudent]);

  return (
    <div className="min-h-screen text-slate-800 dark:text-slate-200 transition-colors duration-300">
      {/* Skip link para acessibilidade */}
      <a href="#main-content" className="skip-link">
        Pular para conteúdo principal
      </a>
      
      {!isOnline && !isBlocked && (
        <div className="bg-amber-500 dark:bg-amber-600 text-white text-center py-2 px-4 text-sm font-semibold flex items-center justify-center gap-2" role="alert" aria-live="polite">
          <svg className="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
            <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M18.364 5.636a9 9 0 010 12.728m0 0l-2.829-2.829m2.829 2.829L21 21M15.536 8.464a5 5 0 010 7.072m0 0l-2.829-2.829m-4.243 2.829a4.978 4.978 0 01-1.414-2.83m-1.414 5.658a9 9 0 01-2.167-9.238m7.824 2.167a1 1 0 111.414 1.414m-1.414-1.414L3 3m8.293 8.293l1.414 1.414" />
          </svg>
          <span>Modo Offline Ativo - Funcionalidades básicas disponíveis</span>
        </div>
      )}
      <AccessBlockChecker />
      <TrialExpiredChecker />
      {/* Paywall obrigatório para alunos quando trial de IA expira */}
      <TrialExpiredPaywall />
      {!isBlocked && (
        <div className="flex flex-col w-full">
          <Sidebar open={sidebarOpen} setOpen={setSidebarOpen} />
          <div className="flex flex-col flex-1 w-full">
            <Header onMenuToggle={() => setSidebarOpen(true)} sidebarOpen={sidebarOpen} />
            <main id="main-content" className="flex-1 relative focus:outline-none" tabIndex={-1}>
              <div className="py-4 px-2 sm:py-6 sm:px-4 md:py-8 md:px-6 lg:px-8 animate-fade-in animate-slide-up max-w-full overflow-x-hidden">
                  {/* Contador de trial de IA (apenas para alunos) */}
                  {user.tenantRole === 'student' && <AiTrialCounter />}
                  {children}
              </div>
            </main>
          </div>
        </div>
      )}
      {/* Coach: ícone para aluno elegível; uso do chat exige política BYOK (hasAiAccess). */}
      {!isBlocked && showCoachForStudent && (
        <TrainingCoachAssistant
          isOpen={coachAssistantOpen}
          onOpen={() => setCoachAssistantOpen(true)}
          onClose={() => setCoachAssistantOpen(false)}
          chatAllowed={hasAiAccess}
          policyBlockCode={aiBlockCode}
          policyBlockMessage={aiBlockMessage}
        />
      )}
    </div>
  );
};
