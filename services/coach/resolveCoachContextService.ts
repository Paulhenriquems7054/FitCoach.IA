/**
 * Fase IA-A.5.5 — cliente da RPC resolve_coach_context (autoridade no Postgres).
 */

import { getSupabaseClient } from '../supabaseService';
import { logger } from '../../utils/logger';
import {
  COACH_CONTEXT_UNAVAILABLE,
  CoachContextError,
} from './coachContextErrors';
import type {
  CoachContextHints,
  CoachContextResolutionFailure,
  CoachPermittedAction,
  ResolvedCoachContext,
} from './resolvedCoachContextTypes';

function parsePermittedActions(value: unknown): CoachPermittedAction[] {
  if (!Array.isArray(value)) return ['coach.chat'];
  const out: CoachPermittedAction[] = [];
  for (const item of value) {
    if (item === 'coach.chat' || item === 'coach.view_company_students_meta') {
      out.push(item);
    }
  }
  return out.length > 0 ? out : ['coach.chat'];
}

function mapRpcPayload(data: unknown): ResolvedCoachContext | CoachContextResolutionFailure {
  if (data == null || typeof data !== 'object') {
    return { ok: false, code: COACH_CONTEXT_UNAVAILABLE };
  }
  const row = data as Record<string, unknown>;
  if (row.ok === false) {
    return {
      ok: false,
      code: typeof row.code === 'string' ? row.code : COACH_CONTEXT_UNAVAILABLE,
      userId: typeof row.user_id === 'string' ? row.user_id : null,
      message: typeof row.message === 'string' ? row.message : undefined,
    };
  }
  if (row.ok !== true || row.code !== 'OK') {
    return { ok: false, code: COACH_CONTEXT_UNAVAILABLE };
  }
  const userId = row.user_id;
  const contextKind = row.context_kind;
  if (typeof userId !== 'string' || typeof contextKind !== 'string') {
    return { ok: false, code: COACH_CONTEXT_UNAVAILABLE };
  }
  const allowedKinds = new Set([
    'student_b2c',
    'student_company',
    'staff_company',
    'legacy_b2b_academy',
  ]);
  if (!allowedKinds.has(contextKind)) {
    return { ok: false, code: COACH_CONTEXT_UNAVAILABLE };
  }
  const linkSource = row.link_source;
  const allowedSources = new Set([
    'company_license',
    'company_membership',
    'legacy_student_academy_link',
    'none',
  ]);
  if (typeof linkSource !== 'string' || !allowedSources.has(linkSource)) {
    return { ok: false, code: COACH_CONTEXT_UNAVAILABLE };
  }

  return {
    ok: true,
    code: 'OK',
    userId,
    contextKind: contextKind as ResolvedCoachContext['contextKind'],
    companyId: typeof row.company_id === 'string' ? row.company_id : null,
    linkSource: linkSource as ResolvedCoachContext['linkSource'],
    membershipRole: typeof row.membership_role === 'string' ? row.membership_role : null,
    seatRole: typeof row.seat_role === 'string' ? row.seat_role : null,
    linkStatus: typeof row.link_status === 'string' ? row.link_status : null,
    legacyAcademySubscriptionId:
      typeof row.legacy_academy_subscription_id === 'string'
        ? row.legacy_academy_subscription_id
        : null,
    permittedActions: parsePermittedActions(row.permitted_actions),
  };
}

export async function resolveCoachContext(
  hints: CoachContextHints,
): Promise<ResolvedCoachContext> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('resolve_coach_context', {
    p_intent: hints.intent,
    p_company_id_hint: hints.companyIdHint || null,
  });

  if (error) {
    logger.warn('resolve_coach_context RPC falhou', 'resolveCoachContextService', error);
    throw new CoachContextError(
      COACH_CONTEXT_UNAVAILABLE,
      'Não foi possível resolver o contexto do Coach.',
    );
  }

  const parsed = mapRpcPayload(data);
  if (!parsed.ok) {
    throw new CoachContextError(
      parsed.code,
      parsed.message ?? `Contexto não autorizado (${parsed.code}).`,
    );
  }
  return parsed;
}