/**
 * Fase IA-A.5.5 — mapeia escopo do request para hints (não autoritativos).
 */

import type { CoachContextHints, CoachContextIntent } from '../../coach/resolvedCoachContextTypes';
import type { AIContextScope } from '../types';

export function coachContextHintsFromScope(scope: AIContextScope): CoachContextHints {
  switch (scope.kind) {
    case 'student_personal':
      return { intent: 'student_self' };
    case 'student_academy':
      return { intent: 'student_company', companyIdHint: scope.companyId };
    case 'student_personal_trainer':
      return { intent: 'personal_client', companyIdHint: scope.companyId };
    default:
      return { intent: 'student_self' };
  }
}