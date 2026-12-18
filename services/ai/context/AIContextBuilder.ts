/**
 * Fase IA-A.5.3 / IA-A.5.5 / R1 — contexto Coach via RPC (não confia em scope do cliente).
 * Não importa databaseService nem histórico IndexedDB/RAM.
 */

import type { ResolvedCoachContext } from '../../coach/resolvedCoachContextTypes';
import { resolveCoachContext } from '../../coach/resolveCoachContextService';
import type { CoachContextHints } from '../../coach/resolvedCoachContextTypes';
import type { AIContextScope } from '../types';
import { coachContextHintsFromScope } from './coachContextHints';

export type ResolvedAIContext = {
  coachContext: ResolvedCoachContext;
  scope: AIContextScope;
  scopeInstruction: string;
};

function scopeInstructionFor(ctx: ResolvedCoachContext): string {
  switch (ctx.contextKind) {
    case 'student_b2c':
      return 'Contexto: treino pessoal (B2C). Não assuma dados de academias ou personais sem vínculo comprovado nesta sessão.';
    case 'student_company':
      return `Contexto: aluno com licença ativa na empresa ${ctx.companyId}. Não misture dados de outros vínculos ou tenants.`;
    case 'legacy_b2b_academy':
      return `Contexto: aluno com vínculo legado B2B (assinatura ${ctx.legacyAcademySubscriptionId ?? 'ativa'}). Não tratar como company multi-tenant sem migração explícita.`;
    case 'staff_company':
      return `Contexto: colaborador (${ctx.membershipRole ?? 'staff'}) na empresa ${ctx.companyId}. Não assumir privilégios de proprietário nem dados de alunos sem ferramentas autorizadas.`;
    default:
      return 'Contexto Coach validado pelo servidor.';
  }
}

export function resolvedCoachContextToAIContextScope(ctx: ResolvedCoachContext): AIContextScope {
  switch (ctx.contextKind) {
    case 'student_company':
      return { kind: 'student_academy', companyId: ctx.companyId! };
    case 'student_b2c':
    case 'legacy_b2b_academy':
      return { kind: 'student_personal' };
    case 'staff_company':
      return { kind: 'student_personal' };
    default:
      return { kind: 'student_personal' };
  }
}

/**
 * Resolve contexto autoritativo no backend e produz instrução mínima para o system prompt.
 * Não inclui histórico IndexedDB/RAM nem dados de treino.
 */
export async function resolveAIContextAuthorized(
  hints: CoachContextHints,
): Promise<ResolvedAIContext> {
  const coachContext = await resolveCoachContext(hints);
  return {
    coachContext,
    scope: resolvedCoachContextToAIContextScope(coachContext),
    scopeInstruction: scopeInstructionFor(coachContext),
  };
}

/**
 * @deprecated IA-A.5.5 — usar resolveAIContextAuthorized. Mantido para compatibilidade de testes legados.
 */
export async function resolveAIContext(
  scope: AIContextScope,
  _profile: unknown,
): Promise<ResolvedAIContext> {
  const hints = coachContextHintsFromScope(scope);
  return resolveAIContextAuthorized(hints);
}