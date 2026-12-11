/**
 * FASE 049-B — Tipos do snapshot central de autorização (frontend).
 * Não substitui RLS/RPC no servidor.
 */

import type { UserCompanyLink } from '../services/userCompanyLinksService';
import type { PlatformAuthorizationContext } from '../services/types/platformAuthorization';

/** Contratos RPC isolados — sem compatibilidade presumida (DEC-049-09). */
export type PlatformRpcContract = 'foundation_017' | 'multi_tenant_025' | 'unknown';

/** Chapéu ativo na sessão de UI (DEC-049-01, DEC-049-10). */
export type ActiveHat =
  | 'platform_master'
  | 'platform_technical'
  | 'gym_admin'
  | 'gym_trainer'
  | 'gym_receptionist'
  | 'personal'
  | 'student_academy'
  | 'student_b2c';

export type AuthorizationLifecycleState =
  | 'unauthenticated'
  | 'authenticated_local_only'
  | 'authenticated_incomplete'
  | 'resolving'
  | 'resolved'
  | 'authorization_failed';

export type SessionTrust = 'none' | 'local_demo' | 'supabase';

/** Confiança dos dados usados para hats não globais. */
export type AuthorizationConfidence = 'none' | 'rpc_platform_only' | 'rpc_platform_and_links';

export interface NormalizedAuthorizationFlags {
  canAccessSensitiveRoutes: boolean;
  canAccessPlatformMaster: boolean;
  canAccessPlatformTechnical: boolean;
  canManageGym: boolean;
  canAccessGymStaff: boolean;
  canAccessTrainerTools: boolean;
  canAccessPersonalArea: boolean;
  canAccessStudentArea: boolean;
  canConsumeAi: boolean;
  isStudentAcademy: boolean;
  isStudentB2c: boolean;
}

export interface PlatformSlice {
  loaded: boolean;
  rpcOk: boolean;
  code?: string;
  contract: PlatformRpcContract;
  /** Recursos que exigem contrato 025+ indisponíveis no shape atual. */
  requiresMultiTenantUnavailable: boolean;
  context: PlatformAuthorizationContext;
}

export interface CompanyLinksSlice {
  loaded: boolean;
  ok: boolean;
  error?: string;
  links: UserCompanyLink[];
  skippedReason?: 'not_multi_tenant_contract' | 'rpc_error' | 'not_authenticated';
}

export interface StudentAreaPolicy {
  /** Área aluno com aviso (DEC-049-03) — nunca equivale a staff. */
  limitedMode: boolean;
  limitedReason?: string;
  aiBlocked: boolean;
}

export interface AuthorizationSnapshot {
  lifecycle: AuthorizationLifecycleState;
  sessionTrust: SessionTrust;
  sessionUserId: string | null;
  profileComplete: boolean;
  confidence: AuthorizationConfidence;
  platform: PlatformSlice;
  links: CompanyLinksSlice;
  availableHats: ActiveHat[];
  activeHat: ActiveHat | null;
  /** Preferência local inválida após revalidação RPC (DEC-049-10). */
  hatInvalid: boolean;
  activeCompanyId: string | null;
  normalized: NormalizedAuthorizationFlags;
  studentArea: StudentAreaPolicy;
  /** Agregado fail-closed para rotas sensíveis (DEC-049-03). */
  sensitiveAccessAllowed: boolean;
  updatedAt: string;
}

export const EMPTY_NORMALIZED_FLAGS: NormalizedAuthorizationFlags = {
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

export function createEmptySnapshot(
  lifecycle: AuthorizationLifecycleState = 'unauthenticated',
): AuthorizationSnapshot {
  return {
    lifecycle,
    sessionTrust: 'none',
    sessionUserId: null,
    profileComplete: false,
    confidence: 'none',
    platform: {
      loaded: false,
      rpcOk: false,
      contract: 'unknown',
      requiresMultiTenantUnavailable: false,
      context: {
        ok: false,
        platformRoles: [],
        isPlatformSuperAdmin: false,
        isPlatformDeveloper: false,
        code: 'NOT_LOADED',
      },
    },
    links: {
      loaded: false,
      ok: false,
      links: [],
    },
    availableHats: [],
    activeHat: null,
    hatInvalid: false,
    activeCompanyId: null,
    normalized: { ...EMPTY_NORMALIZED_FLAGS },
    studentArea: {
      limitedMode: false,
      aiBlocked: true,
    },
    sensitiveAccessAllowed: false,
    updatedAt: new Date().toISOString(),
  };
}