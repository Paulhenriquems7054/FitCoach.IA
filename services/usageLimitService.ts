/**
 * Serviço para gerenciar limites de uso (voz e texto)
 * Monitora e controla o consumo de recursos do usuário
 */

import { getUser } from './databaseService';
import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import type { User } from '../types';
import { checkAccess, updateTrialStatus } from './trialAccessService';
import { isDeveloper } from '../utils/developerUtils';
import {
  allowVoiceOnTechnicalVerificationFailure,
  allowVoiceWithoutResolvedUser,
} from './usageLimitPolicy';

export interface VoiceUsageStatus {
    canUse: boolean;
    remainingDaily: number; // segundos restantes do limite diário (free)
    remainingBoost: number; // segundos restantes do boost (Ajuda Rápida)
    remainingReserve: number; // segundos restantes do banco de reserva
    totalRemaining: number; // total disponível (soma de todos)
    isUnlimited?: boolean;
    unlimitedUntil?: Date;
    error?: string;
}

export interface TextUsageStatus {
    canSend: boolean;
    countToday: number;
    limit: number;
    remaining: number;
    error?: string;
}

/**
 * Verifica se o usuário pode usar voz e retorna status
 */
export async function checkVoiceUsage(): Promise<VoiceUsageStatus> {
    console.log('[checkVoiceUsage] Iniciando verificação de uso de voz...');
    try {
        // Tentar buscar usuário do Supabase primeiro (dados mais atualizados)
        let user: User | null = null;
        try {
            const supabase = getSupabaseClient();
            const { data: { user: authUser } } = await supabase.auth.getUser();
            
            if (authUser) {
                console.log('[checkVoiceUsage] Usuário autenticado no Supabase encontrado:', authUser.id);
                const { authService } = await import('./supabaseService');
                const supabaseUser = await authService.getCurrentUserProfile();
                if (supabaseUser) {
                    console.log('[checkVoiceUsage] Perfil do Supabase carregado:', { username: supabaseUser.username, nome: supabaseUser.nome, role: supabaseUser.role });
                    user = supabaseUser;
                    // Sincronizar com IndexedDB local
                    try {
                        const { saveUser } = await import('./databaseService');
                        await saveUser(supabaseUser);
                    } catch (syncError) {
                        logger.warn('Erro ao sincronizar usuário do Supabase para IndexedDB', 'usageLimitService');
                    }
                } else {
                    console.log('[checkVoiceUsage] Perfil do Supabase não encontrado');
                }
            } else {
                console.log('[checkVoiceUsage] Nenhum usuário autenticado no Supabase');
            }
        } catch (supabaseError) {
            console.log('[checkVoiceUsage] Erro ao buscar do Supabase, usando IndexedDB local:', supabaseError);
            logger.debug('Não foi possível buscar do Supabase, usando IndexedDB local', 'usageLimitService');
        }
        
        // Se não conseguiu buscar do Supabase, usar IndexedDB local
        if (!user) {
            console.log('[checkVoiceUsage] Buscando usuário do IndexedDB local...');
            user = await getUser();
            if (user) {
                console.log('[checkVoiceUsage] Usuário do IndexedDB carregado:', { username: user.username, nome: user.nome, role: user.role });
            } else {
                console.log('[checkVoiceUsage] Nenhum usuário encontrado no IndexedDB');
            }
        }
        
        if (!user) {
            if (allowVoiceWithoutResolvedUser()) {
                console.log('[checkVoiceUsage] Usuário não encontrado — fail-open (VITE_USAGE_LIMIT_RELAXED)');
                return {
                    canUse: true,
                    remainingDaily: Infinity,
                    remainingBoost: 0,
                    remainingReserve: 0,
                    totalRemaining: Infinity,
                    isUnlimited: true,
                };
            }
            return {
                canUse: false,
                remainingDaily: 0,
                remainingBoost: 0,
                remainingReserve: 0,
                totalRemaining: 0,
                error: 'Usuário não autenticado. Faça login para usar voz.',
            };
        }
        
        // Desenvolvedor tem acesso ilimitado (verificação deve vir antes de qualquer outra)
        // Log detalhado para debug
        console.log(`[checkVoiceUsage] Verificando desenvolvedor - username: ${user.username || 'não definido'}, nome: ${user.nome || 'não definido'}, role: ${user.role || 'não definido'}`);
        logger.info(`Verificando desenvolvedor - username: ${user.username || 'não definido'}, nome: ${user.nome || 'não definido'}, role: ${user.role || 'não definido'}`, 'usageLimitService');
        const developerCheck = isDeveloper(user);
        console.log(`[checkVoiceUsage] Resultado verificação desenvolvedor: ${developerCheck}`);
        logger.info(`Resultado verificação desenvolvedor: ${developerCheck}`, 'usageLimitService');
        
        if (developerCheck) {
            console.log(`[checkVoiceUsage] ✅ Usuário identificado como desenvolvedor: ${user.username || user.nome} - RETORNANDO ACESSO ILIMITADO`);
            logger.info(`✅ Usuário identificado como desenvolvedor: ${user.username || user.nome}`, 'usageLimitService');
            return {
                canUse: true,
                remainingDaily: Infinity,
                remainingBoost: 0,
                remainingReserve: 0,
                totalRemaining: Infinity,
                isUnlimited: true
            };
        }
        
        console.log('[checkVoiceUsage] Usuário NÃO é desenvolvedor, continuando verificação normal...');
        
        // Verificar acesso baseado em trial
        const accessCheck = await checkAccess(user, 'voice');
        if (!accessCheck.allowed) {
            return {
                canUse: false,
                remainingDaily: 0,
                remainingBoost: 0,
                remainingReserve: 0,
                totalRemaining: 0,
                error: accessCheck.message || 'Trial expirado. Assine para continuar usando.'
            };
        }

        // Buscar dados atualizados do Supabase
        const supabase = getSupabaseClient();
        const { data: userData, error } = await supabase
            .from('users')
            .select('voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, last_usage_date, boost_minutes_balance, boost_expires_at')
            .eq('id', user.id || '')
            .single();

        const now = new Date();

        // Se não encontrar no Supabase, usar dados locais como fallback simples
        if (error || !userData) {
            // Verificar se é erro técnico (404, rede, etc) - FAIL-OPEN
            const errorCode = (error as any)?.code;
            const errorStatus = (error as any)?.status;
            const isTechnicalError = 
                errorCode === 'PGRST116' || 
                errorStatus === 404 || 
                error?.message?.includes('404') ||
                error?.message?.includes('network') ||
                error?.message?.includes('fetch');

            if (isTechnicalError && allowVoiceOnTechnicalVerificationFailure()) {
                console.warn('[checkVoiceUsage] Erro técnico — fail-open (VITE_USAGE_LIMIT_RELAXED)', error);
                return {
                    canUse: true,
                    remainingDaily: Infinity,
                    remainingBoost: 0,
                    remainingReserve: 0,
                    totalRemaining: Infinity,
                    isUnlimited: true,
                };
            }
            if (isTechnicalError) {
                return {
                    canUse: false,
                    remainingDaily: 0,
                    remainingBoost: 0,
                    remainingReserve: 0,
                    totalRemaining: 0,
                    error: 'Não foi possível verificar limites de voz. Tente novamente.',
                };
            }

            // Outro tipo de erro: tentar usar dados locais
            const dailyLimit = user.voiceDailyLimitSeconds || 900;
            const usedToday = user.voiceUsedTodaySeconds || 0;
            const reserveBalance = user.voiceBalanceUpsell || 0;

            const remainingDaily = Math.max(0, dailyLimit - usedToday);
            const totalRemaining = remainingDaily + reserveBalance;

            // Se dados locais também não têm limite, permitir uso (fail-open)
            if (totalRemaining <= 0 && !dailyLimit && allowVoiceOnTechnicalVerificationFailure()) {
                return {
                    canUse: true,
                    remainingDaily: Infinity,
                    remainingBoost: 0,
                    remainingReserve: 0,
                    totalRemaining: Infinity,
                    isUnlimited: true,
                };
            }

            return {
                canUse: totalRemaining > 0,
                remainingDaily,
                remainingBoost: 0,
                remainingReserve: reserveBalance,
                totalRemaining
            };
        }

        // Reset diário (free minutes) se necessário
        const today = now.toISOString().split('T')[0];
        const lastUsageDate = userData.last_usage_date ? new Date(userData.last_usage_date).toISOString().split('T')[0] : null;

        let usedToday = userData.voice_used_today_seconds || 0;
        if (lastUsageDate !== today) {
            usedToday = 0;
        }

        const dailyLimit = userData.voice_daily_limit_seconds || 900; // 15 min padrão
        const reserveBalance = userData.voice_balance_upsell || 0; // segundos

        // Boost (Ajuda Rápida) - do campo boost_minutes_balance
        let boostMinutes = userData.boost_minutes_balance || 0;
        const boostExpiresAt = userData.boost_expires_at ? new Date(userData.boost_expires_at) : null;

        if (boostExpiresAt && boostExpiresAt <= now) {
            // Boost expirado: considerar como 0
            boostMinutes = 0;
        }

        // Verificar recargas TURBO ativas na tabela recharges
        // Isso garante que recargas ativas sejam consideradas mesmo se ainda não aplicadas ao boost
        const { data: allTurboRecharges } = await supabase
            .from('recharges')
            .select('quantity, valid_until, expires_at')
            .eq('user_id', user.id || '')
            .eq('recharge_type', 'turbo')
            .eq('status', 'active')
            .order('created_at', { ascending: false });

        // Filtrar recargas válidas (que não expiraram)
        if (allTurboRecharges && allTurboRecharges.length > 0) {
            for (const recharge of allTurboRecharges) {
                const validUntil = recharge.valid_until || recharge.expires_at;
                if (validUntil) {
                    const validDate = new Date(validUntil);
                    if (validDate > now) {
                        // Adicionar quantidade da recarga (em minutos) ao boost
                        const rechargeMinutes = recharge.quantity || 0;
                        boostMinutes += rechargeMinutes;
                    }
                }
            }
        }

        const remainingDaily = Math.max(0, dailyLimit - usedToday);
        const remainingBoost = boostMinutes * 60; // Converter minutos para segundos
        const remainingReserve = reserveBalance;

        // Verificar ilimitado (Passe Livre 30 dias)
        const { data: activePassLibre } = await supabase
            .from('recharges')
            .select('expires_at')
            .eq('user_id', user.id || '')
            .eq('recharge_type', 'pass_libre')
            .eq('status', 'active')
            .gt('expires_at', now.toISOString())
            .order('expires_at', { ascending: false })
            .limit(1)
            .maybeSingle();

        let isUnlimited = false;
        let unlimitedUntil: Date | undefined;
        if (activePassLibre?.expires_at) {
            const exp = new Date(activePassLibre.expires_at);
            if (exp > now) {
                isUnlimited = true;
                unlimitedUntil = exp;
            }
        }

        const totalRemaining = isUnlimited
            ? Number.MAX_SAFE_INTEGER
            : remainingDaily + remainingBoost + remainingReserve;

        return {
            canUse: totalRemaining > 0,
            remainingDaily,
            remainingBoost,
            remainingReserve,
            totalRemaining,
            isUnlimited,
            unlimitedUntil
        };
    } catch (error: any) {
        // FAIL-OPEN: Em caso de erro técnico, permitir uso ao invés de bloquear
        const errorCode = error?.code;
        const errorStatus = error?.status;
        const isTechnicalError = 
            errorCode === 'PGRST116' || 
            errorStatus === 404 || 
            error?.message?.includes('404') ||
            error?.message?.includes('network') ||
            error?.message?.includes('fetch') ||
            error?.message?.includes('Failed to fetch');

        if (isTechnicalError && allowVoiceOnTechnicalVerificationFailure()) {
            logger.warn('Erro técnico voz — fail-open (relaxado)', 'usageLimitService', error);
            return {
                canUse: true,
                remainingDaily: Infinity,
                remainingBoost: 0,
                remainingReserve: 0,
                totalRemaining: Infinity,
                isUnlimited: true,
            };
        }

        logger.warn('Erro ao verificar uso de voz — fail-closed', 'usageLimitService', error);
        return {
            canUse: false,
            remainingDaily: 0,
            remainingBoost: 0,
            remainingReserve: 0,
            totalRemaining: 0,
            error: 'Não foi possível verificar limites de voz.',
        };
    }
}

/**
 * Consome segundos de voz (primeiro do limite diário, depois do upsell)
 */
export async function consumeVoiceSeconds(seconds: number): Promise<{ success: boolean; error?: string; code?: string }> {
    try {
        const user = await getUser();
        if (!user || !user.id) {
            return { success: false, error: 'Usuário não encontrado', code: 'NOT_AUTHENTICATED' };
        }

        if (isDeveloper(user)) {
            return { success: true, code: 'DEVELOPER_BYPASS' };
        }

        const supabase = getSupabaseClient();
        const { data, error } = await supabase.rpc('consume_b2c_voice_seconds', {
            p_seconds: Math.floor(seconds),
        });

        if (error) {
            logger.error('Erro RPC consume_b2c_voice_seconds', 'usageLimitService', error);
            return { success: false, error: 'Erro ao registrar consumo', code: 'OPERATIONAL_ERROR' };
        }

        const result = data as { ok?: boolean; code?: string; message?: string } | null;
        if (!result?.ok) {
            const code = result?.code ?? 'UNKNOWN';
            if (code === 'LIMIT_REACHED') {
                return { success: false, error: result?.message || 'LIMIT_REACHED', code };
            }
            return {
                success: false,
                error: result?.message || 'Erro ao registrar consumo',
                code,
            };
        }

        return { success: true, code: result.code };
    } catch (error) {
        logger.error('Erro ao consumir segundos de voz', 'usageLimitService', error);
        return { success: false, error: 'Erro ao processar consumo', code: 'OPERATIONAL_ERROR' };
    }
}

/**
 * Verifica se o usuário pode enviar mensagens de texto
 */
export async function checkTextUsage(): Promise<TextUsageStatus> {
    try {
        const user = await getUser();
        if (!user) {
            return {
                canSend: false,
                countToday: 0,
                limit: 600,
                remaining: 0,
                error: 'Usuário não encontrado'
            };
        }
        
        // Desenvolvedor tem acesso ilimitado
        if (isDeveloper(user)) {
            return {
                canSend: true,
                countToday: 0,
                limit: Infinity,
                remaining: Infinity
            };
        }
        
        // Atualizar status de trial e verificar acesso
        const updatedUser = await updateTrialStatus(user);
        const accessCheck = await checkAccess(updatedUser, 'chat');
        
        // Resetar contador se necessário
        await resetDailyCountersIfNeeded(updatedUser);
        
        // Se trial expirou: BLOQUEIO TOTAL (sem limite reduzido)
        let limit = 600; // padrão
        if (updatedUser.subscriptionStatus === 'expired') {
            // Trial expirado: bloquear completamente (não permitir uso)
            limit = 0;
        }

        // Buscar dados atualizados do Supabase
        const supabase = getSupabaseClient();
        const { data: userData, error } = await supabase
            .from('users')
            .select('text_msg_count_today, last_msg_date')
            .eq('id', user.id || '')
            .single();

        // limit já foi declarado acima (linha 368)
        let countToday = 0;

        if (!error && userData) {
            countToday = userData.text_msg_count_today || 0;
        } else {
            // Usar dados locais se não encontrar no Supabase
            countToday = user.textMsgCountToday || 0;
        }

        const remaining = Math.max(0, limit - countToday);
        
        // Se trial expirou: BLOQUEIO TOTAL
        if (updatedUser.subscriptionStatus === 'expired') {
            return {
                canSend: false,
                countToday: countToday,
                limit: 0,
                remaining: 0,
                error: 'Trial expirado. Assine um plano para continuar usando o chat.'
            };
        }

        return {
            canSend: countToday < limit,
            countToday,
            limit,
            remaining
        };
    } catch (error) {
        logger.error('Erro ao verificar uso de texto', 'usageLimitService', error);
        return {
            canSend: false,
            countToday: 0,
            limit: 600,
            remaining: 0,
            error: 'Erro ao verificar limites'
        };
    }
}

/**
 * Incrementa contador de mensagens de texto
 */
export async function incrementTextMessageCount(): Promise<{ success: boolean; error?: string; code?: string }> {
    try {
        const user = await getUser();
        if (!user || !user.id) {
            return { success: false, error: 'Usuário não encontrado', code: 'NOT_AUTHENTICATED' };
        }

        if (isDeveloper(user)) {
            return { success: true, code: 'DEVELOPER_BYPASS' };
        }

        const supabase = getSupabaseClient();
        const { data, error } = await supabase.rpc('consume_b2c_text_message');

        if (error) {
            logger.error('Erro RPC consume_b2c_text_message', 'usageLimitService', error);
            return { success: false, error: 'Erro ao registrar mensagem', code: 'OPERATIONAL_ERROR' };
        }

        const result = data as { ok?: boolean; code?: string; message?: string } | null;
        if (!result?.ok) {
            const code = result?.code ?? 'UNKNOWN';
            return {
                success: false,
                error: result?.message || 'Erro ao registrar mensagem',
                code,
            };
        }

        return { success: true, code: result.code };
    } catch (error) {
        logger.error('Erro ao incrementar contador de texto', 'usageLimitService', error);
        return { success: false, error: 'Erro ao processar', code: 'OPERATIONAL_ERROR' };
    }
}

/**
 * Reseta contadores diários se necessário
 */
async function resetDailyCountersIfNeeded(user: User): Promise<void> {
    try {
        if (!user.id) return;
        const supabase = getSupabaseClient();
        const { error } = await supabase.rpc('reset_b2c_daily_counters_if_needed');
        if (error) {
            logger.warn('Erro ao resetar contadores via RPC', 'usageLimitService', error);
        }
    } catch (error) {
        logger.warn('Erro ao resetar contadores', 'usageLimitService', error);
    }
}

