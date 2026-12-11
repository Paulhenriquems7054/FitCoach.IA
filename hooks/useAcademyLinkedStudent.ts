/**
 * Aluno com vínculo ativo em company_licenses (não só academyId no perfil).
 */

import { useEffect, useState } from 'react';
import { useUser } from '../context/UserContext';
import { useActiveCompany } from '../context/ActiveCompanyContext';
import { listActiveStudentCompanies } from '../services/userCompanyLinksService';

export function useAcademyLinkedStudent(): {
  isAcademyStudent: boolean;
  loading: boolean;
  studentCompanyIds: string[];
} {
  const { user } = useUser();
  const { links, loading: linksLoading, studentCompanyIds } = useActiveCompany();
  const [resolved, setResolved] = useState(false);

  useEffect(() => {
    if (!linksLoading) {
      setResolved(true);
    }
  }, [linksLoading]);

  const fromLinks = studentCompanyIds.length > 0;
  const legacy =
    !!user &&
    ((user.tenantRole === 'student' && !!user.academyId) ||
      (user.gymRole === 'student' && !!user.gymId));

  const isAcademyStudent = fromLinks || (resolved && !fromLinks && legacy);

  return {
    isAcademyStudent,
    loading: linksLoading,
    studentCompanyIds: fromLinks
      ? studentCompanyIds
      : listActiveStudentCompanies(links),
  };
}