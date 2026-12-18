/**
 * Serviço de integração com Supabase
 * Substitui o IndexedDB por Supabase para suporte a assinaturas e multi-tenancy
 */

import { createClient, SupabaseClient } from '@supabase/supabase-js';
import type { User } from '../types';
import { logger } from '../utils/logger';

// Tipos para Supabase
export interface Database {
  public: {
    Tables: {
      users: {
        Row: {
          id: string;
          nome: string;
          username: string | null;
          photo_url: string | null;
          idade: number;
          genero: 'Masculino' | 'Feminino';
          peso: number;
          altura: number;
          objetivo: string;
          points: number;
          discipline_score: number;
          completed_challenge_ids: string[];
          is_anonymized: boolean;
          role: 'user' | 'professional';
          gym_id: string | null;
          gym_role: 'student' | 'admin' | 'trainer' | 'receptionist' | null;
          is_gym_managed: boolean;
          matricula: string | null;
          data_permissions: any;
          security_settings: any;
          access_blocked: boolean;
          blocked_at: string | null;
          blocked_by: string | null;
          blocked_reason: string | null;
          last_sync_at: string | null;
          gym_server_url: string | null;
          // Controle de Plano
          plan_type: 'free' | 'monthly' | 'annual_vip' | 'academy_starter_mini' | 'academy_starter' | 'academy_growth' | 'academy_pro' | 'personal_team_5' | 'personal_team_15' | null;
          subscription_status: 'active' | 'inactive' | 'expired' | null;
          expiry_date: string | null;
          // Controle de Voz
          voice_daily_limit_seconds: number | null;
          voice_used_today_seconds: number | null;
          voice_balance_upsell: number | null;
          last_usage_date: string | null;
          // Controle de Chat
          text_msg_count_today: number | null;
          last_msg_date: string | null;
          // Nota: email não está na tabela users, está em auth.users
          // email: string | null; // Removido - não existe na tabela
          created_at: string;
          updated_at: string;
        };
        Insert: Omit<Database['public']['Tables']['users']['Row'], 'id' | 'created_at' | 'updated_at' | 'email'> & {
          id?: string;
          email?: string | null; // Opcional - pode não existir na tabela
        };
        Update: Partial<Database['public']['Tables']['users']['Insert']>;
      };
      subscription_plans: {
        Row: {
          id: string;
          name: string;
          display_name: string;
          description: string | null;
          price_monthly: number;
          price_yearly: number | null;
          currency: string;
          limits: any;
          features: any;
          is_active: boolean;
          is_visible: boolean;
          created_at: string;
          updated_at: string;
        };
      };
      user_subscriptions: {
        Row: {
          id: string;
          user_id: string;
          plan_id: string;
          status: 'active' | 'canceled' | 'expired' | 'past_due' | 'trialing';
          billing_cycle: 'monthly' | 'yearly';
          current_period_start: string;
          current_period_end: string;
          cancel_at_period_end: boolean;
          canceled_at: string | null;
          trial_start: string | null;
          trial_end: string | null;
          payment_method_id: string | null;
          payment_provider: string;
          created_at: string;
          updated_at: string;
        };
        Insert: Omit<Database['public']['Tables']['user_subscriptions']['Row'], 'id' | 'created_at' | 'updated_at'> & {
          id?: string;
        };
        Update: Partial<Database['public']['Tables']['user_subscriptions']['Insert']>;
      };
      payments: {
        Row: {
          id: string;
          subscription_id: string | null;
          user_id: string;
          amount: number;
          currency: string;
          status: 'pending' | 'processing' | 'succeeded' | 'failed' | 'refunded' | 'canceled';
          payment_method: string | null;
          payment_provider: string;
          provider_payment_id: string | null;
          description: string | null;
          metadata: any;
          paid_at: string | null;
          created_at: string;
          updated_at: string;
        };
      };
      invoices: {
        Row: {
          id: string;
          payment_id: string | null;
          subscription_id: string | null;
          user_id: string;
          invoice_number: string;
          amount: number;
          currency: string;
          status: 'draft' | 'open' | 'paid' | 'void' | 'uncollectible';
          period_start: string | null;
          period_end: string | null;
          customer_name: string | null;
          customer_email: string | null;
          customer_address: any;
          line_items: any;
          invoice_pdf_url: string | null;
          hosted_invoice_url: string | null;
          due_date: string | null;
          paid_at: string | null;
          created_at: string;
          updated_at: string;
        };
      };
      gyms: {
        Row: {
          id: string;
          name: string;
          owner_id: string | null;
          address: string | null;
          phone: string | null;
          email: string | null;
          website: string | null;
          settings: any;
          subscription_plan_id: string | null;
          is_active: boolean;
          created_at: string;
          updated_at: string;
        };
      };
      preconfigured_workouts: {
        Row: {
          id: string;
          user_id: string;
          gym_id: string | null;
          nome: string;
          categoria: string;
          nivel: string;
          objetivo: string[];
          genero: string | null;
          duracao_semanas: number | null;
          mes: number | null;
          workout_data: any;
          arquivo_origem: string;
          data_importacao: string;
          versao: number;
          created_at: string;
          updated_at: string;
        };
        Insert: Omit<Database['public']['Tables']['preconfigured_workouts']['Row'], 'id' | 'created_at' | 'updated_at'> & {
          id?: string;
        };
        Update: Partial<Database['public']['Tables']['preconfigured_workouts']['Insert']>;
      };
    };
  };
}

let supabaseClient: SupabaseClient<Database> | null = null;

/**
 * Inicializa o cliente Supabase
 */
export function initSupabase(): SupabaseClient<Database> {
  if (supabaseClient) {
    return supabaseClient;
  }

  const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
  const publishableKey =
    import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim() ||
    import.meta.env.VITE_SUPABASE_ANON_KEY;
  const supabaseAnonKey = publishableKey;

  // Verificar se as variáveis estão configuradas
  const urlIsExample = supabaseUrl && (supabaseUrl.includes('seu-projeto') || supabaseUrl === 'https://seu-projeto.supabase.co');
  const keyIsExample =
    supabaseAnonKey &&
    (supabaseAnonKey.includes('sua_chave') || supabaseAnonKey === 'sua_chave_anon_key_aqui');

  if (!supabaseUrl || !supabaseAnonKey || urlIsExample || keyIsExample) {
    // Diagnóstico mais detalhado
    const urlStatus = !supabaseUrl ? 'não encontrado' : (urlIsExample ? 'valor de exemplo' : 'configurado');
    const keyStatus = !supabaseAnonKey ? 'não encontrado' : (keyIsExample ? 'valor de exemplo' : 'configurado');
    
    let actionMessage = '';
    if (!supabaseUrl || !supabaseAnonKey) {
      actionMessage = `
⚠️  PROBLEMA: Variáveis não estão sendo carregadas pelo Vite!

Possíveis causas:
1. O servidor não foi reiniciado após criar/modificar .env.local
2. O arquivo .env.local não está na raiz do projeto
3. As variáveis não começam com VITE_

SOLUÇÃO:
1. Pare o servidor completamente (Ctrl+C)
2. Certifique-se de que .env.local está na raiz (mesmo nível do package.json)
3. Verifique se as variáveis começam com VITE_SUPABASE_URL e VITE_SUPABASE_ANON_KEY
4. Reinicie o servidor: npm run dev
      `.trim();
    } else {
      actionMessage = `
⚠️  PROBLEMA: Arquivo .env.local contém valores de EXEMPLO!

AÇÃO NECESSÁRIA:
1. Abra o arquivo .env.local na raiz do projeto
2. Acesse: https://app.supabase.com/project/seu-projeto/settings/api
3. Copie o "Project URL" e substitua em VITE_SUPABASE_URL
4. Copie a chave "anon public" e substitua em VITE_SUPABASE_ANON_KEY
5. REINICIE o servidor (pare com Ctrl+C e execute: npm run dev)
      `.trim();
    }

    const errorMessage = `
Supabase não configurado!

${actionMessage}

Status atual:
- VITE_SUPABASE_URL: ${urlStatus}${supabaseUrl ? ` (${supabaseUrl.substring(0, 50)}...)` : ''}
- VITE_SUPABASE_ANON_KEY: ${keyStatus}${supabaseAnonKey ? ` (${supabaseAnonKey.substring(0, 30)}...)` : ''}

💡 DICA: Se você acabou de criar/modificar o .env.local, REINICIE o servidor!
    `.trim();
    throw new Error(errorMessage);
  }

  supabaseClient = createClient<Database>(supabaseUrl, supabaseAnonKey, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  });

  logger.info('Cliente Supabase inicializado', 'supabaseService');
  return supabaseClient;
}

/**
 * Obtém o cliente Supabase
 */
export function getSupabaseClient(): SupabaseClient<Database> {
  if (!supabaseClient) {
    return initSupabase();
  }
  return supabaseClient;
}

/**
 * Converte User do tipo local para formato do Supabase
 */
function userToSupabase(user: User, userId?: string): Database['public']['Tables']['users']['Insert'] {
  return {
    id: userId || (user as any).id || undefined,
    nome: user.nome,
    username: user.username || null,
    photo_url: user.photoUrl || null,
    idade: user.idade,
    genero: user.genero,
    peso: Number(user.peso),
    altura: Number(user.altura),
    objetivo: user.objetivo,
    points: user.points,
    discipline_score: user.disciplineScore,
    completed_challenge_ids: user.completedChallengeIds || [],
    is_anonymized: user.isAnonymized || false,
    // Papel global no SaaS (user/professional/developer)
    role: user.role || 'user',
    // ====== Multi-tenant B2B2C ======
    // Nova coluna: academy_id (academia dona da conta B2B)
    academy_id: user.academyId || user.gymId || null,
    // Papel dentro da academia: admin_academy | personal | student
    tenant_role: user.tenantRole || null,
    // Campos legados de gym (mantidos para compatibilidade com código antigo / migrações)
    gym_id: user.gymId || user.academyId || null,
    gym_role: user.gymRole || null,
    is_gym_managed: user.isGymManaged || false,
    matricula: user.matricula || null,
    data_permissions: user.dataPermissions || {
      allowWeightHistory: true,
      allowWorkoutData: true,
      allowChatHistory: true,
    },
    security_settings: user.securitySettings || {
      biometricEnabled: false,
      securityNotifications: true,
    },
    access_blocked: user.accessBlocked || false,
    blocked_at: user.blockedAt || null,
    blocked_by: user.blockedBy || null,
    blocked_reason: user.blockedReason || null,
    last_sync_at: user.lastSyncAt || null,
    gym_server_url: user.gymServerUrl || null,
    // Novos campos de plano, voz e chat
    plan_type: (user.planType || 'free') as any,
    subscription_status: (user.subscriptionStatus || 'trial') as any,
    expiry_date: user.expiryDate || null,
    voice_daily_limit_seconds: user.voiceDailyLimitSeconds || 900,
    voice_used_today_seconds: user.voiceUsedTodaySeconds || 0,
    voice_balance_upsell: user.voiceBalanceUpsell || 0,
    last_usage_date: user.lastUsageDate || null,
    text_msg_count_today: user.textMsgCountToday || 0,
    last_msg_date: user.lastMsgDate || null,
    // Email: não incluir se a coluna não existir (será obtido do auth.users se necessário)
    // email: (user as any).email || null,
  };
}

/**
 * Converte dados do Supabase para User local
 */
function supabaseToUser(row: Database['public']['Tables']['users']['Row']): User {
  return {
    id: row.id,
    nome: row.nome,
    username: row.username || undefined,
    photoUrl: row.photo_url || undefined,
    idade: row.idade,
    genero: row.genero,
    peso: Number(row.peso),
    altura: Number(row.altura),
    objetivo: row.objetivo as any,
    points: row.points,
    disciplineScore: row.discipline_score,
    completedChallengeIds: row.completed_challenge_ids || [],
    isAnonymized: row.is_anonymized,
    weightHistory: [], // Será carregado separadamente
    // Papel global no SaaS
    role: (row.role as any) || 'user',
    subscription: 'free', // Será determinado pela assinatura ativa
    // ====== Multi-tenant B2B2C ======
    academyId: (row as any).academy_id || row.gym_id || undefined,
    tenantRole: ((row as any).tenant_role as any) || null,
    // Campos legados de gym (mantidos por compatibilidade)
    gymId: row.gym_id || undefined,
    gymRole: row.gym_role || undefined,
    isGymManaged: row.is_gym_managed,
    matricula: row.matricula || undefined,
    dataPermissions: row.data_permissions,
    securitySettings: row.security_settings,
    accessBlocked: row.access_blocked,
    blockedAt: row.blocked_at || undefined,
    blockedBy: row.blocked_by || undefined,
    blockedReason: row.blocked_reason || undefined,
    lastSyncAt: row.last_sync_at || undefined,
    gymServerUrl: row.gym_server_url || undefined,
    // Novos campos de plano, voz e chat
    planType: row.plan_type || undefined,
    subscriptionStatus: row.subscription_status || undefined,
    expiryDate: row.expiry_date || undefined,
    voiceDailyLimitSeconds: row.voice_daily_limit_seconds || undefined,
    voiceUsedTodaySeconds: row.voice_used_today_seconds || undefined,
    voiceBalanceUpsell: row.voice_balance_upsell || undefined,
    lastUsageDate: row.last_usage_date || undefined,
    textMsgCountToday: row.text_msg_count_today || undefined,
    lastMsgDate: row.last_msg_date || undefined,
  };
}

/**
 * Atualiza apenas campos de perfil permitidos (RPC update_own_profile).
 * Não envia billing, roles, gym_role ou contadores — Fase 021-A.
 */
export async function saveUserToSupabase(user: User): Promise<User> {
  const supabase = getSupabaseClient();
  const userId = user.id || (await supabase.auth.getUser()).data.user?.id;

  if (!userId) {
    throw new Error('Usuário não autenticado');
  }

  const { updateOwnProfileAllowlisted } = await import('./platformAuthorizationService');
  const profileFields: Record<string, unknown> = {
    nome: user.nome,
    username: user.username ?? null,
    photo_url: user.photoUrl ?? null,
    idade: user.idade,
    genero: user.genero,
    peso: user.peso,
    altura: user.altura,
    objetivo: user.objetivo,
    data_permissions: user.dataPermissions,
    security_settings: user.securitySettings,
  };

  const result = await updateOwnProfileAllowlisted(profileFields);
  if (!result.ok) {
    throw new Error(result.error || 'Erro ao atualizar perfil');
  }

  const refreshed = await getUserFromSupabase(userId);
  if (refreshed) {
    return refreshed;
  }

  return user;
}

/**
 * Obtém um usuário do Supabase
 */
export async function getUserFromSupabase(userId?: string): Promise<User | null> {
  const supabase = getSupabaseClient();
  const targetUserId = userId || (await supabase.auth.getUser()).data.user?.id;

  if (!targetUserId) {
    return null;
  }

  const { data, error } = await supabase
    .from('users')
    .select('*')
    .eq('id', targetUserId)
    .single();

  if (error) {
    if (error.code === 'PGRST116') {
      // Usuário não encontrado
      return null;
    }
    logger.error('Erro ao obter usuário do Supabase', 'supabaseService', error);
    throw new Error(`Erro ao obter usuário: ${error.message}`);
  }

  if (!data) {
    return null;
  }

  // Carregar histórico de peso
  const weightHistory = await getWeightHistoryFromSupabase(targetUserId);
  const user = supabaseToUser(data);
  user.weightHistory = weightHistory;

  return user;
}

/**
 * Obtém histórico de peso do Supabase
 */
export async function getWeightHistoryFromSupabase(userId: string): Promise<{ date: string; weight: number }[]> {
  const supabase = getSupabaseClient();

  const { data, error } = await supabase
    .from('weight_history')
    .select('date, weight')
    .eq('user_id', userId)
    .order('date', { ascending: false });

  if (error) {
    logger.error('Erro ao obter histórico de peso', 'supabaseService', error);
    return [];
  }

  return (data || []).map((entry) => ({
    date: entry.date,
    weight: Number(entry.weight),
  }));
}

/**
 * Obtém a assinatura ativa do usuário
 */
export async function getActiveSubscription(userId?: string, userEmail?: string, username?: string): Promise<Database['public']['Tables']['user_subscriptions']['Row'] | null> {
  const supabase = getSupabaseClient();
  
  let targetUserId = userId;
  
  // Se não tem userId, tentar buscar pelo email ou username
  if (!targetUserId) {
    // Nota: email não está na tabela users (está em auth.users)
    // Para buscar por email, use auth.users ou uma função SQL que acesse auth.users
    // Por enquanto, pulamos a busca por email e vamos direto para username
    if (userEmail) {
      logger.debug(`Email fornecido (${userEmail}), mas não buscando na tabela users (coluna não existe)`, 'supabaseService');
      // TODO: Implementar busca por email via auth.users ou função SQL se necessário
    }
    
    // Se não encontrou pelo email, tentar pelo username
    if (!targetUserId && username) {
      const { data: userData, error: usernameError } = await supabase
        .from('users')
        .select('id')
        .eq('username', username)
        .maybeSingle();
      
      if (userData && !usernameError) {
        targetUserId = userData.id;
        logger.info(`Usuário encontrado pelo username: ${username}`, 'supabaseService');
      } else if (usernameError) {
        logger.warn(`Erro ao buscar usuário por username: ${usernameError.message}`, 'supabaseService');
      }
    }
    
    // Se ainda não encontrou, tentar buscar todas as assinaturas ativas e verificar
    if (!targetUserId && username) {
      // Buscar usuários com username similar (pode ter diferenças de formatação)
      // Nota: não selecionar 'email' pois essa coluna não existe na tabela users (está em auth.users)
      const { data: usersData } = await supabase
        .from('users')
        .select('id, username')
        .ilike('username', `%${username}%`);
      
      if (usersData && usersData.length > 0) {
        targetUserId = usersData[0].id;
        logger.info(`Usuário encontrado por busca parcial de username: ${username}`, 'supabaseService');
      }
    }
  }

  if (!targetUserId) {
    logger.warn(`Usuário não encontrado no Supabase. Email: ${userEmail}, Username: ${username}`, 'supabaseService');
    return null;
  }

  logger.info(`Buscando assinatura para userId: ${targetUserId}`, 'supabaseService');
  
  const { data, error } = await supabase
    .from('user_subscriptions')
    .select('*')
    .eq('user_id', targetUserId)
    // Considerar tanto assinaturas ativas quanto em período de teste ('trialing')
    .in('status', ['active', 'trialing'])
    .maybeSingle();

  if (error) {
    if (error.code === 'PGRST116') {
      logger.info('Nenhuma assinatura ativa encontrada', 'supabaseService');
      return null;
    }
    logger.error('Erro ao obter assinatura', 'supabaseService', error);
    return null;
  }

  if (data) {
    logger.info(`Assinatura ativa encontrada: ${data.id}`, 'supabaseService');
  }

  return data;
}

/**
 * Obtém todos os planos de assinatura disponíveis
 */
export async function getSubscriptionPlans(): Promise<Database['public']['Tables']['subscription_plans']['Row'][]> {
  const supabase = getSupabaseClient();

  const { data, error } = await supabase
    .from('subscription_plans')
    .select('*')
    .eq('is_active', true)
    .eq('is_visible', true)
    .order('price_monthly', { ascending: true });

  if (error) {
    logger.error('Erro ao obter planos de assinatura', 'supabaseService', error);
    return [];
  }

  return data || [];
}

/**
 * Cria uma nova assinatura para o usuário
 */
export async function createSubscription(
  _planId: string,
  _billingCycle: 'monthly' | 'yearly' = 'monthly',
  _userId?: string
): Promise<Database['public']['Tables']['user_subscriptions']['Row']> {
  throw new Error(
    'createSubscription foi descontinuado no cliente. Use stripeCheckoutService.createStripeCheckoutSession ' +
      'ou paymentService.initiateSubscriptionCheckout (Cakto) e aguarde confirmação via webhook.'
  );
}

/**
 * Cancela uma assinatura
 * @param subscriptionId - ID da assinatura
 * @param immediate - Se true, cancela imediatamente. Se false, cancela no fim do período.
 */
export async function cancelSubscription(subscriptionId: string, immediate: boolean = false): Promise<void> {
  const supabase = getSupabaseClient();

  if (immediate) {
    const { error } = await supabase.rpc('request_subscription_cancel', { p_immediate: true });
    if (error) {
      logger.error('Erro ao cancelar assinatura (RPC)', 'supabaseService', error);
      throw new Error(error.message || 'Erro ao cancelar assinatura');
    }
    return;
  }

  const { error } = await supabase.rpc('set_cancel_at_period_end', {
    p_subscription_id: subscriptionId,
  });

  if (error) {
    logger.error('Erro ao agendar cancelamento (RPC)', 'supabaseService', error);
    throw new Error(error.message || 'Erro ao cancelar assinatura');
  }
}

/**
 * Verifica se o usuário tem acesso a um recurso baseado na assinatura
 */
export async function checkFeatureAccess(feature: string, userId?: string): Promise<boolean> {
  const subscription = await getActiveSubscription(userId);
  
  if (!subscription) {
    // Sem assinatura ativa, apenas recursos gratuitos
    return feature === 'basic_chat' || feature === 'basic_reports' || feature === 'weight_tracking';
  }

  // Obter plano
  const supabase = getSupabaseClient();
  const { data: plan } = await supabase
    .from('subscription_plans')
    .select('features')
    .eq('id', subscription.plan_id)
    .single();

  if (!plan) {
    return false;
  }

  const features = plan.features as string[];
  return features.includes(feature);
}

/**
 * Verifica limites de uso baseado na assinatura
 */
export async function checkUsageLimit(limitType: string, currentUsage: number, userId?: string): Promise<boolean> {
  const subscription = await getActiveSubscription(userId);
  
  if (!subscription) {
    // Limites do plano gratuito
    const freeLimits: Record<string, number> = {
      maxReportsPerWeek: 5,
      maxPhotoAnalysesPerDay: 10,
      maxChatMessages: 100,
    };
    const limit = freeLimits[limitType] || 0;
    return currentUsage < limit;
  }

  // Obter limites do plano
  const supabase = getSupabaseClient();
  const { data: plan } = await supabase
    .from('subscription_plans')
    .select('limits')
    .eq('id', subscription.plan_id)
    .single();

  if (!plan) {
    return false;
  }

  const limits = plan.limits as Record<string, number>;
  const limit = limits[limitType];

  // -1 significa ilimitado
  if (limit === -1) {
    return true;
  }

  return currentUsage < limit;
}

/**
 * Serviço de autenticação
 */
export const authService = {
  /**
   * Cadastra um novo usuário sem código de convite (plano free)
   */
  async signUp(email: string, password: string): Promise<User> {
    const supabase = getSupabaseClient();

    // Criar usuário no Supabase Auth
    const { data: authData, error: authError } = await supabase.auth.signUp({
      email: email.trim(),
      password: password,
      options: {
        data: {
          email: email.trim(),
        },
      },
    });

    if (authError || !authData.user) {
      logger.error('Erro ao criar usuário no Supabase Auth', 'authService', authError);
      throw new Error(authError?.message || 'Erro ao criar conta');
    }

    // Perfil cloud: handle_new_user() + Onda 2 trigger/policy (sem INSERT cliente duplicado)
    const userId = authData.user.id;
    const maxRetries = 5;
    const retryDelayMs = 500;

    let createdProfile: User | null = null;
    for (let attempt = 0; attempt < maxRetries; attempt++) {
      if (attempt > 0) {
        await new Promise((resolve) => setTimeout(resolve, retryDelayMs));
      }
      createdProfile = await getUserFromSupabase(userId);
      if (createdProfile) {
        break;
      }
    }

    if (!createdProfile) {
      logger.error(
        'Perfil não encontrado após signUp (aguardar handle_new_user)',
        'authService',
        { userId },
      );
      throw new Error('Erro ao criar perfil do usuário');
    }

    return createdProfile;
  },

  /**
   * Obtém o perfil completo do usuário atual
   */
  async getCurrentUserProfile(): Promise<User | null> {
    const supabase = getSupabaseClient();

    try {
      const { data: { user: authUser }, error: authError } = await supabase.auth.getUser();

      if (authError || !authUser) {
        logger.warn('Usuário não autenticado ao buscar perfil', 'authService');
        return null;
      }

      const userProfile = await getUserFromSupabase(authUser.id);
      
      if (!userProfile) {
        logger.warn(`Perfil não encontrado para usuário autenticado: ${authUser.id}`, 'authService');
        // Pode ser que o perfil ainda não foi criado ou RLS está bloqueando
        // Tentar aguardar um pouco e tentar novamente
        await new Promise(resolve => setTimeout(resolve, 1000));
        return await getUserFromSupabase(authUser.id);
      }
      
      return userProfile;
    } catch (error) {
      logger.error('Erro ao obter perfil do usuário', 'authService', error);
      return null;
    }
  },
};

