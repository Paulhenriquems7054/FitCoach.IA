import React from 'react';
import { PermissionGuard } from './PermissionGuard';

export const TrainerGuard: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <PermissionGuard path="/trainer-workout">{children}</PermissionGuard>
);