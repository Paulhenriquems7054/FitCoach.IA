/**
 * Flags de autorização para UI — FASE 051-B.1: adaptador do snapshot central (fail-closed).
 */
import { useMemo } from 'react';
import { usePlatformAuthorization } from './usePlatformAuthorization';
import { deriveLegacyAuthorizationFlags } from './authorizationLegacyAdapter';

export function useAuthorizationFlags() {
  const platform = usePlatformAuthorization();

  return useMemo(() => {
    const view = {
      loading: platform.loading,
      ready: platform.ready,
      platformKnown: platform.platformKnown,
      context: platform.context,
      isPlatformSuperAdmin: platform.isPlatformSuperAdmin,
      isPlatformDeveloper: platform.isPlatformDeveloper,
      isGymAdmin: platform.isGymAdmin,
      canAccessPlatformMaster: platform.canAccessPlatformMaster,
      canAccessPlatformTechnical: platform.canAccessPlatformTechnical,
    };
    const flags = deriveLegacyAuthorizationFlags(view);
    return {
      ...flags,
      reload: platform.reload,
    };
  }, [platform]);
}