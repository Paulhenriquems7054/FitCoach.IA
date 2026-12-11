/**
 * Menu lateral por contexto ativo (hat) — DEC-049-01 / FASE-048 §4.
 * Complementa evaluateRouteAccess: rotas permitidas no hat ainda podem ficar fora do menu da área.
 */

import type { ActiveHat } from '../auth/authorizationTypes';
import type { SidebarNavItem } from './deriveSidebarNav';

const ACCOUNT_IDS = new Set(['perfil', 'privacy', 'settings']);

/** Aluno (academia ou B2C): hub de treino/wellness, sem staff. */
const STUDENT_NAV_IDS = new Set([
  'home',
  'wellness',
  'library',
  'challenges',
  'analysis',
  'reports',
  'calendar',
  'billing',
  'student-ai',
  'treinos',
  'perfil',
  'privacy',
]);

/** Plataforma — Super Admin: sem menu B2C legado. */
const PLATFORM_MASTER_NAV_IDS = new Set([
  'platform-master',
  'admin-dashboard',
  'perfil',
  'privacy',
  'settings',
]);

/** Plataforma — desenvolvedor: painel técnico apenas. */
const PLATFORM_TECHNICAL_NAV_IDS = new Set(['admin-dashboard', 'perfil', 'privacy', 'settings']);

/** Equipe academia: itens main/staff sem rotas de plataforma global. */
function isGymAreaItem(item: SidebarNavItem): boolean {
  return item.group !== 'platform';
}

function isPersonalAreaItem(item: SidebarNavItem): boolean {
  if (item.group === 'platform') return false;
  if (item.id === 'professional') return true;
  if (ACCOUNT_IDS.has(item.id)) return true;
  if (item.group === 'main' && item.id !== 'students' && item.id !== 'gym-admin' && item.id !== 'permissions') {
    return true;
  }
  return false;
}

function isTrainerAreaItem(item: SidebarNavItem): boolean {
  if (item.group === 'platform') return false;
  if (item.id === 'trainer' || item.id === 'students') return true;
  if (ACCOUNT_IDS.has(item.id)) return true;
  if (
    item.group === 'main' &&
    item.id !== 'gym-admin' &&
    item.id !== 'permissions' &&
    item.id !== 'professional'
  ) {
    return true;
  }
  return false;
}

function isReceptionAreaItem(item: SidebarNavItem): boolean {
  if (item.group === 'platform') return false;
  if (item.id === 'students') return true;
  if (ACCOUNT_IDS.has(item.id)) return true;
  if (item.group === 'main' && !['trainer', 'gym-admin', 'permissions', 'professional'].includes(item.id)) {
    return true;
  }
  return false;
}

export function filterSidebarNavByActiveHat(
  items: SidebarNavItem[],
  activeHat: ActiveHat | null,
): SidebarNavItem[] {
  if (!activeHat) {
    return items;
  }

  switch (activeHat) {
    case 'platform_master':
      return items.filter((i) => PLATFORM_MASTER_NAV_IDS.has(i.id));
    case 'platform_technical':
      return items.filter((i) => PLATFORM_TECHNICAL_NAV_IDS.has(i.id));
    case 'student_academy':
    case 'student_b2c':
      return items.filter((i) => STUDENT_NAV_IDS.has(i.id));
    case 'personal':
      return items.filter((i) => isPersonalAreaItem(i));
    case 'gym_admin':
      return items.filter((i) => isGymAreaItem(i));
    case 'gym_trainer':
      return items.filter((i) => isTrainerAreaItem(i));
    case 'gym_receptionist':
      return items.filter((i) => isReceptionAreaItem(i));
    default:
      return items;
  }
}