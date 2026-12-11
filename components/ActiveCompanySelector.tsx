import React from 'react';
import { useActiveCompany } from '../context/ActiveCompanyContext';
import { isCompanySelectable } from '../services/userCompanyLinksService';

/**
 * Preferência de tenant na sessão — não substitui validação backend.
 */
export const ActiveCompanySelector: React.FC = () => {
  const {
    links,
    loading,
    activeCompanyId,
    setActiveCompanyId,
    studentCompanyIds,
    staffCompanyIds,
  } = useActiveCompany();

  const options = React.useMemo(() => {
    const ids = [...new Set([...studentCompanyIds, ...staffCompanyIds])];
    return ids.filter((id) => isCompanySelectable(links, id));
  }, [links, studentCompanyIds, staffCompanyIds]);

  if (loading || options.length <= 1) {
    return null;
  }

  return (
    <label className="flex items-center gap-2 text-sm text-slate-600 dark:text-slate-300">
      <span className="hidden sm:inline">Academia:</span>
      <select
        className="rounded border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-800 px-2 py-1 text-sm"
        value={activeCompanyId ?? ''}
        onChange={(e) => {
          const id = e.target.value;
          if (id) setActiveCompanyId(id);
        }}
      >
        {options.map((id) => (
          <option key={id} value={id}>
            {id.slice(0, 8)}…
          </option>
        ))}
      </select>
    </label>
  );
};