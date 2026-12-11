/**
 * FASE 049-E — Snapshot de autorização compartilhado (uma RPC por sessão na UI).
 */

import React, { createContext, useCallback, useContext, useMemo } from 'react';
import { useAuthorizationSnapshot } from '../hooks/useAuthorizationSnapshot';
import type { ActiveHat, AuthorizationSnapshot } from '../auth/authorizationTypes';
import {
  clearAuthorizationSnapshotCache,
  refreshAuthorizationSnapshot,
} from '../auth/authorizationService';
import { setStoredActiveHat } from '../auth/userContextService';
import { useUser } from './UserContext';

export interface AuthorizationContextValue {
  snapshot: AuthorizationSnapshot;
  loading: boolean;
  ready: boolean;
  reload: () => Promise<AuthorizationSnapshot>;
  hatInvalid: boolean;
  sensitiveAccessAllowed: boolean;
  activeHat: ActiveHat | null;
  availableHats: ActiveHat[];
  switchHat: (hat: ActiveHat) => Promise<void>;
}

const AuthorizationContext = createContext<AuthorizationContextValue | undefined>(
  undefined,
);

export const AuthorizationProvider: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => {
  const { user } = useUser();
  const base = useAuthorizationSnapshot();

  const switchHat = useCallback(
    async (hat: ActiveHat) => {
      const userId = base.snapshot.sessionUserId;
      if (!userId || !base.availableHats.includes(hat)) {
        return;
      }
      setStoredActiveHat(userId, hat);
      clearAuthorizationSnapshotCache();
      await refreshAuthorizationSnapshot({
        profile: user ?? null,
        localProfileId: (user as { id?: string } | null)?.id ?? null,
      });
      await base.reload();
    },
    [base, user],
  );

  const value = useMemo(
    (): AuthorizationContextValue => ({
      snapshot: base.snapshot,
      loading: base.loading,
      ready: base.ready,
      reload: base.reload,
      hatInvalid: base.hatInvalid,
      sensitiveAccessAllowed: base.sensitiveAccessAllowed,
      activeHat: base.activeHat,
      availableHats: base.availableHats,
      switchHat,
    }),
    [base, switchHat],
  );

  return (
    <AuthorizationContext.Provider value={value}>{children}</AuthorizationContext.Provider>
  );
};

export function useAuthorization(): AuthorizationContextValue {
  const ctx = useContext(AuthorizationContext);
  if (!ctx) {
    throw new Error('useAuthorization deve ser usado dentro de AuthorizationProvider');
  }
  return ctx;
}

/** Versão opcional para rotas públicas sem provider. */
export function useAuthorizationOptional(): AuthorizationContextValue | null {
  return useContext(AuthorizationContext) ?? null;
}