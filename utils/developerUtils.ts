/**
 * Utilitários de perfil técnico — autoridade via platform_admin_roles (RPC), não username.
 * @see services/platformAuthorizationService.ts
 */

import type { User } from '../types';
import {
  isPlatformDeveloperAuthorized,
  isPlatformSuperAdminAuthorized,
} from '../services/platformAuthorizationService';
import { readPlatformContextForUser } from '../auth/platformContextAccess';

/**
 * Acesso técnico de plataforma (consumo IA ilimitado etc.).
 * Fail-closed se o cache RPC não estiver carregado com ok.
 */
export function isDeveloper(user: User | null | undefined): boolean {
  if (!user?.id) {
    return false;
  }
  return isPlatformDeveloperAuthorized(user.id);
}

/**
 * Super Admin global (UI administrativa de plataforma).
 * Não confundir com gym_role = 'admin'.
 */
export function isPlatformSuperAdmin(user: User | null | undefined): boolean {
  if (!user?.id) {
    return false;
  }
  return isPlatformSuperAdminAuthorized(user.id);
}

/**
 * Administrador de academia (escopo tenant).
 */
export function isGymAdmin(user: User | null | undefined): boolean {
  if (!user?.id) {
    return false;
  }
  const ctx = readPlatformContextForUser(user.id);
  if (!ctx.ok) {
    return false;
  }
  return ctx.gymRole === 'admin';
}