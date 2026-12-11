/**
 * FASE 049-B — Preferências de contexto na sessão (UX apenas).
 * DEC-049-10: memorizar hat; DEC-049-04/14: nunca fonte de autorização.
 */

import type { ActiveHat } from './authorizationTypes';
import { ACTIVE_COMPANY_STORAGE_KEY } from '../services/consumptionCompanyContext';
import { isHatValid } from './roleDefinitions';

const HAT_STORAGE_PREFIX = 'fitcoach.auth.active_hat_v1';

function hatKey(userId: string): string {
  return `${HAT_STORAGE_PREFIX}:${userId}`;
}

const VALID_HATS = new Set<ActiveHat>([
  'platform_master',
  'platform_technical',
  'gym_admin',
  'gym_trainer',
  'gym_receptionist',
  'personal',
  'student_academy',
  'student_b2c',
]);

export function parseStoredHat(raw: string | null): ActiveHat | null {
  if (!raw || !VALID_HATS.has(raw as ActiveHat)) {
    return null;
  }
  return raw as ActiveHat;
}

export function getStoredActiveHat(userId: string | null): ActiveHat | null {
  if (!userId || typeof localStorage === 'undefined') return null;
  try {
    const raw = localStorage.getItem(hatKey(userId));
    return parseStoredHat(raw);
  } catch {
    return null;
  }
}

export function setStoredActiveHat(userId: string, hat: ActiveHat): void {
  if (typeof localStorage === 'undefined') return;
  try {
    localStorage.setItem(hatKey(userId), hat);
  } catch {
    /* ignore quota */
  }
}

export function clearStoredActiveHat(userId: string): void {
  if (typeof localStorage === 'undefined') return;
  try {
    localStorage.removeItem(hatKey(userId));
  } catch {
    /* ignore */
  }
}

export function getStoredActiveCompanyId(): string | null {
  if (typeof sessionStorage === 'undefined') return null;
  try {
    return sessionStorage.getItem(ACTIVE_COMPANY_STORAGE_KEY);
  } catch {
    return null;
  }
}

export function setStoredActiveCompanyId(companyId: string): void {
  if (typeof sessionStorage === 'undefined') return;
  try {
    sessionStorage.setItem(ACTIVE_COMPANY_STORAGE_KEY, companyId);
  } catch {
    /* ignore */
  }
}

export interface ResolveActiveHatResult {
  activeHat: ActiveHat | null;
  hatInvalid: boolean;
}

export function resolveActiveHatFromPreference(
  userId: string,
  availableHats: ActiveHat[],
  defaultHat: ActiveHat | null,
): ResolveActiveHatResult {
  const stored = getStoredActiveHat(userId);
  if (stored && isHatValid(stored, availableHats)) {
    return { activeHat: stored, hatInvalid: false };
  }
  if (stored && !isHatValid(stored, availableHats)) {
    return { activeHat: defaultHat, hatInvalid: true };
  }
  return { activeHat: defaultHat, hatInvalid: false };
}

/** Sessão demo/local que não deve receber privilégios de servidor (DEC-049-04). */
export function classifySessionTrust(
  supabaseUserId: string | null | undefined,
  localProfileId?: string | null,
): 'none' | 'local_demo' | 'supabase' {
  if (supabaseUserId && isUuidLike(supabaseUserId)) {
    return 'supabase';
  }
  if (localProfileId && (localProfileId === 'dev123' || localProfileId === 'dev')) {
    return 'local_demo';
  }
  if (localProfileId && !supabaseUserId) {
    return 'local_demo';
  }
  return 'none';
}

function isUuidLike(id: string): boolean {
  if (id === 'dev123' || id === 'dev') return false;
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id);
}