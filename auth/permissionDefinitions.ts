/**
 * FASE 049-B — Permissões normalizadas derivadas do snapshot (não IndexedDB).
 * DEC-049-06: defaults de membership; local nunca é fonte de autorização.
 */

import type {
  ActiveHat,
  AuthorizationConfidence,
  NormalizedAuthorizationFlags,
  PlatformRpcContract,
  StudentAreaPolicy,
} from './authorizationTypes';
import type { PlatformAuthorizationContext } from '../services/types/platformAuthorization';
import type { UserCompanyLink } from '../services/userCompanyLinksService';
import { membershipImpliesSensitiveStaff } from './roleDefinitions';

/** Rotas tratadas como sensíveis (DEC-049-03) — referência para 049-C. */
export const SENSITIVE_ROUTE_PREFIXES = [
  '/admin-dashboard',
  '/platform-provision-company',
  '/painel-master',
  '/gym-admin',
  '/permissions',
  '/student-management',
  '/create-default-users',
] as const;

export interface ComputeFlagsInput {
  activeHat: ActiveHat | null;
  platformCtx: PlatformAuthorizationContext;
  platformContract: PlatformRpcContract;
  platformRpcOk: boolean;
  linksOk: boolean;
  links: UserCompanyLink[];
  confidence: AuthorizationConfidence;
  activeCompanyId: string | null;
  sessionTrust: 'none' | 'local_demo' | 'supabase';
}

export function computeNormalizedFlags(input: ComputeFlagsInput): NormalizedAuthorizationFlags {
  const {
    activeHat,
    platformCtx,
    platformRpcOk,
    linksOk,
    links,
    confidence,
    activeCompanyId,
    sessionTrust,
  } = input;

  const base = {
    canAccessSensitiveRoutes: false,
    canAccessPlatformMaster: false,
    canAccessPlatformTechnical: false,
    canManageGym: false,
    canAccessGymStaff: false,
    canAccessTrainerTools: false,
    canAccessPersonalArea: false,
    canAccessStudentArea: false,
    canConsumeAi: false,
    isStudentAcademy: false,
    isStudentB2c: false,
  };

  if (sessionTrust !== 'supabase' || !platformRpcOk || !platformCtx.ok || !activeHat) {
    return base;
  }

  switch (activeHat) {
    case 'platform_master':
      if (!platformCtx.isPlatformSuperAdmin) {
        return base;
      }
      return {
        ...base,
        canAccessSensitiveRoutes: true,
        canAccessPlatformMaster: true,
        canManageGym: true,
        canAccessGymStaff: true,
        canAccessTrainerTools: true,
        canConsumeAi: true,
      };
    case 'platform_technical':
      if (!platformCtx.isPlatformDeveloper) {
        return base;
      }
      return {
        ...base,
        canAccessSensitiveRoutes: true,
        canAccessPlatformTechnical: true,
        canConsumeAi: true,
      };
    case 'gym_admin': {
      const viaProfile = platformCtx.gymRole === 'admin';
      const viaMembership =
        confidence === 'rpc_platform_and_links' &&
        linksOk &&
        membershipImpliesSensitiveStaff(links, activeCompanyId);
      const canManage = viaProfile || viaMembership;
      return {
        ...base,
        canAccessSensitiveRoutes: canManage,
        canManageGym: canManage,
        canAccessGymStaff: canManage,
        canAccessTrainerTools: canManage,
        canConsumeAi: canManage,
      };
    }
    case 'gym_trainer':
      return {
        ...base,
        canAccessTrainerTools: true,
        canAccessGymStaff: true,
        canConsumeAi: platformRpcOk,
      };
    case 'gym_receptionist':
      return {
        ...base,
        canAccessGymStaff: true,
        canConsumeAi: platformRpcOk,
      };
    case 'personal':
      return {
        ...base,
        canAccessPersonalArea: true,
        canAccessTrainerTools: true,
        canConsumeAi: platformRpcOk,
      };
    case 'student_academy':
      return {
        ...base,
        canAccessStudentArea: true,
        isStudentAcademy: true,
        canConsumeAi: false,
      };
    case 'student_b2c':
      return {
        ...base,
        canAccessStudentArea: true,
        isStudentB2c: true,
        canConsumeAi: false,
      };
    default:
      return base;
  }
}

export function computeStudentAreaPolicy(input: {
  sessionTrust: 'none' | 'local_demo' | 'supabase';
  platformRpcOk: boolean;
  activeHat: ActiveHat | null;
  flags: NormalizedAuthorizationFlags;
}): StudentAreaPolicy {
  const { sessionTrust, platformRpcOk, activeHat, flags } = input;

  const isStudentHat =
    activeHat === 'student_academy' || activeHat === 'student_b2c' || flags.isStudentAcademy;

  if (!isStudentHat) {
    return { limitedMode: false, aiBlocked: !platformRpcOk };
  }

  if (sessionTrust !== 'supabase') {
    return {
      limitedMode: true,
      limitedReason: 'Sessão não validada no servidor.',
      aiBlocked: true,
    };
  }

  if (!platformRpcOk) {
    return {
      limitedMode: true,
      limitedReason: 'Autorização temporariamente indisponível.',
      aiBlocked: true,
    };
  }

  return {
    limitedMode: false,
    aiBlocked: !flags.canConsumeAi,
  };
}

export function computeSensitiveAccessAllowed(
  flags: NormalizedAuthorizationFlags,
  platformRpcOk: boolean,
  sessionTrust: 'none' | 'local_demo' | 'supabase',
): boolean {
  if (sessionTrust !== 'supabase' || !platformRpcOk) {
    return false;
  }
  return flags.canAccessSensitiveRoutes;
}