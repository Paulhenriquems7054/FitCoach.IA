import React from 'react';
import { PermissionGuard } from './PermissionGuard';

/** Exige sessão Supabase (política authenticated_supabase na matriz para `path`). */
export const AuthenticatedGuard: React.FC<{
  path: string;
  children: React.ReactNode;
}> = ({ path, children }) => <PermissionGuard path={path}>{children}</PermissionGuard>;