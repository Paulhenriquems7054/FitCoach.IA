/**
 * Academia ativa na sessão (preferência de UI). Autorização = vínculos via RPC.
 */

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';
import { useUser } from './UserContext';
import {
  getUserCompanyLinks,
  userHasCompanyAccess,
  type UserCompanyLink,
  listActiveStudentCompanies,
  listStaffCompanies,
  canAccessCompanyAsStaff,
} from '../services/userCompanyLinksService';

import { ACTIVE_COMPANY_STORAGE_KEY, clearActiveCompanySession } from '../services/consumptionCompanyContext';

const STORAGE_KEY = ACTIVE_COMPANY_STORAGE_KEY;

export interface ActiveCompanyContextValue {
  links: UserCompanyLink[];
  loading: boolean;
  error: string | null;
  activeCompanyId: string | null;
  setActiveCompanyId: (companyId: string) => boolean;
  refreshLinks: () => Promise<void>;
  studentCompanyIds: string[];
  staffCompanyIds: string[];
  isAuthorizedStudentAt: (companyId: string) => boolean;
  isAuthorizedStaffAt: (companyId: string) => boolean;
}

const ActiveCompanyContext = createContext<ActiveCompanyContextValue | undefined>(
  undefined,
);

function pickDefaultCompanyId(
  links: UserCompanyLink[],
  stored: string | null,
): string | null {
  const studentIds = listActiveStudentCompanies(links);
  const staffIds = listStaffCompanies(links);
  const all = [...new Set([...studentIds, ...staffIds])];
  if (all.length === 0) return null;
  if (stored && all.includes(stored)) return stored;
  return all[0];
}

export const ActiveCompanyProvider: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => {
  const { user } = useUser();
  const [links, setLinks] = useState<UserCompanyLink[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [activeCompanyId, setActiveCompanyIdState] = useState<string | null>(null);

  const refreshLinks = useCallback(async () => {
    if (!user?.id) {
      setLinks([]);
      setActiveCompanyIdState(null);
      setError(null);
      clearActiveCompanySession();
      return;
    }
    setLoading(true);
    setError(null);
    const result = await getUserCompanyLinks();
    setLoading(false);
    if (!result.ok) {
      setLinks([]);
      setError(result.error ?? 'Erro ao carregar vínculos');
      setActiveCompanyIdState(null);
      return;
    }
    setLinks(result.links);
    const stored =
      typeof sessionStorage !== 'undefined'
        ? sessionStorage.getItem(STORAGE_KEY)
        : null;
    const next = pickDefaultCompanyId(result.links, stored);
    setActiveCompanyIdState(next);
    if (next && typeof sessionStorage !== 'undefined') {
      sessionStorage.setItem(STORAGE_KEY, next);
    }
  }, [user?.id]);

  useEffect(() => {
    void refreshLinks();
  }, [refreshLinks]);

  const setActiveCompanyId = useCallback(
    (companyId: string): boolean => {
      const ok =
        userHasCompanyAccess(links, companyId) ||
        canAccessCompanyAsStaff(links, companyId);
      if (!ok) return false;
      setActiveCompanyIdState(companyId);
      if (typeof sessionStorage !== 'undefined') {
        sessionStorage.setItem(STORAGE_KEY, companyId);
      }
      return true;
    },
    [links],
  );

  const studentCompanyIds = useMemo(
    () => listActiveStudentCompanies(links),
    [links],
  );
  const staffCompanyIds = useMemo(() => listStaffCompanies(links), [links]);

  const value: ActiveCompanyContextValue = {
    links,
    loading,
    error,
    activeCompanyId,
    setActiveCompanyId,
    refreshLinks,
    studentCompanyIds,
    staffCompanyIds,
    isAuthorizedStudentAt: (id) =>
      links.some(
        (l) =>
          l.companyId === id &&
          l.status === 'active' &&
          l.kind === 'student_license' &&
          (l.seatRole === 'student' || !l.seatRole),
      ),
    isAuthorizedStaffAt: (id) => canAccessCompanyAsStaff(links, id),
  };

  return (
    <ActiveCompanyContext.Provider value={value}>
      {children}
    </ActiveCompanyContext.Provider>
  );
};

export function useActiveCompany(): ActiveCompanyContextValue {
  const ctx = useContext(ActiveCompanyContext);
  if (!ctx) {
    throw new Error('useActiveCompany deve ser usado dentro de ActiveCompanyProvider');
  }
  return ctx;
}