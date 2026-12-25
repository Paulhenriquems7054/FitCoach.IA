/**
 * Modelo A — Fase 1: fachada somente leitura para UI (sem Gemini, sem consumo, sem autorização institucional real).
 */

import type { User } from '../../types';
import { isEligibleStudentForIndividualAi } from '../studentAiProfile';
import {
  getUserCompanyLinks,
  listActiveStudentCompanies,
} from '../userCompanyLinksService';
import { logger } from '../../utils/logger';
import type {
  AiConsultReason,
  AiConsultStatus,
  CheckAiBeforeSendDeps,
  CheckAiBeforeSendInput,
  CheckAiBeforeSendResult,
  CoachVirtualEntitlement,
} from './checkAiBeforeSendTypes';
import { MODEL_A_RPC_054_HOMOLOGATED } from './checkAiBeforeSendTypes';

const STAFF_GYM = new Set(['admin', 'trainer', 'receptionist']);
const STAFF_TENANT = new Set(['admin_academy']);
const PERSONAL_TENANT = new Set(['personal', 'personal_trainer']);

function defaultIsStaff(user: User): boolean {
  if (user.gymRole && STAFF_GYM.has(user.gymRole)) return true;
  if (user.tenantRole && STAFF_TENANT.has(user.tenantRole)) return true;
  return false;
}

function defaultIsPersonal(user: User): boolean {
  return Boolean(user.tenantRole && PERSONAL_TENANT.has(user.tenantRole));
}

async function defaultEntitlement(_companyId: string): Promise<CoachVirtualEntitlement> {
  return { confirmed: false, source: 'model_a_phase_1_entitlement_stub' };
}

async function defaultAcademyBudget(_companyId: string) {
  return { exhausted: false, source: 'model_a_phase_1_aggregate_budget_stub' };
}

async function defaultPlatformBudget() {
  return { exhausted: false, source: 'model_a_phase_1_platform_budget_stub' };
}

function currentPeriodKeyUtcMonth(): string {
  const d = new Date();
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, '0');
  return `${y}-${m}`;
}

type InstitutionalEval = {
  reason: AiConsultReason;
  status: AiConsultStatus;
  canDisplayCoach: boolean;
  companyId?: string;
  quota?: CheckAiBeforeSendResult['quota'];
};

async function evaluateInstitutional(
  user: User,
  deps: Required<
    Pick<
      CheckAiBeforeSendDeps,
      | 'getUserCompanyLinks'
      | 'listActiveStudentCompanies'
      | 'resolveValidatedStudentCompanyId'
      | 'checkCompanyOperationalAccess'
      | 'verificarLimiteAntesUso'
      | 'readCoachVirtualEntitlement'
      | 'readAcademyAggregateBudget'
      | 'readPlatformBudget'
    >
  > & { rpc054Homologated: boolean },
): Promise<InstitutionalEval> {
  const failUnavailable = (reason: AiConsultReason = 'institutional_status_unavailable'): InstitutionalEval => ({
    reason,
    status: 'unavailable',
    canDisplayCoach: false,
  });

  try {
    const platformBudget = await deps.readPlatformBudget();
    if (platformBudget.exhausted) {
      return {
        reason: 'institutional_platform_budget_exhausted',
        status: 'blocked',
        canDisplayCoach: true,
      };
    }

    const linksResult = await deps.getUserCompanyLinks();
    if (!linksResult.ok) {
      return failUnavailable();
    }

    const studentCompanies = deps.listActiveStudentCompanies(linksResult.links);
    if (studentCompanies.length === 0) {
      return {
        reason: 'institutional_license_required',
        status: 'blocked',
        canDisplayCoach: false,
      };
    }

    if (studentCompanies.length > 1 && !deps.rpc054Homologated) {
      return {
        reason: 'institutional_pending_context_validation',
        status: 'pending_validation',
        canDisplayCoach: true,
        context: undefined,
      };
    }

    const companyId = await deps.resolveValidatedStudentCompanyId(null);
    if (!companyId || !studentCompanies.includes(companyId)) {
      return {
        reason: 'institutional_pending_context_validation',
        status: 'pending_validation',
        canDisplayCoach: true,
      };
    }

    const ops = await deps.checkCompanyOperationalAccess(companyId);
    if (!ops.allowed) {
      return {
        reason: 'institutional_company_inactive',
        status: 'blocked',
        canDisplayCoach: true,
        companyId,
      };
    }

    const entitlement = await deps.readCoachVirtualEntitlement(companyId);
    if (!entitlement.confirmed) {
      return {
        reason: 'institutional_entitlement_unconfirmed',
        status: 'blocked',
        canDisplayCoach: true,
        companyId,
      };
    }

    const aggregate = await deps.readAcademyAggregateBudget(companyId);
    if (aggregate.exhausted) {
      return {
        reason: 'institutional_budget_exhausted',
        status: 'blocked',
        canDisplayCoach: true,
        companyId,
      };
    }

    const limite = await deps.verificarLimiteAntesUso(user.id as string, 'texto', 1, companyId);
    const quota = {
      limit: limite.limiteAtual,
      used: limite.usadoAtual,
      remaining: limite.restante,
      periodKey: currentPeriodKeyUtcMonth(),
      renewsAtHint: null as string | null,
    };

    if (!limite.podeUsar) {
      return {
        reason: 'institutional_quota_exhausted',
        status: 'blocked',
        canDisplayCoach: true,
        companyId,
        quota,
      };
    }

    return {
      reason: 'institutional_ready_for_ui',
      status: 'pending_validation',
      canDisplayCoach: true,
      companyId,
      quota,
    };
  } catch (e) {
    logger.warn('evaluateInstitutional', 'checkAiBeforeSend', e);
    return failUnavailable();
  }
}

async function evaluateByok(
  user: User,
  getStudentAiEligibility: NonNullable<CheckAiBeforeSendDeps['getStudentAiEligibility']>,
): Promise<Pick<CheckAiBeforeSendResult, 'status' | 'reason' | 'canDisplayCoach' | 'canSend' | 'byok'>> {
  if (!isEligibleStudentForIndividualAi(user)) {
    return {
      status: 'blocked',
      reason: 'byok_policy_denied',
      canDisplayCoach: false,
      canSend: false,
      byok: { allowed: false, code: 'STUDENT_AI_NOT_STUDENT' },
    };
  }

  try {
    const eligibility = await getStudentAiEligibility();
    if (eligibility.allowed) {
      return {
        status: 'ready',
        reason: 'byok_ready',
        canDisplayCoach: true,
        canSend: true,
        byok: { allowed: true, code: eligibility.code, message: eligibility.message },
      };
    }
    const code = eligibility.code ?? 'byok_policy_denied';
    const reason: AiConsultReason =
      code === 'BYOK_NOT_CONFIGURED' ? 'byok_not_configured' : 'byok_policy_denied';
    return {
      status: 'blocked',
      reason,
      canDisplayCoach: true,
      canSend: false,
      byok: { allowed: false, code, message: eligibility.message },
    };
  } catch (e) {
    logger.warn('evaluateByok', 'checkAiBeforeSend', e);
    return {
      status: 'unavailable',
      reason: 'byok_unavailable',
      canDisplayCoach: false,
      canSend: false,
      byok: { allowed: false },
    };
  }
}

function mergeDeps(deps?: CheckAiBeforeSendDeps): Required<
  Pick<
    CheckAiBeforeSendDeps,
    | 'getUserCompanyLinks'
    | 'listActiveStudentCompanies'
    | 'resolveValidatedStudentCompanyId'
    | 'checkCompanyOperationalAccess'
    | 'verificarLimiteAntesUso'
    | 'getStudentAiEligibility'
    | 'readCoachVirtualEntitlement'
    | 'readAcademyAggregateBudget'
    | 'readPlatformBudget'
  >
> & {
  rpc054Homologated: boolean;
  isStaffProfile: (user: User) => boolean;
  isPersonalProfile: (user: User) => boolean;
} {
  return {
    listActiveStudentCompanies: deps?.listActiveStudentCompanies ?? listActiveStudentCompanies,
    resolveValidatedStudentCompanyId:
      deps?.resolveValidatedStudentCompanyId ??
      (async (preferred) => {
        const m = await import('../consumptionCompanyContext');
        return m.resolveValidatedStudentCompanyId(preferred);
      }),
    getUserCompanyLinks: deps?.getUserCompanyLinks ?? getUserCompanyLinks,
    checkCompanyOperationalAccess:
      deps?.checkCompanyOperationalAccess ??
      (async (companyId) => {
        const m = await import('../companyOperationalAccessRpcService');
        return m.checkCompanyOperationalAccess(companyId);
      }),
    verificarLimiteAntesUso:
      deps?.verificarLimiteAntesUso ??
      (async (userId, tipo, qty, companyId) => {
        const m = await import('../academiaLimitsService');
        return m.verificarLimiteAntesUso(userId, tipo, qty, companyId);
      }),
    getStudentAiEligibility:
      deps?.getStudentAiEligibility ??
      (async () => {
        const m = await import('../invokeAiWithPolicy');
        return m.getStudentAiEligibility();
      }),
    readCoachVirtualEntitlement: deps?.readCoachVirtualEntitlement ?? defaultEntitlement,
    readAcademyAggregateBudget: deps?.readAcademyAggregateBudget ?? defaultAcademyBudget,
    readPlatformBudget: deps?.readPlatformBudget ?? defaultPlatformBudget,
    rpc054Homologated: deps?.rpc054Homologated ?? MODEL_A_RPC_054_HOMOLOGATED,
    isStaffProfile: deps?.isStaffProfile ?? defaultIsStaff,
    isPersonalProfile: deps?.isPersonalProfile ?? defaultIsPersonal,
  };
}

/**
 * Consulta unificada para a UI. Não chama Gemini, não debita cotas, não autoriza institucional real.
 * `canSend` institucional é sempre false nesta fase.
 */
export async function checkAiBeforeSend(
  input: CheckAiBeforeSendInput,
  deps?: CheckAiBeforeSendDeps,
): Promise<CheckAiBeforeSendResult> {
  const merged = mergeDeps(deps);
  const { user, explicitLocalPreference } = input;

  if (!user?.id) {
    return {
      mode: 'none',
      status: 'blocked',
      reason: 'no_applicable_mode',
      canDisplayCoach: false,
      canSend: false,
      source: 'checkAiBeforeSend',
    };
  }

  if (explicitLocalPreference) {
    return {
      mode: 'local',
      status: 'ready',
      reason: 'local_explicit',
      canDisplayCoach: true,
      canSend: true,
      context: { kind: 'unknown' },
      source: 'checkAiBeforeSend',
    };
  }

  if (merged.isPersonalProfile(user)) {
    return {
      mode: 'none',
      status: 'blocked',
      reason: 'institutional_out_of_scope_staff',
      canDisplayCoach: false,
      canSend: false,
      context: { kind: 'personal' },
      source: 'checkAiBeforeSend',
    };
  }

  if (merged.isStaffProfile(user)) {
    return {
      mode: 'none',
      status: 'blocked',
      reason: 'institutional_out_of_scope_staff',
      canDisplayCoach: false,
      canSend: false,
      context: { kind: 'staff' },
      source: 'checkAiBeforeSend',
    };
  }

  const institutional = await evaluateInstitutional(user, merged);
  const byok = await evaluateByok(user, merged.getStudentAiEligibility);

  if (institutional.reason === 'institutional_ready_for_ui') {
    return {
      mode: 'institutional',
      status: institutional.status,
      reason: institutional.reason,
      canDisplayCoach: institutional.canDisplayCoach,
      canSend: false,
      quota: institutional.quota,
      context: {
        kind: 'institutional_student',
        companyId: institutional.companyId,
      },
      source: 'checkAiBeforeSend.institutional',
      byok: byok.byok,
    };
  }

  if (
    institutional.status === 'pending_validation' &&
    institutional.reason === 'institutional_pending_context_validation'
  ) {
    return {
      mode: 'institutional',
      status: 'pending_validation',
      reason: institutional.reason,
      canDisplayCoach: institutional.canDisplayCoach,
      canSend: false,
      context: { kind: 'pending_multi_tenant' },
      source: 'checkAiBeforeSend.institutional',
      byok: byok.byok,
    };
  }

  if (
    institutional.status === 'blocked' &&
    institutional.reason !== 'institutional_license_required' &&
    byok.status === 'ready'
  ) {
    return {
      mode: 'byok',
      status: byok.status,
      reason: byok.reason,
      canDisplayCoach: byok.canDisplayCoach,
      canSend: byok.canSend,
      context: { kind: 'student_b2c' },
      source: 'checkAiBeforeSend.byok',
      institutionalBlockedReason: institutional.reason,
      byok: byok.byok,
    };
  }

  if (
    institutional.status === 'blocked' &&
    institutional.reason !== 'institutional_license_required'
  ) {
    return {
      mode: 'institutional',
      status: institutional.status,
      reason: institutional.reason,
      canDisplayCoach: institutional.canDisplayCoach,
      canSend: false,
      quota: institutional.quota,
      context: institutional.companyId
        ? { kind: 'institutional_student', companyId: institutional.companyId }
        : { kind: 'unknown' },
      source: 'checkAiBeforeSend.institutional',
      byok: byok.byok,
    };
  }

  if (institutional.status === 'unavailable') {
    if (byok.status === 'ready') {
      return {
        mode: 'byok',
        status: byok.status,
        reason: byok.reason,
        canDisplayCoach: byok.canDisplayCoach,
        canSend: byok.canSend,
        context: { kind: 'student_b2c' },
        source: 'checkAiBeforeSend.byok',
        byok: byok.byok,
      };
    }
    return {
      mode: 'none',
      status: 'unavailable',
      reason: 'institutional_status_unavailable',
      canDisplayCoach: false,
      canSend: false,
      source: 'checkAiBeforeSend.institutional',
      byok: byok.byok,
    };
  }

  if (institutional.reason === 'institutional_license_required') {
    return {
      mode: 'byok',
      status: byok.status,
      reason: byok.reason,
      canDisplayCoach: byok.canDisplayCoach,
      canSend: byok.canSend,
      context: { kind: 'student_b2c' },
      source: 'checkAiBeforeSend.byok',
      institutionalBlockedReason: institutional.reason,
      byok: byok.byok,
    };
  }

  if (byok.status === 'ready' || byok.reason === 'byok_not_configured') {
    return {
      mode: 'byok',
      status: byok.status,
      reason: byok.reason,
      canDisplayCoach: byok.canDisplayCoach,
      canSend: byok.canSend,
      context: { kind: 'student_b2c' },
      source: 'checkAiBeforeSend.byok',
      byok: byok.byok,
    };
  }

  return {
    mode: 'none',
    status: 'unavailable',
    reason: 'consult_failed',
    canDisplayCoach: false,
    canSend: false,
    source: 'checkAiBeforeSend',
    byok: byok.byok,
  };
}