/**
 * FASE 049-E — Renderização de páginas autenticadas com PermissionGuard.
 */

import React, { lazy, Suspense } from 'react';
import { PermissionGuard } from '../components/guards';
import { useAuthorization } from '../context/AuthorizationContext';
import { useHomeNavigation } from '../hooks/useHomeNavigation';
import { isDemoSeedEnvironmentAllowed } from '../utils/demoSeedGuard';
import { normalizeRoutePath } from './normalizeRoutePath';
import { Alert } from '../components/ui/Alert';
import { Card } from '../components/ui/Card';

const HomePage = lazy(() => import('../pages/HomePage'));
const ReportsPage = lazy(() => import('../pages/ReportsPage'));
const ChallengesPage = lazy(() => import('../pages/ChallengesPage'));
const LibraryPage = lazy(() => import('../pages/LibraryPage'));
const ProfilePage = lazy(() => import('../pages/ProfilePage'));
const SettingsPage = lazy(() => import('../pages/SettingsPage'));
const AiCredentialsPage = lazy(() => import('../pages/AiCredentialsPage'));
const WellnessPlanPage = lazy(() => import('../pages/WellnessPlanPage'));
const AnalysisPage = lazy(() => import('../pages/AnalysisPage'));
const PrivacyPage = lazy(() => import('../pages/PrivacyPage'));
const ProfessionalDashboardPage = lazy(() => import('../pages/ProfessionalDashboardPage'));
const GymAdminPage = lazy(() => import('../pages/GymAdminPage'));
const StudentManagementPage = lazy(() => import('../pages/StudentManagementPage'));
const TrainerWorkoutPage = lazy(() => import('../pages/TrainerWorkoutPage'));
const AdminDashboardPage = lazy(() => import('../pages/AdminDashboardPage'));
const PlatformProvisionCompanyPage = lazy(() => import('../pages/PlatformProvisionCompanyPage'));
const ClaimAcademyPage = lazy(() => import('../pages/ClaimAcademyPage'));
const PermissionsManagementPage = lazy(() => import('../pages/PermissionsManagementPage'));
const PremiumPage = lazy(() => import('../pages/PremiumPage'));
const StudentAiPlansPage = lazy(() => import('../pages/StudentAiPlansPage'));
const AcademyJoinPage = lazy(() => import('../pages/AcademyJoinPage'));
const ActivationSuccessPage = lazy(() => import('../pages/ActivationSuccessPage'));
const SubscriptionStatusScreen = lazy(() => import('../pages/SubscriptionStatusScreen'));
const ChangePlanPage = lazy(() => import('../pages/ChangePlanPage'));
const CreateDefaultUsersPage = lazy(() => import('../pages/CreateDefaultUsersPage'));
const CalendarPage = lazy(() => import('../pages/CalendarPage'));
const BillingPage = lazy(() => import('../pages/BillingPage'));
const PlansPage = lazy(() => import('../pages/PlansPage'));
const PreconfiguredWorkoutsPage = lazy(() => import('../pages/PreconfiguredWorkoutsPage'));

const PageFallback = () => (
  <div className="p-8 text-center text-slate-500 text-sm">Carregando página…</div>
);

export interface AppAuthenticatedPagesProps {
  normalizedPath: string;
}

export const AppAuthenticatedPages: React.FC<AppAuthenticatedPagesProps> = ({
  normalizedPath,
}) => {
  const { snapshot, loading, hatInvalid } = useAuthorization();
  const canonical = normalizeRoutePath(normalizedPath);
  const demoSeedAllowed = isDemoSeedEnvironmentAllowed();

  useHomeNavigation(canonical, snapshot, loading);

  const renderInner = () => {
    switch (canonical) {
      case '/reports':
        return <ReportsPage />;
      case '/desafios':
        return <ChallengesPage />;
      case '/biblioteca':
        return <LibraryPage />;
      case '/perfil':
        return <ProfilePage />;
      case '/configuracoes':
        return <SettingsPage />;
      case '/configuracoes/ia':
      case '/minha-ia':
        return <AiCredentialsPage />;
      case '/wellness':
        return <WellnessPlanPage />;
      case '/analysis':
        return <AnalysisPage />;
      case '/privacy':
        return <PrivacyPage />;
      case '/professional':
        return <ProfessionalDashboardPage />;
      case '/gym-admin':
        return <GymAdminPage />;
      case '/student-management':
        return <StudentManagementPage />;
      case '/trainer-workout':
        return <TrainerWorkoutPage />;
      case '/admin-dashboard':
        return <AdminDashboardPage />;
      case '/platform-provision-company':
      case '/painel-master':
        return <PlatformProvisionCompanyPage />;
      case '/claim-academy':
        return <ClaimAcademyPage />;
      case '/permissions':
        return <PermissionsManagementPage />;
      case '/premium':
        return <PremiumPage />;
      case '/student-ai-plans':
        return <StudentAiPlansPage />;
      case '/activation':
      case '/academy-join':
        return <AcademyJoinPage />;
      case '/activation-success':
        return <ActivationSuccessPage />;
      case '/subscription-status':
        return <SubscriptionStatusScreen />;
      case '/change-plan':
        return <ChangePlanPage />;
      case '/create-default-users':
        if (!demoSeedAllowed) {
          return (
            <Card>
              <p className="text-slate-700 dark:text-slate-300 text-sm p-6">
                Seed de usuários demo indisponível fora de Supabase local / modo desenvolvimento.
              </p>
            </Card>
          );
        }
        return <CreateDefaultUsersPage />;
      case '/calendar':
        return <CalendarPage />;
      case '/billing':
        return <BillingPage />;
      case '/plans':
        return <PlansPage />;
      case '/treinos-pre-configurados':
        return <PreconfiguredWorkoutsPage />;
      case '/home':
      case '/':
      default:
        return (
          <>
            {hatInvalid && (
              <div className="max-w-3xl mx-auto px-4 pt-4">
                <Card>
                  <Alert type="warning" title="Selecione o contexto">
                    Sua preferência de contexto não é mais válida. Use o seletor no topo para
                    escolher o perfil de trabalho.
                  </Alert>
                </Card>
              </div>
            )}
            {snapshot.studentArea.limitedMode && (
              <div className="max-w-3xl mx-auto px-4 pt-4">
                <Card>
                  <Alert type="warning" title="Modo limitado">
                    {snapshot.studentArea.limitedReason ??
                      'Autorização temporariamente indisponível. Funcionalidades sensíveis e IA permanecem bloqueadas.'}
                  </Alert>
                </Card>
              </div>
            )}
            <HomePage />
          </>
        );
    }
  };

  return (
    <PermissionGuard path={canonical} demoSeedAllowed={demoSeedAllowed}>
      <Suspense fallback={<PageFallback />}>{renderInner()}</Suspense>
    </PermissionGuard>
  );
};