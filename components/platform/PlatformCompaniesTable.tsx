import React from 'react';
import { Card } from '../ui/Card';
import { Button } from '../ui/Button';
import type { PlatformCompanyListItem } from '../../services/companyService';
import { deriveOperationalLabel, daysRemaining } from '../../services/platformCompanyAccessService';

function formatShortMoney(amount: number): string {
  try {
    return new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }).format(amount);
  } catch {
    return String(amount);
  }
}

function financeBadge(c: PlatformCompanyListItem): { label: string; className: string } {
  const count = c.paymentsCount ?? 0;
  const hasLast = c.lastPaymentReceivedAt != null;
  if (count === 0 && !hasLast) {
    return {
      label: 'Sem registro PIX',
      className: 'bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-400',
    };
  }
  if (c.paymentStatus !== 'paid') {
    return {
      label: 'PIX registrado · acesso pendente',
      className: 'bg-amber-100 text-amber-800 dark:bg-amber-900/40 dark:text-amber-200',
    };
  }
  return {
    label: 'PIX + comercial pago',
    className: 'bg-emerald-100 text-emerald-800 dark:bg-emerald-900/40 dark:text-emerald-200',
  };
}

interface PlatformCompaniesTableProps {
  companies: PlatformCompanyListItem[];
  loading: boolean;
  error: string | null;
  onRefresh: () => void;
  onEditCompany?: (company: PlatformCompanyListItem) => void;
  onFinanceCompany?: (company: PlatformCompanyListItem) => void;
  onContractCompany?: (company: PlatformCompanyListItem) => void;
  compact?: boolean;
}

export const PlatformCompaniesTable: React.FC<PlatformCompaniesTableProps> = ({
  companies,
  loading,
  error,
  onRefresh,
  onEditCompany,
  onFinanceCompany,
  onContractCompany,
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
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Contrato / acesso</th>
                <th className="py-2 pr-3 font-medium text-slate-600 dark:text-slate-400">Financeiro</th>
                {(onEditCompany || onFinanceCompany || onContractCompany) && (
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
                  <td className="py-3 pr-3 text-xs">
                    <div className="font-medium text-slate-800 dark:text-slate-200">
                      {deriveOperationalLabel(c)}
                    </div>
                    {c.expiresAt && (
                      <div className="text-slate-500">
                        Fim: {new Date(c.expiresAt).toLocaleDateString('pt-BR')}
                        {daysRemaining(c.expiresAt) != null && ` (${daysRemaining(c.expiresAt)}d)`}
                      </div>
                    )}
                  </td>
                  <td className="py-3 pr-3">
                    {(() => {
                      const b = financeBadge(c);
                      return (
                        <div className="space-y-1">
                          <span className={`inline-block text-xs px-2 py-0.5 rounded-full ${b.className}`}>
                            {b.label}
                          </span>
                          {c.lastPaymentReceivedAt && c.lastPaymentAmount != null && (
                            <div className="text-xs text-slate-500">
                              Último: {formatShortMoney(c.lastPaymentAmount)} —{' '}
                              {new Date(c.lastPaymentReceivedAt).toLocaleDateString('pt-BR')}
                            </div>
                          )}
                          <div className="text-xs text-slate-500">Acesso: {c.paymentStatus}</div>
                        </div>
                      );
                    })()}
                  </td>
                  {(onEditCompany || onFinanceCompany || onContractCompany) && (
                    <td className="py-3">
                      <div className="flex flex-wrap gap-1">
                        {onContractCompany && (
                          <Button
                            type="button"
                            size="sm"
                            variant="secondary"
                            onClick={() => onContractCompany(c)}
                          >
                            Contrato
                          </Button>
                        )}
                        {onFinanceCompany && (
                          <Button
                            type="button"
                            size="sm"
                            variant="secondary"
                            onClick={() => onFinanceCompany(c)}
                          >
                            Financeiro
                          </Button>
                        )}
                        {onEditCompany && (
                          <Button type="button" size="sm" variant="secondary" onClick={() => onEditCompany(c)}>
                            Editar
                          </Button>
                        )}
                      </div>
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