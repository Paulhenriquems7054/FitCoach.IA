import React from 'react';
import { PermissionGuard } from './PermissionGuard';

export const StudentGuard: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <PermissionGuard path="/student-ai-plans">{children}</PermissionGuard>
);