/**
 * Fase IA-A.5.3 — valida escopo contra vínculos reais (activeHat não é suficiente).
 */

import {
  getUserCompanyLinks,
  userHasCompanyAccess,
  type UserCompanyLink,
} from '../../userCompanyLinksService';
import { AI_CONTEXT_UNAUTHORIZED, AI_CONTEXT_UNSUPPORTED, AIProviderError } from '../errors';
import type { AIContextScope } from '../types';

function assertActiveStudentLicense(
  links: UserCompanyLink[],
  companyId: string,
): void {
  if (!userHasCompanyAccess(links, companyId)) {
    throw new AIProviderError(
      AI_CONTEXT_UNAUTHORIZED,
      'Sem licença de aluno ativa para o ambiente solicitado.',
    );
  }
}

/**
 * Rejeita companyId arbitrário; confirma contra RPC get_user_company_links.
 */
export async function validateAIContextScope(scope: AIContextScope): Promise<AIContextScope> {
  if (scope.kind === 'student_personal') {
    return scope;
  }

  if (scope.kind !== 'student_academy' && scope.kind !== 'student_personal_trainer') {
    throw new AIProviderError(AI_CONTEXT_UNSUPPORTED, 'Escopo de contexto não suportado nesta fase.');
  }

  const companyId = scope.companyId?.trim();
  if (!companyId) {
    throw new AIProviderError(
      AI_CONTEXT_UNAUTHORIZED,
      'Identificador do ambiente é obrigatório para este escopo.',
    );
  }

  const { ok, links } = await getUserCompanyLinks();
  if (!ok || links.length === 0) {
    throw new AIProviderError(
      AI_CONTEXT_UNAUTHORIZED,
      'Não foi possível validar vínculos para o contexto solicitado.',
    );
  }

  assertActiveStudentLicense(links, companyId);

  // Separação academia vs personal: um companyId por solicitação — sem mesclar tenants.
  return scope.kind === 'student_academy'
    ? { kind: 'student_academy', companyId }
    : { kind: 'student_personal_trainer', companyId };
}