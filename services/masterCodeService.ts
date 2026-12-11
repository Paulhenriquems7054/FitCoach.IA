/**
 * Serviço para validação de Código Mestre (Master Code)
 * Validação e resgate somente via RPC no backend (migration 011).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';

export interface MasterCodeValidationResult {
    isValid: boolean;
    error?: string;
    company?: {
        id: string;
        name: string;
        masterCode?: string;
        planType: string;
        status: string;
    };
}

const ERROR_MAP: Record<string, string> = {
    not_found: 'Código mestre não encontrado ou academia inativa',
    no_licenses: 'Academia atingiu o limite de licenças. Entre em contato com a academia.',
    invalid_code: 'Código inválido',
    use_join_code:
        'Este código é da academia. Crie sua conta, faça login e use Vincular à academia (#/academy-join).',
};

export async function validateMasterCode(
    masterCode: string
): Promise<MasterCodeValidationResult> {
    try {
        const supabase = getSupabaseClient();
        const { data, error } = await supabase.rpc('validate_master_code', {
            p_code: masterCode.trim(),
        });

        if (error) {
            logger.error('Erro RPC validate_master_code', 'masterCodeService', error);
            return { isValid: false, error: 'Erro ao validar código mestre. Tente novamente.' };
        }

        if (!data?.isValid) {
            const key = data?.error as string | undefined;
            return {
                isValid: false,
                error: (key && ERROR_MAP[key]) || 'Código mestre inválido',
            };
        }

        const company = data.company as Record<string, unknown>;
        return {
            isValid: true,
            company: {
                id: String(company.id),
                name: String(company.name),
                planType: String(company.planType || 'academy_starter_mini'),
                status: String(company.status),
            },
        };
    } catch (error) {
        logger.error('Erro ao validar código mestre', 'masterCodeService', error);
        return {
            isValid: false,
            error: 'Erro ao validar código mestre. Tente novamente.',
        };
    }
}

/**
 * Vincula usuário autenticado à academia via código mestre (atômico no servidor).
 */
/**
 * Apenas claim de proprietário/administrador da academia (RPC 023b).
 * Alunos devem usar {@link redeemCompanyJoinCode} em joinCodeService.
 */
export async function linkUserToCompanyByMasterCode(
    masterCode: string,
    userId: string,
    userEmail?: string
): Promise<{ success: boolean; companyId?: string; error?: string; isAdmin?: boolean }> {
    void userEmail;
    try {
        const supabase = getSupabaseClient();
        const { data: authUser } = await supabase.auth.getUser();
        if (!authUser.user || authUser.user.id !== userId) {
            return { success: false, error: 'Usuário não autenticado' };
        }

        const { data, error } = await supabase.rpc('redeem_master_code', {
            p_code: masterCode.trim(),
        });

        if (error) {
            logger.error('Erro RPC redeem_master_code', 'masterCodeService', error);
            return { success: false, error: 'Erro ao vincular à academia. Tente novamente.' };
        }

        const row = (data ?? {}) as Record<string, unknown>;

        if (row.error === 'use_join_code') {
            return { success: false, error: ERROR_MAP.use_join_code };
        }

        if (!row.ok) {
            if (row.error === 'invalid_code' || row.error === 'owner_already_claimed') {
                return { success: false, error: ERROR_MAP.not_found };
            }
            if (row.error === 'email_mismatch') {
                return {
                    success: false,
                    error: 'O e-mail da conta deve coincidir com o cadastro administrativo da academia.',
                };
            }
            return { success: false, error: 'Erro ao vincular à academia. Tente novamente.' };
        }

        return {
            success: true,
            companyId: (row.company_id ?? row.companyId) as string | undefined,
            isAdmin: true,
        };
    } catch (error) {
        logger.error('Erro ao vincular usuário à academia', 'masterCodeService', error);
        return {
            success: false,
            error: 'Erro ao vincular à academia. Tente novamente.',
        };
    }
}
