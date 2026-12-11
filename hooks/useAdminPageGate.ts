/**
 * FASE 051-B.3 — Gate de página administrativa baseado no snapshot.
 */

import { useMemo } from 'react';
import { useAuthorization } from '../context/AuthorizationContext';
import type { AdminGateState } from '../auth/adminPageGates';
import {
  canEnterAdminDashboard,
  canEnterGymAdminArea,
  canEnterGymStaffArea,
  canEnterPlatformMasterArea,
  canEnterTrainerToolsArea,
} from '../auth/adminPageGates';

export type AdminPageGateKind =
  | 'admin_dashboard'
  | 'gym_admin'
  | 'gym_staff'
  | 'trainer_tools'
  | 'platform_master';

export function useAdminPageGate(kind: AdminPageGateKind): AdminGateState {
  const { snapshot, loading, ready } = useAuthorization();
  return useMemo(() => {
    switch (kind) {
      case 'admin_dashboard':
        return canEnterAdminDashboard(snapshot, loading, ready);
      case 'gym_admin':
        return canEnterGymAdminArea(snapshot, loading, ready);
      case 'gym_staff':
        return canEnterGymStaffArea(snapshot, loading, ready);
      case 'trainer_tools':
        return canEnterTrainerToolsArea(snapshot, loading, ready);
      case 'platform_master':
        return canEnterPlatformMasterArea(snapshot, loading, ready);
      default:
        return 'denied';
    }
  }, [kind, snapshot, loading, ready]);
}