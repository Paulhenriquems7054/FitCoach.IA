/**
 * FASE 049-C — Tipos da matriz central de rotas.
 */

import type { ActiveHat } from '../auth/authorizationTypes';
import type { NormalizedAuthorizationFlags } from '../auth/authorizationTypes';

export type RouteAccessPolicy =
  | 'public'
  | 'authenticated_supabase'
  | 'student_area'
  | 'personal_area'
  | 'trainer_tools'
  | 'gym_staff'
  | 'gym_admin'
  | 'platform_technical'
  | 'platform_master'
  | 'demo_seed_only'
  | 'unknown';

export interface RouteDefinition {
  /** Caminho canônico (hash sem #). */
  path: string;
  aliases?: string[];
  page: string;
  policy: RouteAccessPolicy;
  /** Hats explicitamente bloqueados (ex.: aluno em rota admin). */
  denyHats?: ActiveHat[];
  /** Flags exigidas além da política base. */
  requireFlags?: (keyof NormalizedAuthorizationFlags)[];
  notes?: string;
}

export type RouteAccessStatus =
  | 'loading'
  | 'allowed'
  | 'denied'
  | 'unauthenticated'
  | 'authorization_unavailable'
  | 'session_local_demo'
  | 'unknown_route';

export interface RouteAccessResult {
  status: RouteAccessStatus;
  path: string;
  canonicalPath: string;
  policy: RouteAccessPolicy;
  reason?: string;
  definition?: RouteDefinition;
}