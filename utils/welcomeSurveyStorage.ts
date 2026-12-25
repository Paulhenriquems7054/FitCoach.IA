/**
 * Chaves e leitura da enquete de boas-vindas (localStorage).
 * ID Supabase tem prioridade sobre username — evita divergência App / Login / WelcomeSurvey.
 */

import type { User } from '../types';

export const WELCOME_SURVEY_VERSION = 'v2';

function domainSuffix(): string {
  if (typeof window === 'undefined') {
    return '';
  }
  return `_${window.location.hostname.replace(/\./g, '_')}`;
}

function identitySuffix(user?: Pick<User, 'id' | 'username'> | null): string {
  const id = typeof user?.id === 'string' ? user.id.trim() : '';
  if (id) {
    return `_${id}`;
  }
  const username = typeof user?.username === 'string' ? user.username.trim() : '';
  if (username) {
    return `_${username}`;
  }
  return '';
}

/** Respostas JSON da enquete (chave canônica para escrita). */
export function getWelcomeSurveyDataKey(user?: Pick<User, 'id' | 'username'> | null): string {
  return `nutriIA_enquete_${WELCOME_SURVEY_VERSION}${identitySuffix(user)}${domainSuffix()}`;
}

/** Flag “enquete concluída” (chave canônica para escrita). */
export function getWelcomeSurveyDoneFlagKey(user?: Pick<User, 'id' | 'username'> | null): string {
  return `nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done${identitySuffix(user)}${domainSuffix()}`;
}

/** Todas as chaves de flag já usadas no app — leitura para migração / compatibilidade. */
export function collectWelcomeSurveyDoneFlagKeys(
  user?: Pick<User, 'id' | 'username'> | null,
): string[] {
  const keys = new Set<string>();
  const domain = domainSuffix();
  const id = typeof user?.id === 'string' ? user.id.trim() : '';
  const username = typeof user?.username === 'string' ? user.username.trim() : '';

  keys.add(getWelcomeSurveyDoneFlagKey(user));

  if (id) {
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done_${id}${domain}`);
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done_${id}`);
  }
  if (username) {
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done_${username}${domain}`);
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done_${username}`);
  }
  if (!id && !username) {
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done${domain}`);
    keys.add(`nutriIA_enquete_${WELCOME_SURVEY_VERSION}_done`);
  }

  return [...keys];
}

function hasSurveyPayload(user?: Pick<User, 'id' | 'username'> | null): boolean {
  if (typeof window === 'undefined') {
    return false;
  }
  const primary = getWelcomeSurveyDataKey(user);
  if (localStorage.getItem(primary)) {
    return true;
  }
  const username = typeof user?.username === 'string' ? user.username.trim() : '';
  if (username) {
    const legacy = `nutriIA_enquete_${WELCOME_SURVEY_VERSION}_${username}${domainSuffix()}`;
    if (localStorage.getItem(legacy)) {
      return true;
    }
  }
  return false;
}

export function isWelcomeSurveyCompleted(user?: Pick<User, 'id' | 'username'> | null): boolean {
  if (typeof window === 'undefined') {
    return false;
  }
  const flagged = collectWelcomeSurveyDoneFlagKeys(user).some(
    (key) => localStorage.getItem(key) === 'true',
  );
  if (flagged) {
    return true;
  }
  return hasSurveyPayload(user);
}

export function markWelcomeSurveyCompleted(user?: Pick<User, 'id' | 'username'> | null): void {
  if (typeof window === 'undefined') {
    return;
  }
  const canonical = getWelcomeSurveyDoneFlagKey(user);
  localStorage.setItem(canonical, 'true');
  for (const key of collectWelcomeSurveyDoneFlagKeys(user)) {
    localStorage.setItem(key, 'true');
  }
}