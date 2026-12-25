/**
 * Modelo A — Fase 1: tipos da fachada somente leitura (sem autorização definitiva institucional).
 */

import type { User } from '../../types';

export type AiConsultMode = 'institutional' | 'byok' | 'local' | 'none';

export type AiConsultStatus = 'ready' | 'blocked' | 'pending_validation' | 'unavailable';

/** Códigos estáveis — alinhados à especificação Fase 1 §3.4 + BYOK/local. */
export type AiConsultReason =
  | 'institutional_ready_for_ui'
  | 'institutional_pending_context_validation'
  | 'institutional_license_required'
  | 'institutional_company_inactive'
  | 'institutional_entitlement_unconfirmed'
  | 'institutional_quota_exhausted'
  | 'institutional_budget_exhausted'
  | 'institutional_platform_budget_exhausted'
  | 'institutional_status_unavailable'
  | 'institutional_out_of_scope_staff'
  | 'byok_ready'
  | 'byok_not_configured'
  | 'byok_policy_denied'
  | 'byok_unavailable'
  | 'local_explicit'
  | 'local_not_selected'
  | 'no_applicable_mode'
  | 'consult_failed';

export type AiQuotaSummary = {
  limit?: number;
  used?: number;
  remaining?: number;
  periodKey?: string;
  renewsAtHint?: string | null;
};

export type AiResolvedContext = {
  kind:
    | 'institutional_student'
    | 'student_b2c'
    | 'staff'
    | 'personal'
    | 'unknown'
    | 'pending_multi_tenant';
  /** Presente apenas quando resolvido server-side via links/RPC — nunca por input do cliente. */
  companyId?: string;
};

export type CheckAiBeforeSendInput = {
  user: User;
  /** Fase 1: Coach texto online. */
  intent: 'coach_text';
  /** Opt-in explícito Ollama/local — não inferir de defaults legados. */
  explicitLocalPreference?: boolean;
};

export type CheckAiBeforeSendResult = {
  mode: AiConsultMode;
  status: AiConsultStatus;
  reason: AiConsultReason;
  canDisplayCoach: boolean;
  canSend: boolean;
  quota?: AiQuotaSummary;
  context?: AiResolvedContext;
  /** Módulo que produziu a decisão principal. */
  source: string;
  institutionalBlockedReason?: AiConsultReason;
  byok?: {
    allowed: boolean;
    code?: string;
    message?: string;
  };
};

export const MODEL_A_RPC_054_HOMOLOGATED = false;

export type CoachVirtualEntitlement = {
  confirmed: boolean;
  source: string;
};

export type AggregateBudgetSnapshot = {
  exhausted: boolean;
  source: string;
};

export type PlatformBudgetSnapshot = {
  exhausted: boolean;
  source: string;
};

export type CheckAiBeforeSendDeps = {
  getUserCompanyLinks?: typeof import('../userCompanyLinksService').getUserCompanyLinks;
  listActiveStudentCompanies?: typeof import('../userCompanyLinksService').listActiveStudentCompanies;
  resolveValidatedStudentCompanyId?: typeof import('../consumptionCompanyContext').resolveValidatedStudentCompanyId;
  checkCompanyOperationalAccess?: typeof import('../companyOperationalAccessRpcService').checkCompanyOperationalAccess;
  verificarLimiteAntesUso?: typeof import('../academiaLimitsService').verificarLimiteAntesUso;
  getStudentAiEligibility?: typeof import('../invokeAiWithPolicy').getStudentAiEligibility;
  readCoachVirtualEntitlement?: (companyId: string) => Promise<CoachVirtualEntitlement>;
  readAcademyAggregateBudget?: (companyId: string) => Promise<AggregateBudgetSnapshot>;
  readPlatformBudget?: () => Promise<PlatformBudgetSnapshot>;
  rpc054Homologated?: boolean;
  isStaffProfile?: (user: User) => boolean;
  isPersonalProfile?: (user: User) => boolean;
  isInstitutionalStudentProfile?: (user: User) => boolean;
};