/**
 * Serviço de Códigos B2B — validação e ativação via RPC (migration 011).
 * Criação de códigos apenas no backend (webhook / service_role).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { assertNoClientPaidActivation } from './billingSecurity';

export interface B2BCode {
  id: string;
  code: string;
  business_id: string;
  business_name?: string;
  plan_type: string;
  max_activations: number;
  current_activations: number;
  expires_at: string | null;
  created_at: string;
  status: 'active' | 'expired' | 'cancelled';
}

export function generateB2BCode(): string {
  const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  const numbers = '0123456789';
  let code = '';
  for (let i = 0; i < 3; i++) {
    code += letters.charAt(Math.floor(Math.random() * letters.length));
  }
  for (let i = 0; i < 5; i++) {
    code += numbers.charAt(Math.floor(Math.random() * numbers.length));
  }
  return code;
}

/**
 * Criação de código B2B — somente backend (webhook). Bloqueado no browser.
 */
export async function createB2BCode(
  paymentId: string,
  businessId: string,
  businessName: string,
  planType: string,
  maxActivations: number
): Promise<B2BCode> {
  assertNoClientPaidActivation('createB2BCode');
  void paymentId;
  void businessId;
  void businessName;
  void planType;
  void maxActivations;
  throw new Error('createB2BCode só pode ser executado via webhook/backend.');
}

const B2B_ERROR_MAP: Record<string, string> = {
  not_found: 'Código não encontrado',
  inactive: 'Código cancelado',
  expired: 'Código expirado',
  exhausted: 'Código esgotado. Todas as licenças foram usadas.',
  already_activated: 'Você já ativou este código',
};

export async function validateB2BCode(code: string): Promise<{
  valid: boolean;
  error?: string;
  planType?: string;
}> {
  const supabase = getSupabaseClient();
  const { data, error } = await supabase.rpc('preview_b2b_code', {
    p_code: code.trim(),
  });

  if (error) {
    logger.error('Erro RPC preview_b2b_code', 'b2bCodeService', error);
    return { valid: false, error: 'Erro ao validar código' };
  }

  if (!data?.valid) {
    const key = data?.error as string | undefined;
    return { valid: false, error: (key && B2B_ERROR_MAP[key]) || 'Código inválido' };
  }

  return { valid: true, planType: data.planType as string | undefined };
}

export async function activateB2BCode(
  code: string,
  userId: string
): Promise<{
  success: boolean;
  error?: string;
  planType?: string;
}> {
  const supabase = getSupabaseClient();
  const { data: authUser } = await supabase.auth.getUser();
  if (!authUser.user || authUser.user.id !== userId) {
    return { success: false, error: 'Usuário não autenticado' };
  }

  const { data, error } = await supabase.rpc('activate_b2b_code', {
    p_code: code.trim(),
  });

  if (error) {
    logger.error('Erro RPC activate_b2b_code', 'b2bCodeService', error);
    const msg = error.message || '';
    for (const [key, label] of Object.entries(B2B_ERROR_MAP)) {
      if (msg.includes(key)) {
        return { success: false, error: label };
      }
    }
    return { success: false, error: 'Erro ao ativar código. Tente novamente.' };
  }

  logger.info(`Código B2B ativado para usuário ${userId}`, 'b2bCodeService');
  return { success: true, planType: data?.planType as string | undefined };
}

/**
 * Lista códigos da própria empresa (business_id = usuário autenticado).
 */
export async function getB2BCodesByBusiness(businessId: string): Promise<B2BCode[]> {
  const supabase = getSupabaseClient();
  const { data: authUser } = await supabase.auth.getUser();
  if (!authUser.user || authUser.user.id !== businessId) {
    logger.warn('Tentativa de listar códigos B2B de outro business', 'b2bCodeService');
    return [];
  }

  const { data, error } = await supabase
    .from('b2b_codes')
    .select(
      'id, code, business_id, business_name, plan_type, max_activations, current_activations, expires_at, created_at, status'
    )
    .eq('business_id', businessId)
    .order('created_at', { ascending: false });

  if (error) {
    logger.error('Erro ao buscar códigos B2B', 'b2bCodeService', error);
    return [];
  }

  return (data || []).map((row) => ({
    id: row.id,
    code: row.code,
    business_id: row.business_id,
    business_name: row.business_name || undefined,
    plan_type: row.plan_type,
    max_activations: row.max_activations,
    current_activations: row.current_activations,
    expires_at: row.expires_at,
    created_at: row.created_at,
    status: row.status as B2BCode['status'],
  }));
}

export async function getB2BCodeStats(codeId: string): Promise<{
  totalActivations: number;
  activeUsers: number;
  recentActivations: Array<{
    userId: string;
    userName: string;
    activatedAt: string;
  }>;
}> {
  const supabase = getSupabaseClient();
  const { data: authUser } = await supabase.auth.getUser();
  if (!authUser.user) {
    return { totalActivations: 0, activeUsers: 0, recentActivations: [] };
  }

  const { data: codeRow } = await supabase
    .from('b2b_codes')
    .select('id, business_id')
    .eq('id', codeId)
    .maybeSingle();

  if (!codeRow || codeRow.business_id !== authUser.user.id) {
    return { totalActivations: 0, activeUsers: 0, recentActivations: [] };
  }

  const { data: activations, error } = await supabase
    .from('b2b_code_activations')
    .select(
      `
      user_id,
      activated_at,
      users:user_id (
        nome,
        username
      )
    `
    )
    .eq('code_id', codeId)
    .order('activated_at', { ascending: false });

  if (error) {
    logger.error('Erro ao buscar estatísticas do código B2B', 'b2bCodeService', error);
    return { totalActivations: 0, activeUsers: 0, recentActivations: [] };
  }

  const recentActivations = (activations || []).map((activation: Record<string, unknown>) => {
    const users = activation.users as { nome?: string; username?: string } | null;
    return {
      userId: activation.user_id as string,
      userName: users?.nome || users?.username || 'Usuário',
      activatedAt: activation.activated_at as string,
    };
  });

  return {
    totalActivations: activations?.length || 0,
    activeUsers: activations?.length || 0,
    recentActivations,
  };
}

export async function expireB2BCode(codeId: string): Promise<void> {
  assertNoClientPaidActivation('expireB2BCode');
  void codeId;
  throw new Error('expireB2BCode deve ser executado via backend.');
}
