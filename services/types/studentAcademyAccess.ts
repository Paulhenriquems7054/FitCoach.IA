/**
 * Contrato JSONB de public.get_student_academy_access() (migration 014).
 * Tipos locais — regenerar a partir do Supabase após staging quando disponível.
 */

export interface StudentAcademyAppPlan {
  slug: string;
  minutes_voice_per_day?: number | null;
  name?: string | null;
}

export interface StudentAcademyPlanSummary {
  id: string;
  status: string;
  plan_slug: string;
}

export interface StudentAcademyAccessPayload {
  hasAccess: boolean;
  reason?: 'not_authenticated';
  linkId?: string;
  academySubscriptionId?: string;
  subscriptionStatus?: string;
  planSlug?: string;
  plan?: StudentAcademyPlanSummary;
  appPlan?: StudentAcademyAppPlan | null;
}

export function parseStudentAcademyAccessPayload(data: unknown): StudentAcademyAccessPayload | null {
  if (data == null || typeof data !== 'object') {
    return null;
  }
  const row = data as Record<string, unknown>;
  if (typeof row.hasAccess !== 'boolean') {
    return null;
  }
  return {
    hasAccess: row.hasAccess,
    reason: row.reason === 'not_authenticated' ? 'not_authenticated' : undefined,
    linkId: typeof row.linkId === 'string' ? row.linkId : undefined,
    academySubscriptionId:
      typeof row.academySubscriptionId === 'string' ? row.academySubscriptionId : undefined,
    subscriptionStatus:
      typeof row.subscriptionStatus === 'string' ? row.subscriptionStatus : undefined,
    planSlug: typeof row.planSlug === 'string' ? row.planSlug : undefined,
    plan: parsePlanSummary(row.plan),
    appPlan: parseAppPlan(row.appPlan),
  };
}

function parsePlanSummary(value: unknown): StudentAcademyPlanSummary | undefined {
  if (value == null || typeof value !== 'object') {
    return undefined;
  }
  const p = value as Record<string, unknown>;
  if (typeof p.id !== 'string' || typeof p.status !== 'string' || typeof p.plan_slug !== 'string') {
    return undefined;
  }
  return { id: p.id, status: p.status, plan_slug: p.plan_slug };
}

function parseAppPlan(value: unknown): StudentAcademyAppPlan | null | undefined {
  if (value === null) {
    return null;
  }
  if (value == null || typeof value !== 'object') {
    return undefined;
  }
  const p = value as Record<string, unknown>;
  if (typeof p.slug !== 'string') {
    return undefined;
  }
  return {
    slug: p.slug,
    minutes_voice_per_day:
      typeof p.minutes_voice_per_day === 'number' ? p.minutes_voice_per_day : null,
    name: typeof p.name === 'string' ? p.name : null,
  };
}
