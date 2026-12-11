import React from 'react';
import { PermissionGuard } from './PermissionGuard';

interface GymGuardProps {
  children: React.ReactNode;
  /** admin = config academia; staff = gestão alunos */
  scope: 'admin' | 'staff';
}

export const GymGuard: React.FC<GymGuardProps> = ({ children, scope }) => {
  const path = scope === 'admin' ? '/gym-admin' : '/student-management';
  return <PermissionGuard path={path}>{children}</PermissionGuard>;
};