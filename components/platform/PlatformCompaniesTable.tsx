import React from 'react';
import { Card } from '../ui/Card';
import { Button } from '../ui/Button';
import type { PlatformCompanyListItem } from '../../services/companyService';

interface PlatformCompaniesTableProps {
  companies: PlatformCompanyListItem[];
  loading: boolean;
  error: string | null;
  onRefresh: () => void;
  onEditCompany?: (company: PlatformCompanyListItem) => void;
  compact?: boolean;
}

export const PlatformCompaniesTable: React.FC<PlatformCompaniesTableProps> = ({
  companies,
  loading,
  error,
  onRefresh,
  onEditCompany,
  compact = false,
}) => {
  const copy = (text: string) => {
    if (navigator.clipboard?.writeText) {
      navigator.clipboard.writeText(text).catch(() => {});
    }
  };

  return (
    <Card className={`p-4 sm:p-6 ${compact ? '' : 'mb-6'}`}>
      <div className="flex flex-wrap items-center justify-between gap-2 mb-4">
        <div>
          <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
            Academias na plataforma
          </h2>
          <p className="text-xs text-slate-500">
            {companies.length} cadastro{companies.length === 1 ? '' : 's'} — visível só para Super Admin
          </p>
        </div>
        <Button type="button" size="sm" variant="secondary" onClick={onRefresh} disabled={loading}>
          {loading ? 'Atualizando…' : 'Atualizar lista'}
        </Button>
      </div>

      {error && (
        <p className="text-sm text-red-600 dark:text-red-400 mb-3">
          {error}
          {!error.includes('036') && (
            <span className="block text-xs mt-1">
              Se a lista estiver vazia, aplique{' '}
              <code className="text-xs">migrations/036_list_companies_platform_super_admin.sql</code> no
              Supabase.
            </span>
          )}
        </p>
      )}

      {loading && companies.length === 0 ? (
        <p className="text-sm text-slate-500">Carregando academias…</p>
      ) : companies.length === 0 ? (
        <p className="text-sm text-slate-500">Nenhuma academia cadastrada ainda.</p>
      ) : (
        <div className="overflow-x-auto">
          <table className="w-full text-sm min-w-[640px]">
            <thead>
              <tr className="border-b border-slate-200 dark:border-slate-700 text-left">
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Academia</th>
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Plano</th>
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Código alunos</th>
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Admin</th>
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Owner</th>
                {onEditCompany && (
                  <th className="py-2 font-medium text-slate-600 dark:text-slate-400">Ações</th>
                )}
              </tr>
            </thead>
            <tbody>
              {companies.map((c) => (
                <tr
                  key={c.id}
                  className="border-b border-slate-100 dark:border-slate-800 align-top"
                >
                  <td className="py-3 pr-3">
                    <div className="font-medium text-slate-900 dark:text-white">{c.name}</div>
                    <div className="text-xs text-slate-500 truncate max-w-[200px]">{c.email}</div>
                  </td>
                  <td className="py-3 pr-3 text-slate-600 dark:text-slate-300">
                    {c.planName || c.planType}
                    <div className="text-xs">{c.maxLicenses} vagas</div>
                  </td>
                  <td className="py-3 pr-3">
                    <code className="text-xs bg-slate-100 dark:bg-slate-800 px-1 rounded">
                      {c.joinCode || '—'}
                    </code>
                    {c.joinCode && (
                      <Button
                        type="button"
                        size="sm"
                        variant="secondary"
                        className="ml-1 mt-1"
                        onClick={() => copy(c.joinCode!)}
                      >
                        Copiar
                      </Button>
                    )}
                  </td>
                  <td className="py-3 pr-3">
                    <code className="text-xs">{c.masterCode || '—'}</code>
                  </td>
                  <td className="py-3 pr-3">
                    {c.ownerId ? (
                      <span className="text-emerald-600 dark:text-emerald-400 text-xs">Vinculado</span>
                    ) : (
                      <span className="text-amber-600 dark:text-amber-400 text-xs">Sem owner</span>
                    )}
                  </td>
                  {onEditCompany && (
                    <td className="py-3">
                      <Button type="button" size="sm" variant="secondary" onClick={() => onEditCompany(c)}>
                        Editar
                      </Button>
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </Card>
  );
};