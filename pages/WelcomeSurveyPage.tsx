import React, { useEffect, useMemo } from 'react';
import WelcomeSurvey from '../components/WelcomeSurvey';
import { Logo } from '../components/Logo';
import { useUser } from '../context/UserContext';
import { useAuthorization } from '../context/AuthorizationContext';
import { shouldPromptWelcomeSurvey } from '../utils/welcomeSurveyEligibility';
import { isWelcomeSurveyCompleted } from '../utils/welcomeSurveyStorage';
import { usePendingCompanyAdminClaim } from '../hooks/usePendingCompanyAdminClaim';

const WelcomeSurveyPage: React.FC = () => {
  const { user } = useUser();
  const { snapshot } = useAuthorization();
  const pendingClaim = usePendingCompanyAdminClaim(
    typeof user?.id === 'string' ? user.id : undefined,
    !!user,
  );

  const eligible = useMemo(() => {
    if (!user) {
      return false;
    }
    const ctx = snapshot.platform.context;
    return shouldPromptWelcomeSurvey(user, {
      isPlatformSuperAdmin: ctx.isPlatformSuperAdmin,
      isPlatformDeveloper: ctx.isPlatformDeveloper,
      pendingCompanyAdminClaim: pendingClaim.ready && pendingClaim.needsClaim,
    });
  }, [user, snapshot.platform.context, pendingClaim.ready, pendingClaim.needsClaim]);

  useEffect(() => {
    if (user && pendingClaim.ready && pendingClaim.needsClaim) {
      window.location.hash = '#/claim-academy';
      return;
    }
    if (user && isWelcomeSurveyCompleted(user)) {
      window.location.hash = '#/';
      return;
    }
    if (user && pendingClaim.ready && !eligible) {
      window.location.hash = '#/';
    }
  }, [user, eligible, pendingClaim.ready, pendingClaim.needsClaim]);

  const handleSurveyCompleted = () => {
    // Após completar a enquete, redirecionar para a home
    window.location.hash = '#/';
  };

  if (user && !eligible) {
    return null;
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-emerald-600 via-slate-900 to-slate-900">
      {/* Header com Logo e Nome do App */}
      <div className="pt-8 pb-4 px-4 text-center">
        <div className="flex items-center justify-center gap-3 mb-2">
          <Logo size="lg" />
          <h1 className="text-3xl md:text-4xl lg:text-5xl font-extrabold tracking-tight">
            <span className="text-emerald-400 drop-shadow-lg">FitCoach</span>
            <span className="text-white drop-shadow-lg">.IA</span>
          </h1>
        </div>
        <p className="text-emerald-200 text-sm md:text-base mt-2">
          Seu Coach de Treino Inteligente
        </p>
      </div>
      <WelcomeSurvey showCompletedMessage={false} onCompleted={handleSurveyCompleted} />
    </div>
  );
};

export default WelcomeSurveyPage;


