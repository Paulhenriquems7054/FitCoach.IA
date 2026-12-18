/**
 * Fase IA-A.5.5 — contrato alinhado à RPC resolve_coach_context (migration 054).
 */

export type CoachContextIntent =
  | 'student_self'
  | 'student_company'
  | 'staff_company'
  | 'personal_client';

export type CoachContextKind =
  | 'student_b2c'
  | 'student_company'
  | 'staff_company'
  | 'legacy_b2b_academy';

export type CoachLinkSource =
  | 'company_license'
  | 'company_membership'
  | 'legacy_student_academy_link'
  | 'none';

export type CoachPermittedAction =
  | 'coach.chat'
  | 'coach.view_company_students_meta';

export type ResolvedCoachContext = {
  ok: true;
  code: 'OK';
  userId: string;
  contextKind: CoachContextKind;
  companyId: string | null;
  linkSource: CoachLinkSource;
  membershipRole: string | null;
  seatRole: string | null;
  linkStatus: string | null;
  legacyAcademySubscriptionId: string | null;
  permittedActions: CoachPermittedAction[];
};

export type CoachContextResolutionFailure = {
  ok: false;
  code: string;
  userId?: string | null;
  message?: string;
};

export type CoachContextHints = {
  /** Apenas UX — servidor valida contra vínculos reais. */
  intent: CoachContextIntent;
  companyIdHint?: string | null;
};