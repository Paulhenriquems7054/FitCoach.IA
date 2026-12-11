/**
 * Hook para verificar permissões do usuário
 * Baseado no gymRole e role do usuário
 */

import { useUser } from '../context/UserContext';
import { useState, useEffect, useMemo } from 'react';
import { getRolePermissions, type RolePermissions } from '../services/permissionsService';
import { usePlatformAuthorization } from './usePlatformAuthorization';
import { useAuthorization } from '../context/AuthorizationContext';
import { useActiveCompany } from '../context/ActiveCompanyContext';
import { isGymScopeAdminFromSnapshot } from '../auth/adminPageGates';
import {
  isCompanyAdminFromContext,
  staffRoleAtCompany,
} from '../services/platformAuthorizationService';

export interface Permissions {
    canViewStudents: boolean;
    canEditStudents: boolean;
    canDeleteStudents: boolean;
    canViewAllData: boolean;
    canManageGymSettings: boolean;
    canCreateStudents: boolean;
    canCreateTrainers: boolean;
    canCreateReceptionists: boolean;
    canViewTrainerDashboard: boolean;
    canViewStudentDashboard: boolean;
    canManagePermissions: boolean;
}

/**
 * Hook para verificar permissões do usuário atual
 */
const DENIED_PERMISSIONS: Permissions = {
    canViewStudents: false,
    canEditStudents: false,
    canDeleteStudents: false,
    canViewAllData: false,
    canManageGymSettings: false,
    canCreateStudents: false,
    canCreateTrainers: false,
    canCreateReceptionists: false,
    canViewTrainerDashboard: false,
    canViewStudentDashboard: false,
    canManagePermissions: false,
};

export function usePermissions(): Permissions {
    const { user } = useUser();
    const [rolePermissions, setRolePermissions] = useState<RolePermissions | null>(null);
    const [isLoading, setIsLoading] = useState(true);

    const central = useAuthorization();
    const platformAuth = usePlatformAuthorization();
    const { activeCompanyId, isAuthorizedStaffAt } = useActiveCompany();
    const ctx = platformAuth.context;

    const staffAtActive =
      activeCompanyId &&
      platformAuth.platformKnown &&
      isAuthorizedStaffAt(activeCompanyId);
    const membershipRole =
      activeCompanyId && ctx.ok
        ? staffRoleAtCompany(ctx, activeCompanyId)
        : null;

    const isAdmin = useMemo(() => {
      if (central.loading || !central.ready) {
        return false;
      }
      const n = central.snapshot.normalized;
      if (
        isGymScopeAdminFromSnapshot(central.snapshot, central.loading, central.ready) ||
        n.canAccessPlatformMaster ||
        n.canAccessPlatformTechnical
      ) {
        return true;
      }
      return (
        platformAuth.platformKnown &&
        (platformAuth.isPlatformSuperAdmin ||
          (activeCompanyId
            ? isCompanyAdminFromContext(ctx, activeCompanyId)
            : platformAuth.isGymAdmin))
      );
    }, [central, platformAuth, activeCompanyId, ctx]);
    const snapshotStaff =
      central.ready &&
      central.snapshot.platform.rpcOk &&
      (central.snapshot.normalized.canAccessGymStaff ||
        central.snapshot.normalized.canAccessTrainerTools);

    const isTrainer =
      membershipRole === 'trainer' ||
      membershipRole === 'instructor' ||
      (snapshotStaff && central.snapshot.activeHat === 'gym_trainer') ||
      (platformAuth.platformKnown && !staffAtActive && user.gymRole === 'trainer');
    const isReceptionist =
      membershipRole === 'receptionist' ||
      (snapshotStaff && central.snapshot.activeHat === 'gym_receptionist') ||
      (platformAuth.platformKnown && !staffAtActive && user.gymRole === 'receptionist');
    const isStudent = user.gymRole === 'student' && !staffAtActive && !snapshotStaff;

    // Carregar permissões configuradas para o role do usuário
    useEffect(() => {
        const loadPermissions = async () => {
            setIsLoading(true);
            try {
                if (isTrainer) {
                    const perms = await getRolePermissions('trainer');
                    setRolePermissions(perms);
                } else if (isReceptionist) {
                    const perms = await getRolePermissions('receptionist');
                    setRolePermissions(perms);
                } else {
                    setRolePermissions(null);
                }
            } catch (error) {
                console.error('Erro ao carregar permissões:', error);
                setRolePermissions(null);
            } finally {
                setIsLoading(false);
            }
        };
        loadPermissions();
    }, [isTrainer, isReceptionist, user.gymRole]);

    if (central.loading || !central.ready) {
        return DENIED_PERMISSIONS;
    }

    if (
      !central.snapshot.platform.rpcOk ||
      !central.snapshot.platform.context.ok
    ) {
        return DENIED_PERMISSIONS;
    }

    // Se for admin, sempre tem todas as permissões
    if (isAdmin) {
        return {
            canViewStudents: true,
            canEditStudents: true,
            canDeleteStudents: true,
            canViewAllData: true,
            canManageGymSettings: true,
            canCreateStudents: true,
            canCreateTrainers: true,
            canCreateReceptionists: true,
            canViewTrainerDashboard: true,
            canViewStudentDashboard: true,
            canManagePermissions: true,
        };
    }

    if (isLoading && (isTrainer || isReceptionist)) {
        const staffBase = central.snapshot.normalized.canAccessGymStaff;
        if (isTrainer) {
            return {
                canViewStudents: staffBase,
                canEditStudents: false,
                canDeleteStudents: false,
                canViewAllData: staffBase && central.snapshot.normalized.canAccessTrainerTools,
                canManageGymSettings: false,
                canCreateStudents: false,
                canCreateTrainers: false,
                canCreateReceptionists: false,
                canViewTrainerDashboard: central.snapshot.normalized.canAccessTrainerTools,
                canViewStudentDashboard: staffBase,
                canManagePermissions: false,
            };
        }
        if (isReceptionist) {
            return {
                canViewStudents: staffBase,
                canEditStudents: false,
                canDeleteStudents: false,
                canViewAllData: false,
                canManageGymSettings: false,
                canCreateStudents: false,
                canCreateTrainers: false,
                canCreateReceptionists: false,
                canViewTrainerDashboard: false,
                canViewStudentDashboard: staffBase,
                canManagePermissions: false,
            };
        }
    }

    // Se for treinador ou recepcionista, usar permissões configuradas
    if (rolePermissions) {
        return {
            canViewStudents: rolePermissions.canViewStudents,
            canEditStudents: rolePermissions.canEditStudents,
            canDeleteStudents: rolePermissions.canDeleteStudents,
            canViewAllData: rolePermissions.canViewAllData,
            canManageGymSettings: rolePermissions.canManageGymSettings,
            canCreateStudents: rolePermissions.canCreateStudents,
            canCreateTrainers: rolePermissions.canCreateTrainers,
            canCreateReceptionists: rolePermissions.canCreateReceptionists,
            canViewTrainerDashboard: rolePermissions.canViewTrainerDashboard,
            canViewStudentDashboard: rolePermissions.canViewStudentDashboard,
            canManagePermissions: rolePermissions.canManagePermissions,
        };
    }

    // Fallback: permissões padrão baseadas no role
    if (isTrainer) {
        return {
            canViewStudents: true,
            canEditStudents: false,
            canDeleteStudents: false,
            canViewAllData: true,
            canManageGymSettings: false,
            canCreateStudents: false,
            canCreateTrainers: false,
            canCreateReceptionists: false,
            canViewTrainerDashboard: true,
            canViewStudentDashboard: true,
            canManagePermissions: false,
        };
    }

    if (isReceptionist) {
        return {
            canViewStudents: true,
            canEditStudents: false,
            canDeleteStudents: false,
            canViewAllData: false,
            canManageGymSettings: false,
            canCreateStudents: false,
            canCreateTrainers: false,
            canCreateReceptionists: false,
            canViewTrainerDashboard: false,
            canViewStudentDashboard: true,
            canManagePermissions: false,
        };
    }

    // Alunos não têm permissões administrativas
    return {
        canViewStudents: false,
        canEditStudents: false,
        canDeleteStudents: false,
        canViewAllData: false,
        canManageGymSettings: false,
        canCreateStudents: false,
        canCreateTrainers: false,
        canCreateReceptionists: false,
        canViewTrainerDashboard: false,
        canViewStudentDashboard: true,
        canManagePermissions: false,
    };
}

/**
 * Hook para verificar se o usuário é admin
 */
export function useIsAdmin(): boolean {
    const central = useAuthorization();
    const platformAuth = usePlatformAuthorization();
    if (central.loading || !central.ready) {
      return false;
    }
  if (
    isGymScopeAdminFromSnapshot(central.snapshot, central.loading, central.ready) ||
    central.snapshot.normalized.canAccessPlatformMaster
  ) {
    return true;
  }
    return (
        platformAuth.platformKnown &&
        (platformAuth.isGymAdmin || platformAuth.isPlatformSuperAdmin)
    );
}

/**
 * Hook para verificar se o usuário é treinador
 */
export function useIsTrainer(): boolean {
    const { user } = useUser();
    return user.gymRole === 'trainer';
}

/**
 * Hook para verificar se o usuário é aluno
 */
export function useIsStudent(): boolean {
    const { user } = useUser();
    return user.gymRole === 'student';
}

