/**
 * FASE 049-B — Hook para snapshot central (convivência com hooks legados).
 */

import { useCallback, useEffect, useState } from 'react';
import { useUser } from '../context/UserContext';
import {
  getCachedAuthorizationSnapshot,
  refreshAuthorizationSnapshot,
} from '../auth/authorizationService';
import {
  beginAuthorizationReload,
  clearClientAuthorizationCaches,
  endAuthorizationReload,
  isAuthorizationReloadCurrent,
} from '../auth/authorizationClientCaches';
import type { AuthorizationSnapshot } from '../auth/authorizationTypes';
import { createEmptySnapshot } from '../auth/authorizationTypes';

export function useAuthorizationSnapshot() {
  const { user } = useUser();
  const localId = (user as { id?: string } | null)?.id ?? null;
  const supabaseId =
    localId &&
    localId !== 'dev123' &&
    !localId.startsWith('local:') &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(localId)
      ? localId
      : null;

  const [snapshot, setSnapshot] = useState<AuthorizationSnapshot>(() => {
    const cached = supabaseId ? getCachedAuthorizationSnapshot(supabaseId) : null;
    return cached ?? createEmptySnapshot('resolving');
  });
  const [loading, setLoading] = useState(true);

  const reload = useCallback(async () => {
    setLoading(true);
    if (!user) {
      clearClientAuthorizationCaches();
      const empty = createEmptySnapshot('unauthenticated');
      setSnapshot(empty);
      setLoading(false);
      return empty;
    }
    const generation = beginAuthorizationReload();
    try {
      const next = await refreshAuthorizationSnapshot({
        profile: user,
        localProfileId: localId,
      });
      if (!isAuthorizationReloadCurrent(generation)) {
        return next;
      }
      setSnapshot(next);
      setLoading(false);
      return next;
    } finally {
      if (isAuthorizationReloadCurrent(generation)) {
        endAuthorizationReload();
      }
    }
  }, [user, localId]);

  useEffect(() => {
    void reload();
  }, [reload]);

  return {
    snapshot,
    loading,
    reload,
    ready: !loading && snapshot.lifecycle === 'resolved',
    hatInvalid: snapshot.hatInvalid,
    sensitiveAccessAllowed: snapshot.sensitiveAccessAllowed,
    activeHat: snapshot.activeHat,
    availableHats: snapshot.availableHats,
  };
}