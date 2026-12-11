import React from 'react';
import { PermissionGuard } from './PermissionGuard';

interface PlatformGuardProps {
  children: React.ReactNode;
  /** Master = provisionamento; technical = dashboard técnico (rotas distintas na matriz). */
  mode: 'master' | 'technical';
}

export const PlatformGuard: React.FC<PlatformGuardProps> = ({ children, mode }) => {
  const path = mode === 'master' ? '/platform-provision-company' : '/admin-dashboard';
  return <PermissionGuard path={path}>{children}</PermissionGuard>;
};