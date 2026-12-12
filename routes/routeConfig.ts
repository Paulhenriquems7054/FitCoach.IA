/**
 * FASE 049-C — Matriz oficial rota × política (fonte única para guards e futura Sidebar).
 * Integração App.tsx/Sidebar: fase 049-E.
 */

import type { RouteDefinition } from './routeTypes';

export const LEGACY_NUTRITION_REDIRECTS = ['/generator', '/analyzer', '/smart-meal'] as const;

export const ROUTE_DEFINITIONS: RouteDefinition[] = [
  { path: '/landing', page: 'LandingPage', policy: 'public' },
  { path: '/presentation', page: 'VideoPresentationPage', policy: 'public' },
  { path: '/login', page: 'LoginPage', policy: 'public' },
  { path: '/premium', page: 'PremiumPage', policy: 'public' },

  { path: '/', page: 'HomePage', policy: 'authenticated_supabase', notes: 'Home resolvida na 049-D' },
  { path: '/home', page: 'HomePage', policy: 'authenticated_supabase', aliases: [] },

  { path: '/wellness', page: 'WellnessPlanPage', policy: 'authenticated_supabase' },
  { path: '/biblioteca', page: 'LibraryPage', policy: 'authenticated_supabase' },
  { path: '/desafios', page: 'ChallengesPage', policy: 'authenticated_supabase' },
  { path: '/analysis', page: 'AnalysisPage', policy: 'authenticated_supabase' },
  { path: '/reports', page: 'ReportsPage', policy: 'authenticated_supabase' },
  { path: '/calendar', page: 'CalendarPage', policy: 'authenticated_supabase' },
  { path: '/perfil', page: 'ProfilePage', policy: 'authenticated_supabase' },
  {
    path: '/billing',
    page: 'BillingPage',
    policy: 'authenticated_supabase',
    denyHats: ['student_academy'],
    notes: 'Assinatura individual B2C; aluno vinculado à academia usa cota da empresa',
  },
  { path: '/plans', page: 'PlansPage', policy: 'authenticated_supabase' },
  { path: '/change-plan', page: 'ChangePlanPage', policy: 'authenticated_supabase' },
  { path: '/subscription-status', page: 'SubscriptionStatusScreen', policy: 'authenticated_supabase' },
  { path: '/treinos-pre-configurados', page: 'PreconfiguredWorkoutsPage', policy: 'authenticated_supabase' },
  { path: '/configuracoes', page: 'SettingsPage', policy: 'authenticated_supabase', denyHats: ['student_academy', 'student_b2c'] },
  { path: '/configuracoes/ia', page: 'AiCredentialsPage', policy: 'authenticated_supabase' },
  { path: '/minha-ia', page: 'AiCredentialsPage', policy: 'authenticated_supabase' },
  { path: '/privacy', page: 'PrivacyPage', policy: 'authenticated_supabase', denyHats: ['student_academy'] },
  { path: '/welcome-survey', page: 'WelcomeSurveyPage', policy: 'authenticated_supabase' },
  { path: '/onboarding', page: 'Onboarding', policy: 'public', notes: 'Fluxo legado; revisar na 049-E' },

  { path: '/student-ai-plans', page: 'StudentAiPlansPage', policy: 'student_area', requireFlags: ['canAccessStudentArea'] },
  { path: '/professional', page: 'ProfessionalDashboardPage', policy: 'personal_area', requireFlags: ['canAccessPersonalArea'] },
  { path: '/trainer-workout', page: 'TrainerWorkoutPage', policy: 'trainer_tools', requireFlags: ['canAccessTrainerTools'] },

  { path: '/student-management', page: 'StudentManagementPage', policy: 'gym_staff', requireFlags: ['canAccessGymStaff'], denyHats: ['student_academy', 'student_b2c'] },
  { path: '/claim-academy', page: 'ClaimAcademyPage', policy: 'authenticated_supabase' },
  { path: '/activation', page: 'AcademyJoinPage', policy: 'authenticated_supabase' },
  { path: '/academy-join', page: 'AcademyJoinPage', policy: 'authenticated_supabase' },
  { path: '/activation-success', page: 'ActivationSuccessPage', policy: 'authenticated_supabase' },

  { path: '/gym-admin', page: 'GymAdminPage', policy: 'gym_admin', requireFlags: ['canManageGym'], denyHats: ['student_academy', 'student_b2c', 'gym_trainer', 'gym_receptionist'] },
  { path: '/permissions', page: 'PermissionsManagementPage', policy: 'gym_admin', requireFlags: ['canManageGym'], denyHats: ['student_academy', 'student_b2c'] },

  {
    path: '/admin-dashboard',
    page: 'AdminDashboardPage',
    policy: 'platform_technical',
    denyHats: ['student_academy', 'student_b2c'],
    notes: 'Developer ou Super Admin (alinhado a adminPageGates / 051-B.3)',
  },

  {
    path: '/platform-provision-company',
    page: 'PlatformProvisionCompanyPage',
    policy: 'platform_master',
    requireFlags: ['canAccessPlatformMaster'],
    aliases: [],
  },
  {
    path: '/painel-master',
    page: 'PlatformProvisionCompanyPage',
    policy: 'platform_master',
    requireFlags: ['canAccessPlatformMaster'],
    notes: 'Alias DEC-049-08',
  },

  { path: '/create-default-users', page: 'CreateDefaultUsersPage', policy: 'demo_seed_only', requireFlags: ['canAccessPlatformTechnical'] },
];

const ROUTE_INDEX = buildRouteIndex(ROUTE_DEFINITIONS);

function buildRouteIndex(defs: RouteDefinition[]): Map<string, RouteDefinition> {
  const map = new Map<string, RouteDefinition>();
  for (const def of defs) {
    map.set(def.path, def);
    if (def.aliases) {
      for (const alias of def.aliases) {
        map.set(alias, { ...def, path: def.path });
      }
    }
  }
  return map;
}

export function findRouteDefinition(normalizedPath: string): RouteDefinition | undefined {
  return ROUTE_INDEX.get(normalizedPath);
}

export function getSensitiveCanonicalPaths(): string[] {
  return ROUTE_DEFINITIONS.filter((d) =>
    ['gym_admin', 'platform_master', 'platform_technical', 'gym_staff', 'demo_seed_only'].includes(
      d.policy,
    ),
  ).map((d) => d.path);
}