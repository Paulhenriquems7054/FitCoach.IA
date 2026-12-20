/**
 * Código de academia pendente (cadastro aluno / resgate no login).
 * Persistido em session + localStorage — pode ficar obsoleto em outro perfil de browser.
 */

import type { User } from '../types';
import type { AccountType } from './accountType';

export const PENDING_ACADEMY_JOIN_CODE_KEY = 'fitcoach.pending_academy_join_code';
const PENDING_ACADEMY_JOIN_FOR_KEY = 'fitcoach.pending_academy_join_code_for';

function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function setPendingAcademyJoinCode(code: string, forEmail?: string): void {
  const normalized = code.trim().toUpperCase();
  const emailKey = forEmail ? normalizeEmail(forEmail) : '';
  sessionStorage.setItem(PENDING_ACADEMY_JOIN_CODE_KEY, normalized);
  if (emailKey) {
    sessionStorage.setItem(PENDING_ACADEMY_JOIN_FOR_KEY, emailKey);
  }
  try {
    localStorage.setItem(PENDING_ACADEMY_JOIN_CODE_KEY, normalized);
    if (emailKey) {
      localStorage.setItem(PENDING_ACADEMY_JOIN_FOR_KEY, emailKey);
    }
  } catch {
    /* quota / private mode */
  }
}

/** Ignora código pendente de outro e-mail (ex.: localStorage do browser embutido do IDE). */
export function getPendingAcademyJoinCode(forEmail?: string): string | null {
  const expectedEmail = forEmail ? normalizeEmail(forEmail) : null;

  const readPair = (): { code: string | null; boundEmail: string | null } => {
    const codeFromSession = sessionStorage.getItem(PENDING_ACADEMY_JOIN_CODE_KEY);
    const emailFromSession = sessionStorage.getItem(PENDING_ACADEMY_JOIN_FOR_KEY);
    if (codeFromSession?.trim()) {
      return {
        code: codeFromSession.trim().toUpperCase(),
        boundEmail: emailFromSession ? normalizeEmail(emailFromSession) : null,
      };
    }
    try {
      const codeFromLocal = localStorage.getItem(PENDING_ACADEMY_JOIN_CODE_KEY);
      const emailFromLocal = localStorage.getItem(PENDING_ACADEMY_JOIN_FOR_KEY);
      if (codeFromLocal?.trim()) {
        return {
          code: codeFromLocal.trim().toUpperCase(),
          boundEmail: emailFromLocal ? normalizeEmail(emailFromLocal) : null,
        };
      }
    } catch {
      /* ignore */
    }
    return { code: null, boundEmail: null };
  };

  const { code, boundEmail } = readPair();
  if (!code) return null;

  if (expectedEmail && boundEmail && boundEmail !== expectedEmail) {
    clearPendingAcademyJoinCode();
    return null;
  }

  // Pendência antiga sem e-mail (localStorage de outro teste / outro usuário no mesmo browser).
  if (expectedEmail && !boundEmail) {
    clearPendingAcademyJoinCode();
    return null;
  }

  return code;
}

export function clearPendingAcademyJoinCode(): void {
  sessionStorage.removeItem(PENDING_ACADEMY_JOIN_CODE_KEY);
  sessionStorage.removeItem(PENDING_ACADEMY_JOIN_FOR_KEY);
  try {
    localStorage.removeItem(PENDING_ACADEMY_JOIN_CODE_KEY);
    localStorage.removeItem(PENDING_ACADEMY_JOIN_FOR_KEY);
  } catch {
    /* ignore */
  }
}

export type AcademyJoinRedirectHint = {
  accountType: AccountType;
  redeemError?: string;
  isPlatformSuperAdmin?: boolean;
  isPlatformDeveloper?: boolean;
};

/** Evita mandar B2C / staff / master para #/academy-join por código pendente inválido ou obsoleto. */
export function shouldForceAcademyJoinAfterLogin(
  user: User,
  hint: AcademyJoinRedirectHint,
): boolean {
  const pending = getPendingAcademyJoinCode(user.email ?? user.username ?? undefined);
  if (!pending) return false;

  if (hint.isPlatformSuperAdmin || hint.isPlatformDeveloper) return false;
  if (user.gymRole === 'admin' || user.gymRole === 'trainer' || user.gymRole === 'receptionist') {
    return false;
  }
  if (user.tenantRole === 'admin_academy') return false;

  if (hint.redeemError === 'already_linked') return false;

  const hasAcademyLink = Boolean(user.gymId || user.academyId);
  if (hasAcademyLink && hint.redeemError !== 'success') return false;

  if (hint.accountType === 'USER_B2C' && !hasAcademyLink) {
    const staleErrors = new Set([
      'invalid_code',
      'rpc_unavailable',
      'join_code_not_configured',
      'academy_unavailable',
      'subscription_inactive',
      'subscription_expired',
      'payment_required',
      'no_available_seats',
      'rate_limited',
    ]);
    if (hint.redeemError && staleErrors.has(hint.redeemError)) {
      return false;
    }
  }

  return true;
}