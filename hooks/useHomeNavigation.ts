/**
 * FASE 049-E — Redireciona `/` e `/home` para o destino do homeResolver (anti-loop).
 */

import { useEffect, useRef } from 'react';
import { resolveHomeDestination } from '../auth/homeResolver';
import type { AuthorizationSnapshot } from '../auth/authorizationTypes';
import { normalizeRoutePath } from '../routes/normalizeRoutePath';

export function useHomeNavigation(
  path: string,
  snapshot: AuthorizationSnapshot,
  loading: boolean,
): void {
  const lastTargetRef = useRef<string | null>(null);

  useEffect(() => {
    const canonical = normalizeRoutePath(path);
    if (canonical !== '/' && canonical !== '/home') {
      lastTargetRef.current = null;
      return;
    }
    if (loading && snapshot.lifecycle === 'resolving') {
      return;
    }

    const home = resolveHomeDestination({
      snapshot,
      loading,
      authorizationTimedOut: snapshot.platform.code === 'AUTHORIZATION_TIMEOUT',
    });

    if (
      home.status === 'redirect_login' ||
      home.status === 'authorization_loading' ||
      home.status === 'no_authorized_context' ||
      home.status === 'authorization_unavailable' ||
      home.status === 'demo_isolated'
    ) {
      return;
    }

    if (home.status === 'hat_selection_required') {
      return;
    }

    const target = normalizeRoutePath(home.path);
    if (target === '/' || target === '/home') {
      return;
    }

    if (lastTargetRef.current === target) {
      return;
    }

    const current = normalizeRoutePath(window.location.hash || path);
    if (current === target) {
      return;
    }

    lastTargetRef.current = target;
    window.location.hash = `#${target}`;
  }, [path, snapshot, loading]);
}