/**
 * Serviço para criar usuários de demonstração no Supabase.
 * Fase 021-A.3: apenas identidade Auth + perfil mínimo (trigger handle_new_user).
 * Privilégio global: grant_platform_role_service após apply da 017 (documentado em FASE_021A).
 */

import { getSupabaseClient } from './supabaseService';
import { logger } from '../utils/logger';
import { demoSeedBlockedMessage, isDemoSeedEnvironmentAllowed } from '../utils/demoSeedGuard';

interface DefaultUser {
  nome: string;
  username: string;
  password: string;
  email: string;
}

const DEFAULT_USERS: DefaultUser[] = [
  {
    nome: 'Desenvolvedor',
    username: 'dev123',
    password: 'dev123',
    email: 'dev123@fitcoach.ia',
  },
  {
    nome: 'Administrador Demo',
    username: 'admin123',
    password: 'admin123',
    email: 'admin123@fitcoach.ia',
  },
];

async function createDefaultUser(
  userConfig: DefaultUser
): Promise<{ success: boolean; userId?: string; error?: string }> {
  const supabase = getSupabaseClient();

  try {
    const { data: existingProfile } = await supabase
      .from('users')
      .select('id, username')
      .eq('username', userConfig.username)
      .maybeSingle();

    if (existingProfile?.id) {
      logger.info(
        `Usuário demo ${userConfig.username} já existe (ID: ${existingProfile.id})`,
        'createDefaultUsers'
      );
      return { success: true, userId: existingProfile.id };
    }

    const { data: authData, error: authError } = await supabase.auth.signUp({
      email: userConfig.email,
      password: userConfig.password,
      options: {
        data: {
          nome: userConfig.nome,
          username: userConfig.username,
        },
      },
    });

    if (authError) {
      if (
        authError.message.includes('already registered') ||
        authError.message.includes('already exists')
      ) {
        const { data: loginData, error: loginError } = await supabase.auth.signInWithPassword({
          email: userConfig.email,
          password: userConfig.password,
        });
        if (loginData?.user) {
          return { success: true, userId: loginData.user.id };
        }
        return { success: false, error: loginError?.message || authError.message };
      }
      return { success: false, error: authError.message };
    }

    if (!authData.user) {
      return { success: false, error: 'Usuário não foi criado no auth' };
    }

    logger.info(
      `Usuário demo ${userConfig.username} criado; perfil via handle_new_user (sem privilégios no seed)`,
      'createDefaultUsers'
    );
    return { success: true, userId: authData.user.id };
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : 'Erro desconhecido';
    logger.error(`Erro ao criar usuário demo ${userConfig.username}`, 'createDefaultUsers', error);
    return { success: false, error: message };
  }
}

export async function createAllDefaultUsers(): Promise<{
  success: boolean;
  results: Array<{ user: string; success: boolean; error?: string }>;
}> {
  if (!isDemoSeedEnvironmentAllowed()) {
    const msg = demoSeedBlockedMessage();
    logger.warn(msg, 'createDefaultUsers');
    return {
      success: false,
      results: DEFAULT_USERS.map((u) => ({ user: u.username, success: false, error: msg })),
    };
  }

  logger.info('Criação de usuários demo (sem privilégios automáticos)...', 'createDefaultUsers');

  const results: Array<{ user: string; success: boolean; error?: string }> = [];

  for (const userConfig of DEFAULT_USERS) {
    const result = await createDefaultUser(userConfig);
    results.push({
      user: userConfig.username,
      success: result.success,
      error: result.error,
    });
    await new Promise((resolve) => setTimeout(resolve, 500));
  }

  const allSuccess = results.every((r) => r.success);
  return { success: allSuccess, results };
}

export default createAllDefaultUsers;