/**
 * FASE 051-B.2 — Adaptador sobre snapshot central (sem espelho em cache legado).
 */
import { useCallback, useMemo } from 'react';
import { useUser } from '../context/UserContext';
import { useAuthorizationOptional } from '../context/AuthorizationContext';
import {
  deriveLegacyPlatformAuthorizationView,
  failClosedLegacyPlatformView,
} from './authorizationLegacyAdapter';
import { createEmptySnapshot } from '../auth/authorizationTypes';

export function usePlatformAuthorization() {
  const { user } = useUser();
  const userId = user?.id as string | undefined;
  const central = useAuthorizationOptional();

  const loading = central?.loading ?? true;

  const reload = useCallback(async () => {
    if (!central) {
      return failClosedLegacyPlatformView(false, userId).context;
    }
    const next = await central.reload();
    return next.platform.context;
  }, [central, userId]);

  const view = useMemo(() => {
    if (!central) {
      return failClosedLegacyPlatformView(loading, userId);
    }
    return deriveLegacyPlatformAuthorizationView(
      central.snapshot,
      central.loading,
      central.ready,
      userId,
    );
  }, [
    central,
    central?.snapshot,
    central?.loading,
    central?.ready,
    loading,
    userId,
  ]);

  return useMemo(
    () => ({
      loading: view.loading,
      ready: view.ready,
      platformKnown: view.platformKnown,
      context: view.context,
      isPlatformSuperAdmin: view.isPlatformSuperAdmin,
      isPlatformDeveloper: view.isPlatformDeveloper,
      isGymAdmin: view.isGymAdmin,
      canAccessPlatformMaster: view.canAccessPlatformMaster,
      canAccessPlatformTechnical: view.canAccessPlatformTechnical,
      reload,
    }),
    [view, reload],
  );
}