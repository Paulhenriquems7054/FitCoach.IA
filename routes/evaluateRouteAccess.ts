/**
 * FASE 049-C — Avaliação fail-closed de acesso por rota (usa snapshot auth/).
 */

import type { AuthorizationSnapshot } from '../auth/authorizationTypes';
import { findRouteDefinition } from './routeConfig';
import { normalizeRoutePath } from './normalizeRoutePath';
import type { RouteAccessPolicy, RouteAccessResult } from './routeTypes';

const SENSITIVE_POLICIES = new Set<RouteAccessPolicy>([
  'gym_admin',
  'gym_staff',
  'platform_technical',
  'platform_master',
  'trainer_tools',
  'personal_area',
  'student_area',
  'demo_seed_only',
]);

export interface EvaluateRouteAccessInput {
  path: string;
  snapshot: AuthorizationSnapshot;
  loading: boolean;
  authorizationTimedOut?: boolean;
  /** Ambiente permite demo seed (rota create-default-users). */
  demoSeedAllowed?: boolean;
}

function flagsSatisfied(
  snapshot: AuthorizationSnapshot,
  requireFlags?: (keyof AuthorizationSnapshot['normalized'])[],
): boolean {
  if (!requireFlags || requireFlags.length === 0) {
    return true;
  }
  return requireFlags.every((key) => Boolean(snapshot.normalized[key]));
}

function hatDenied(snapshot: AuthorizationSnapshot, denyHats?: string[]): boolean {
  if (!denyHats?.length || !snapshot.activeHat) {
    return false;
  }
  return denyHats.includes(snapshot.activeHat);
}

function checkPolicy(
  policy: RouteAccessPolicy,
  snapshot: AuthorizationSnapshot,
  demoSeedAllowed: boolean,
): { ok: boolean; reason?: string } {
  if (snapshot.sessionTrust === 'local_demo') {
    return { ok: false, reason: 'Sessão local/demo sem autorização de produção.' };
  }
  if (snapshot.sessionTrust === 'none') {
    return { ok: false, reason: 'Sessão ausente.' };
  }
  if (snapshot.sessionTrust !== 'supabase') {
    return { ok: false, reason: 'Sessão não validada.' };
  }
  if (!snapshot.platform.rpcOk || !snapshot.platform.context.ok) {
    return { ok: false, reason: 'Autorização do servidor indisponível.' };
  }

  switch (policy) {
    case 'public':
      return { ok: true };
    case 'authenticated_supabase':
      return { ok: true };
    case 'student_area':
      return snapshot.normalized.canAccessStudentArea
        ? { ok: true }
        : { ok: false, reason: 'Área exclusiva de aluno.' };
    case 'personal_area':
      return snapshot.normalized.canAccessPersonalArea
        ? { ok: true }
        : { ok: false, reason: 'Área exclusiva de personal trainer.' };
    case 'trainer_tools':
      return snapshot.normalized.canAccessTrainerTools
        ? { ok: true }
        : { ok: false, reason: 'Ferramentas de professor/treino não autorizadas.' };
    case 'gym_staff':
      return snapshot.normalized.canAccessGymStaff
        ? { ok: true }
        : { ok: false, reason: 'Equipe da academia não autorizada.' };
    case 'gym_admin':
      return snapshot.normalized.canManageGym
        ? { ok: true }
        : { ok: false, reason: 'Administração de academia não autorizada.' };
    case 'platform_technical':
      return snapshot.normalized.canAccessPlatformTechnical ||
        snapshot.normalized.canAccessPlatformMaster
        ? { ok: true }
        : { ok: false, reason: 'Painel administrativo/técnico não autorizado.' };
    case 'platform_master':
      return snapshot.normalized.canAccessPlatformMaster
        ? { ok: true }
        : { ok: false, reason: 'Somente Super Admin da plataforma.' };
    case 'demo_seed_only':
      if (!demoSeedAllowed) {
        return { ok: false, reason: 'Seed demo indisponível neste ambiente.' };
      }
      return snapshot.normalized.canAccessPlatformTechnical
        ? { ok: true }
        : { ok: false, reason: 'Acesso técnico de plataforma necessário.' };
    case 'unknown':
    default:
      return { ok: false, reason: 'Rota não reconhecida.' };
  }
}

export function evaluateRouteAccess(input: EvaluateRouteAccessInput): RouteAccessResult {
  const canonicalPath = normalizeRoutePath(input.path);
  const definition = findRouteDefinition(canonicalPath);
  const policy: RouteAccessPolicy = definition?.policy ?? 'unknown';

  if (input.loading && input.snapshot.lifecycle === 'resolving') {
    return { status: 'loading', path: input.path, canonicalPath, policy, definition };
  }

  if (
    input.authorizationTimedOut ||
    input.snapshot.platform.code === 'AUTHORIZATION_TIMEOUT'
  ) {
    return {
      status: 'authorization_unavailable',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Tempo esgotado ao validar autorização.',
      definition,
    };
  }

  if (policy === 'public') {
    return { status: 'allowed', path: input.path, canonicalPath, policy, definition };
  }

  if (input.snapshot.sessionTrust === 'none' || input.snapshot.lifecycle === 'unauthenticated') {
    return {
      status: 'unauthenticated',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Login necessário.',
      definition,
    };
  }

  const requiresSupabaseJwt = canonicalPath === '/claim-academy' || canonicalPath === '/academy-join' || canonicalPath === '/activation';

  if (input.snapshot.sessionTrust === 'local_demo') {
    if (requiresSupabaseJwt) {
      return {
        status: 'unauthenticated',
        path: input.path,
        canonicalPath,
        policy,
        reason: 'Esta ação exige login por e-mail (conta na nuvem), não conta local/demo.',
        definition,
      };
    }
    if (policy === 'authenticated_supabase') {
      return {
        status: 'allowed',
        path: input.path,
        canonicalPath,
        policy,
        definition,
        reason: 'Modo demonstração local — área básica apenas.',
      };
    }
    return {
      status: 'session_local_demo',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Conta local/demo não acessa painéis administrativos ou rotas privilegiadas.',
      definition,
    };
  }

  if (
    input.snapshot.lifecycle === 'authorization_failed' ||
    (SENSITIVE_POLICIES.has(policy) && !input.snapshot.platform.rpcOk)
  ) {
    return {
      status: 'authorization_unavailable',
      path: input.path,
      canonicalPath,
      policy,
      reason: input.snapshot.platform.code ?? 'Autorização indisponível.',
      definition,
    };
  }

  if (!definition) {
    return {
      status: 'unknown_route',
      path: input.path,
      canonicalPath,
      policy: 'unknown',
      reason: 'Rota não registrada na matriz.',
    };
  }

  if (hatDenied(input.snapshot, definition.denyHats)) {
    return {
      status: 'denied',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Perfil ativo não permite esta rota.',
      definition,
    };
  }

  const policyCheck = checkPolicy(
    policy,
    input.snapshot,
    input.demoSeedAllowed ?? false,
  );
  if (!policyCheck.ok) {
    return {
      status: 'denied',
      path: input.path,
      canonicalPath,
      policy,
      reason: policyCheck.reason,
      definition,
    };
  }

  if (!flagsSatisfied(input.snapshot, definition.requireFlags)) {
    return {
      status: 'denied',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Permissões insuficientes para esta rota.',
      definition,
    };
  }

  if (policy === 'platform_master' && !input.snapshot.normalized.canAccessPlatformMaster) {
    return {
      status: 'denied',
      path: input.path,
      canonicalPath,
      policy,
      reason: 'Super Admin não confirmado pelo servidor.',
      definition,
    };
  }

  return { status: 'allowed', path: input.path, canonicalPath, policy, definition };
}