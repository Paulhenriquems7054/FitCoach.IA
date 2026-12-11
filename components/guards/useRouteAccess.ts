import { useMemo } from 'react';
import { useAuthorization } from '../../context/AuthorizationContext';
import { evaluateRouteAccess } from '../../routes/evaluateRouteAccess';
import type { RouteAccessResult } from '../../routes/routeTypes';

export function useRouteAccess(path: string, demoSeedAllowed = false): {
  result: RouteAccessResult;
  reload: () => Promise<unknown>;
} {
  const { snapshot, loading, reload } = useAuthorization();

  const authorizationTimedOut = snapshot.platform.code === 'AUTHORIZATION_TIMEOUT';

  const result = useMemo(
    () =>
      evaluateRouteAccess({
        path,
        snapshot,
        loading,
        authorizationTimedOut,
        demoSeedAllowed,
      }),
    [path, snapshot, loading, authorizationTimedOut, demoSeedAllowed],
  );

  return { result, reload };
}