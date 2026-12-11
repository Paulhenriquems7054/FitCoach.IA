import React from 'react';
import { RouteAccessFallback } from './RouteAccessFallback';
import { useRouteAccess } from './useRouteAccess';

interface PermissionGuardProps {
  path: string;
  children: React.ReactNode;
  demoSeedAllowed?: boolean;
}

/**
 * Guard genérico — política definida na matriz `routes/routeConfig.ts`.
 */
export const PermissionGuard: React.FC<PermissionGuardProps> = ({
  path,
  children,
  demoSeedAllowed = false,
}) => {
  const { result, reload } = useRouteAccess(path, demoSeedAllowed);

  if (result.status === 'allowed') {
    return <>{children}</>;
  }

  return <RouteAccessFallback result={result} onRetry={() => void reload()} />;
};