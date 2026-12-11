/**
 * Legado RPC 013 — adesão de aluno descontinuada (024.7). Use joinCodeService.
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { isSharedJoinCode } from '../utils/joinCodeUtils';

export interface ActivationResult {
  success: boolean;
  error?: string;
  subscription?: { id?: string; academySubscriptionId?: string };
}

export const DEPRECATED_ACADEMY_013_MESSAGE =
  'Adesão à academia usa o código compartilhado. Acesse Vincular à academia (#/academy-join).';

const ERROR_MAP: Record<string, string> = {
  deprecated_use_join_code: DEPRECATED_ACADEMY_013_MESSAGE,
  not_found: 'Código inválido ou expirado',
  inactive: 'Código inválido ou expirado',
  exhausted: 'Código esgotado. Todas as licenças foram usadas.',
  invalid_code: 'Código inválido',
  not_authenticated: 'Faça login para validar o código',
  already_linked: 'Você já está vinculado a uma academia.',
  already_activated: 'Você já ativou este código',
};

function mapRpcError(message: string): string {
  for (const [key, label] of Object.entries(ERROR_MAP)) {
    if (message.includes(key)) {
      return label;
    }
  }
  return 'Erro ao ativar código. Tente novamente.';
}

/**
 * Pré-validação (não consome licença).
 */
export async function previewAcademyActivationCode(code: string): Promise<{
  valid: boolean;
  error?: string;
}> {
  void code;
  return { valid: false, error: DEPRECATED_ACADEMY_013_MESSAGE };
}

/**
 * Ativa código de academia para o usuário autenticado (deve coincidir com userId).
 */
export async function validateAndActivateCode(
  userId: string,
  code: string
): Promise<ActivationResult> {
  void userId;
  if (isSharedJoinCode(code)) {
    return { success: false, error: DEPRECATED_ACADEMY_013_MESSAGE };
  }

  const supabase = getSupabaseClient();
  const { data: authUser } = await supabase.auth.getUser();

  if (!authUser.user || authUser.user.id !== userId) {
    return { success: false, error: 'Usuário não autenticado' };
  }

  return { success: false, error: DEPRECATED_ACADEMY_013_MESSAGE };
}
