import { useEffect, useState } from 'react';
import { fetchPendingCompanyAdminClaimHint } from '../services/claimAcademyService';

export function usePendingCompanyAdminClaim(userId: string | undefined, enabled: boolean) {
  const [needsClaim, setNeedsClaim] = useState(false);
  const [companyName, setCompanyName] = useState<string | null>(null);
  const [ready, setReady] = useState(!enabled);

  useEffect(() => {
    if (!enabled || !userId) {
      setNeedsClaim(false);
      setCompanyName(null);
      setReady(true);
      return;
    }

    let cancelled = false;
    setReady(false);
    void fetchPendingCompanyAdminClaimHint().then((hint) => {
      if (cancelled) return;
      setNeedsClaim(hint.needsClaim);
      setCompanyName(hint.companyName ?? null);
      setReady(true);
    });

    return () => {
      cancelled = true;
    };
  }, [enabled, userId]);

  return { needsClaim, companyName, ready };
};