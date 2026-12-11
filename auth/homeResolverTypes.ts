/**
 * FASE 049-D — Tipos do resolvedor de home (navegação inicial).
 * Comercial e perfil local não elevam privilégios; snapshot autoritativo.
 */

import type { ActiveHat, AuthorizationSnapshot } from './authorizationTypes';

export type HomeResolutionStatus =
  | 'redirect_login'
  | 'demo_isolated'
  | 'authorization_loading'
  | 'authorization_unavailable'
  | 'hat_selection_required'
  | 'no_authorized_context'
  | 'resolved';

/** Dica comercial — somente telemetria/testes; ignorada na decisão de destino. */
export interface HomeResolverCommercialHint {
  subscriptionStatus?: 'active' | 'inactive' | 'trial' | 'cancelled' | null;
  planType?: string | null;
  /** Legado getAccountType — não determina home admin. */
  legacyAccountType?: string | null;
}

export interface HomeResolverInput {
  snapshot: AuthorizationSnapshot;
  loading?: boolean;
  authorizationTimedOut?: boolean;
  commercial?: HomeResolverCommercialHint;
}

export interface HomeResolutionResult {
  status: HomeResolutionStatus;
  /** Caminho hash normalizado (ex.: `/home`, `/login`). */
  path: string;
  reason?: string;
  activeHat: ActiveHat | null;
  /** Preferência memorizada inválida — UI pode exibir modal (DEC-049-10). */
  suggestHatSwitch?: boolean;
  /** Área aluno em modo limitado (DEC-049-03). */
  limitedMode?: boolean;
}

/** Destinos canônicos alinhados a `routeConfig`. */
export const HOME_RESOLVER_PATHS = {
  login: '/login',
  studentHub: '/home',
  recoveryHub: '/home',
  demoHub: '/home',
  platformMaster: '/platform-provision-company',
  platformTechnical: '/admin-dashboard',
  gymAdmin: '/gym-admin',
  personal: '/professional',
  trainer: '/trainer-workout',
  reception: '/student-management',
} as const;