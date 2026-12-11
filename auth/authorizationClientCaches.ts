/**
 * FASE 051-B.1.2 / B.2 — Invalidação síncrona e coordenação do reload central.
 */

import { clearAuthorizationSnapshotCache } from './authorizationService';

let authorizationReloadGeneration = 0;
/** Bloqueia leituras de privilégio global enquanto um reload central está em andamento. */
let platformPrivilegeReadsBlocked = false;

export function arePlatformPrivilegeReadsBlocked(): boolean {
  return platformPrivilegeReadsBlocked;
}

export function endAuthorizationReload(): void {
  platformPrivilegeReadsBlocked = false;
}

/** Geração atual — respostas assíncronas antigas devem ser descartadas. */
export function getAuthorizationReloadGeneration(): number {
  return authorizationReloadGeneration;
}

/**
 * Início de refresh do snapshot: bloqueia leituras de privilégio antes de qualquer await.
 */
export function beginAuthorizationReload(): number {
  authorizationReloadGeneration += 1;
  platformPrivilegeReadsBlocked = true;
  return authorizationReloadGeneration;
}

export function isAuthorizationReloadCurrent(generation: number): boolean {
  return generation === authorizationReloadGeneration;
}

/**
 * Logout / troca de sessão: invalida snapshot e descarta reloads em voo.
 */
export function clearClientAuthorizationCaches(): void {
  authorizationReloadGeneration += 1;
  platformPrivilegeReadsBlocked = false;
  clearAuthorizationSnapshotCache();
}