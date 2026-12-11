/**
 * Fonte única de precedência de hats (DEC-049-01) — usada por roleDefinitions e homeResolver.
 */

import type { ActiveHat } from './authorizationTypes';

export const DEFAULT_HAT_PRECEDENCE: ActiveHat[] = [
  'platform_master',
  'platform_technical',
  'gym_admin',
  'personal',
  'gym_trainer',
  'gym_receptionist',
  'student_academy',
  'student_b2c',
];

export function pickDefaultHat(available: ActiveHat[]): ActiveHat | null {
  for (const hat of DEFAULT_HAT_PRECEDENCE) {
    if (available.includes(hat)) {
      return hat;
    }
  }
  return available[0] ?? null;
}