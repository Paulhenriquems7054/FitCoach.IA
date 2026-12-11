/**
 * FASE 049-D — Resolve destino inicial pós-login com base no snapshot (fail-safe).
 * Não substitui guards; não cria permissões; assinatura comercial não define papel.
 */

import type { ActiveHat, AuthorizationSnapshot } from './authorizationTypes';
import { evaluateRouteAccess } from '../routes/evaluateRouteAccess';
import type {
  HomeResolutionResult,
  HomeResolverInput,
} from './homeResolverTypes';
import { HOME_RESOLVER_PATHS } from './homeResolverTypes';
import { pickDefaultHat } from './hatPrecedence';

const STAFF_HATS = new Set<ActiveHat>([
  'platform_master',
  'platform_technical',
  'gym_admin',
  'gym_trainer',
  'gym_receptionist',
]);

function isAuthorizationRpcHealthy(snapshot: AuthorizationSnapshot): boolean {
  return snapshot.platform.rpcOk === true && snapshot.platform.context.ok === true;
}

function isStaffHat(hat: ActiveHat | null): boolean {
  return hat !== null && STAFF_HATS.has(hat);
}

function candidatePathForHat(snapshot: AuthorizationSnapshot): string | null {
  const hat = snapshot.activeHat;
  const flags = snapshot.normalized;
  const ctx = snapshot.platform.context;

  if (!hat) {
    return null;
  }

  switch (hat) {
    case 'platform_master':
      if (!flags.canAccessPlatformMaster || !ctx.isPlatformSuperAdmin) {
        return null;
      }
      return HOME_RESOLVER_PATHS.platformMaster;
    case 'platform_technical':
      if (!flags.canAccessPlatformTechnical || !ctx.isPlatformDeveloper) {
        return null;
      }
      return HOME_RESOLVER_PATHS.platformTechnical;
    case 'gym_admin':
      if (!flags.canManageGym) {
        return null;
      }
      return HOME_RESOLVER_PATHS.gymAdmin;
    case 'personal':
      if (!flags.canAccessPersonalArea) {
        return null;
      }
      return HOME_RESOLVER_PATHS.personal;
    case 'gym_trainer':
      if (!flags.canAccessTrainerTools) {
        return null;
      }
      return HOME_RESOLVER_PATHS.trainer;
    case 'gym_receptionist':
      if (!flags.canAccessGymStaff) {
        return null;
      }
      return HOME_RESOLVER_PATHS.reception;
    case 'student_academy':
    case 'student_b2c':
      if (!flags.canAccessStudentArea) {
        return HOME_RESOLVER_PATHS.studentHub;
      }
      return HOME_RESOLVER_PATHS.studentHub;
    default:
      return null;
  }
}

function safeStudentHome(snapshot: AuthorizationSnapshot): HomeResolutionResult {
  return {
    status: 'resolved',
    path: HOME_RESOLVER_PATHS.studentHub,
    reason: snapshot.studentArea.limitedReason,
    activeHat: snapshot.activeHat,
    limitedMode: snapshot.studentArea.limitedMode,
  };
}

function guardAllowsHomePath(
  path: string,
  input: HomeResolverInput,
): boolean {
  const access = evaluateRouteAccess({
    path,
    snapshot: input.snapshot,
    loading: Boolean(input.loading),
    authorizationTimedOut: input.authorizationTimedOut,
  });
  return access.status === 'allowed';
}

/**
 * Determina o destino inicial para o usuário autenticado (função pura).
 */
export function resolveHomeDestination(input: HomeResolverInput): HomeResolutionResult {
  const { snapshot, loading, authorizationTimedOut } = input;
  const activeHat = snapshot.activeHat;

  if (loading && snapshot.lifecycle === 'resolving') {
    return {
      status: 'authorization_loading',
      path: HOME_RESOLVER_PATHS.recoveryHub,
      reason: 'Aguardando autorização do servidor.',
      activeHat,
    };
  }

  if (
    snapshot.lifecycle === 'unauthenticated' ||
    snapshot.sessionTrust === 'none'
  ) {
    return {
      status: 'redirect_login',
      path: HOME_RESOLVER_PATHS.login,
      reason: 'Sessão não autenticada.',
      activeHat: null,
    };
  }

  if (snapshot.sessionTrust === 'local_demo') {
    return {
      status: 'demo_isolated',
      path: HOME_RESOLVER_PATHS.demoHub,
      reason: 'Conta local/demo — painéis protegidos indisponíveis.',
      activeHat: null,
      limitedMode: true,
    };
  }

  const rpcHealthy = isAuthorizationRpcHealthy(snapshot);
  const timedOut =
    Boolean(authorizationTimedOut) ||
    snapshot.platform.code === 'AUTHORIZATION_TIMEOUT';

  if (
    snapshot.lifecycle === 'authorization_failed' ||
    !rpcHealthy ||
    timedOut
  ) {
    const studentContext =
      snapshot.normalized.canAccessStudentArea ||
      snapshot.availableHats.some(
        (h) => h === 'student_academy' || h === 'student_b2c',
      ) ||
      activeHat === 'student_academy' ||
      activeHat === 'student_b2c';

    if (studentContext && !isStaffHat(activeHat)) {
      return {
        ...safeStudentHome(snapshot),
        limitedMode: true,
        reason:
          timedOut || !rpcHealthy
            ? 'Autorização temporariamente indisponível — modo limitado.'
            : snapshot.studentArea.limitedReason,
      };
    }

    return {
      status: 'authorization_unavailable',
      path: HOME_RESOLVER_PATHS.recoveryHub,
      reason: timedOut
        ? 'Tempo esgotado ao validar autorização.'
        : 'Autorização do servidor indisponível.',
      activeHat,
    };
  }

  if (snapshot.hatInvalid) {
    const repaired = candidatePathForHat(snapshot);
    if (
      repaired &&
      activeHat &&
      snapshot.availableHats.includes(activeHat) &&
      repaired !== HOME_RESOLVER_PATHS.studentHub &&
      guardAllowsHomePath(repaired, input)
    ) {
      return {
        status: 'resolved',
        path: repaired,
        reason: 'Preferência de contexto atualizada para o perfil autorizado.',
        activeHat,
        suggestHatSwitch: true,
      };
    }
    return {
      status: 'hat_selection_required',
      path: HOME_RESOLVER_PATHS.recoveryHub,
      reason: 'Preferência de contexto não é mais válida.',
      activeHat,
      suggestHatSwitch: true,
    };
  }

  if (!activeHat) {
    if (snapshot.availableHats.length > 0) {
      const fallbackHat = pickDefaultHat(snapshot.availableHats);
      return {
        status: 'hat_selection_required',
        path: HOME_RESOLVER_PATHS.recoveryHub,
        reason: 'Selecione o contexto de trabalho.',
        activeHat: fallbackHat,
        suggestHatSwitch: true,
      };
    }
    return {
      status: 'no_authorized_context',
      path: HOME_RESOLVER_PATHS.studentHub,
      reason: 'Nenhum vínculo ou contexto autorizado.',
      activeHat: null,
    };
  }

  const proposed = candidatePathForHat(snapshot);
  if (!proposed) {
    if (
      activeHat === 'student_academy' ||
      activeHat === 'student_b2c' ||
      snapshot.normalized.canAccessStudentArea
    ) {
      return safeStudentHome(snapshot);
    }
    return {
      status: 'no_authorized_context',
      path: HOME_RESOLVER_PATHS.recoveryHub,
      reason: 'Contexto ativo sem autorização efetiva.',
      activeHat,
    };
  }

  if (
    proposed !== HOME_RESOLVER_PATHS.studentHub &&
    !guardAllowsHomePath(proposed, input)
  ) {
    return {
      status: 'authorization_unavailable',
      path: HOME_RESOLVER_PATHS.recoveryHub,
      reason: 'Destino administrativo não confirmado pelo servidor.',
      activeHat,
    };
  }

  return {
    status: 'resolved',
    path: proposed,
    activeHat,
    limitedMode: snapshot.studentArea.limitedMode,
  };
}