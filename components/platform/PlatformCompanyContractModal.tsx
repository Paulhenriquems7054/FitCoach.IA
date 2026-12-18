import React, { useCallback, useEffect, useState } from 'react';
import { Modal } from '../ui/Modal';
import { Button } from '../ui/Button';
import { Alert } from '../ui/Alert';
import type { PlatformCompanyListItem } from '../../services/companyService';
import type { Company } from '../../services/companyService';
import {
  daysRemaining,
  deriveOperationalLabel,
  listCompanyMasterAdminEventsPlatformSuperAdmin,
  mapCompanyAccessError,
  reactivateCompanyAccessPlatformSuperAdmin,
  releaseCompanyAccessPlatformSuperAdmin,
  suspendCompanyAccessPlatformSuperAdmin,
  updateCompanyContractPlatformSuperAdmin,
} from '../../services/platformCompanyAccessService';

const PLAN_OPTIONS: { value: Company['planType']; label: string }[] = [
  { value: 'academy_starter_mini', label: 'Starter Mini' },
  { value: 'academy_starter', label: 'Pack Starter' },
  { value: 'academy_growth', label: 'Pack Growth' },
  { value: 'academy_pro', label: 'Pack Pro' },
];

function toLocalInputValue(iso: string | null | undefined): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  d.setMinutes(d.getMinutes() - d.getTimezoneOffset());
  return d.toISOString().slice(0, 16);
}

function toIsoFromLocalInput(value: string): string {
  return new Date(value).toISOString();
}

interface PlatformCompanyContractModalProps {
  company: PlatformCompanyListItem;
  onClose: () => void;
  onSaved: () => void;
  showToast: { success: (m: string) => void; error: (m: string) => void };
  onOpenFinance?: () => void;
}

export const PlatformCompanyContractModal: React.FC<PlatformCompanyContractModalProps> = ({
  company,
  onClose,
  onSaved,
  showToast,
  onOpenFinance,
}) => {
  const [startedAt, setStartedAt] = useState(toLocalInputValue(company.startedAt));
  const [expiresAt, setExpiresAt] = useState(toLocalInputValue(company.expiresAt));
  const [planType, setPlanType] = useState(company.planType as Company['planType']);
  const [maxLicenses, setMaxLicenses] = useState(String(company.maxLicenses));
  const [busy, setBusy] = useState(false);
  const [events, setEvents] = useState<
    Awaited<ReturnType<typeof listCompanyMasterAdminEventsPlatformSuperAdmin>>['events']
  >([]);

  const operational = deriveOperationalLabel(company);
  const daysLeft = daysRemaining(company.expiresAt);

  const loadEvents = useCallback(async () => {
    const res = await listCompanyMasterAdminEventsPlatformSuperAdmin(company.id);
    if (res.ok) setEvents(res.events);
  }, [company.id]);

  useEffect(() => {
    void loadEvents();
  }, [loadEvents]);

  const saveContract = async (eventKind: 'master_contract_updated' | 'master_contract_renewed') => {
    if (!startedAt || !expiresAt) {
      showToast.error('Informe início e fim da vigência.');
      return;
    }
    const max = parseInt(maxLicenses, 10);
    if (!max || max < 1) {
      showToast.error('Vagas inválidas.');
      return;
    }
    setBusy(true);
    try {
      const res = await updateCompanyContractPlatformSuperAdmin({
        companyId: company.id,
        startedAt: toIsoFromLocalInput(startedAt),
        expiresAt: toIsoFromLocalInput(expiresAt),
        planType,
        maxLicenses: max,
        eventKind,
      });
      if (!res.ok) {
        showToast.error(mapCompanyAccessError(res.error));
        return;
      }
      showToast.success(eventKind === 'master_contract_renewed' ? 'Vigência renovada.' : 'Contrato atualizado.');
      await loadEvents();
      onSaved();
    } finally {
      setBusy(false);
    }
  };

  const runAction = async (
    label: string,
    fn: () => Promise<{ ok: boolean; error?: string }>,
  ) => {
    if (!window.confirm(`${label} — confirma?`)) return;
    setBusy(true);
    try {
      const res = await fn();
      if (!res.ok) {
        showToast.error(mapCompanyAccessError(res.error));
        return;
      }
      showToast.success('Operação concluída.');
      await loadEvents();
      onSaved();
    } finally {
      setBusy(false);
    }
  };

  return (
    <Modal isOpen onClose={onClose} title={`Contrato e acesso — ${company.name}`} size="lg">
      <div className="space-y-5">
        <Alert type="info" title="Estados independentes">
          <strong>Financeiro:</strong> registrar e <strong>confirmar</strong> PIX (use Financeiro).{' '}
          <strong>Contrato:</strong> datas e plano abaixo. <strong>Operacional:</strong> liberar / suspender / reativar.
          Registrar pagamento <strong>não</strong> libera acesso.
        </Alert>

        <SummaryGrid company={company} operational={operational} daysLeft={daysLeft} />

        <ContractForm
          startedAt={startedAt}
          expiresAt={expiresAt}
          planType={planType}
          maxLicenses={maxLicenses}
          setStartedAt={setStartedAt}
          setExpiresAt={setExpiresAt}
          setPlanType={setPlanType}
          setMaxLicenses={setMaxLicenses}
          busy={busy}
          onSaveContract={() => void saveContract('master_contract_updated')}
          onRenew={() => void saveContract('master_contract_renewed')}
        />

        <OpsBlock
          busy={busy}
          company={company}
          onRelease={() =>
            void runAction('Liberar acesso', () => releaseCompanyAccessPlatformSuperAdmin(company.id))
          }
          onSuspend={() =>
            void runAction('Suspender acesso', () => suspendCompanyAccessPlatformSuperAdmin(company.id))
          }
          onReactivate={() =>
            void runAction('Reativar acesso', () => reactivateCompanyAccessPlatformSuperAdmin(company.id))
          }
          onOpenFinance={onOpenFinance}
        />

        <EventsBlock events={events} onRefresh={() => void loadEvents()} />
      </div>
    </Modal>
  );
};

const SummaryGrid: React.FC<{
  company: PlatformCompanyListItem;
  operational: string;
  daysLeft: number | null;
}> = ({ company, operational, daysLeft }) => (
  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-sm">
    <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
      <p className="text-xs text-slate-500">Situação operacional</p>
      <p className="font-medium">{operational}</p>
      <p className="text-xs mt-1">Status DB: {company.status}</p>
    </div>
    <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
      <p className="text-xs text-slate-500">Financeiro (companies)</p>
      <p className="font-medium">{company.paymentStatus}</p>
      <p className="text-xs mt-1">{company.paymentsCount ?? 0} registro(s) PIX no histórico</p>
    </div>
    <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
      <p className="text-xs text-slate-500">Vagas</p>
      <p className="font-medium">
        {company.licensesUsed ?? '—'} / {company.maxLicenses} usadas
      </p>
    </div>
    <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
      <p className="text-xs text-slate-500">Dias restantes</p>
      <p className="font-medium">{daysLeft != null ? `${daysLeft} dia(s)` : '—'}</p>
      {company.accessGrantedAt && (
        <p className="text-xs text-slate-500 mt-1">
          Liberada em: {new Date(company.accessGrantedAt).toLocaleString('pt-BR')}
        </p>
      )}
    </div>
  </div>
);

const ContractForm: React.FC<{
  startedAt: string;
  expiresAt: string;
  planType: Company['planType'];
  maxLicenses: string;
  setStartedAt: (v: string) => void;
  setExpiresAt: (v: string) => void;
  setPlanType: (v: Company['planType']) => void;
  setMaxLicenses: (v: string) => void;
  busy: boolean;
  onSaveContract: () => void;
  onRenew: () => void;
}> = (props) => (
  <div className="border-t border-slate-200 dark:border-slate-700 pt-4 space-y-3">
    <h3 className="text-sm font-semibold">Vigência e plano</h3>
    <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
      <div>
        <label className="block text-sm font-medium mb-1">Início da vigência</label>
        <input
          type="datetime-local"
          className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
          value={props.startedAt}
          onChange={(e) => props.setStartedAt(e.target.value)}
        />
      </div>
      <div>
        <label className="block text-sm font-medium mb-1">Fim da vigência</label>
        <input
          type="datetime-local"
          className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
          value={props.expiresAt}
          onChange={(e) => props.setExpiresAt(e.target.value)}
        />
      </div>
      <div>
        <label className="block text-sm font-medium mb-1">Plano</label>
        <select
          className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
          value={props.planType}
          onChange={(e) => props.setPlanType(e.target.value as Company['planType'])}
        >
          {PLAN_OPTIONS.map((p) => (
            <option key={p.value} value={p.value}>
              {p.label}
            </option>
          ))}
        </select>
      </div>
      <div>
        <label className="block text-sm font-medium mb-1">Vagas</label>
        <input
          type="number"
          min={1}
          className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
          value={props.maxLicenses}
          onChange={(e) => props.setMaxLicenses(e.target.value)}
        />
      </div>
    </div>
    <div className="flex flex-wrap gap-2">
      <Button type="button" variant="primary" disabled={props.busy} onClick={props.onSaveContract}>
        Salvar vigência
      </Button>
      <Button type="button" variant="secondary" disabled={props.busy} onClick={props.onRenew}>
        Renovar vigência (novas datas)
      </Button>
    </div>
  </div>
);

const OpsBlock: React.FC<{
  busy: boolean;
  company: PlatformCompanyListItem;
  onRelease: () => void;
  onSuspend: () => void;
  onReactivate: () => void;
  onOpenFinance?: () => void;
}> = ({ busy, company, onRelease, onSuspend, onReactivate, onOpenFinance }) => (
  <div className="border-t border-slate-200 dark:border-slate-700 pt-4 space-y-2">
    <h3 className="text-sm font-semibold">Ações operacionais</h3>
    <div className="flex flex-wrap gap-2">
      <Button type="button" variant="primary" disabled={busy} onClick={onRelease}>
        Liberar acesso
      </Button>
      <Button type="button" variant="secondary" disabled={busy} onClick={onSuspend}>
        Suspender
      </Button>
      <Button
        type="button"
        variant="secondary"
        disabled={busy || company.status !== 'suspended'}
        onClick={onReactivate}
      >
        Reativar
      </Button>
      {onOpenFinance && (
        <Button type="button" variant="secondary" onClick={onOpenFinance}>
          Histórico financeiro
        </Button>
      )}
    </div>
  </div>
);

const EventsBlock: React.FC<{
  events: Awaited<ReturnType<typeof listCompanyMasterAdminEventsPlatformSuperAdmin>>['events'];
  onRefresh: () => void;
}> = ({ events, onRefresh }) => (
  <div className="border-t border-slate-200 dark:border-slate-700 pt-4">
    <div className="flex justify-between items-center mb-2">
      <h3 className="text-sm font-semibold">Histórico administrativo</h3>
      <Button type="button" size="sm" variant="secondary" onClick={onRefresh}>
        Atualizar
      </Button>
    </div>
    {events.length === 0 ? (
      <p className="text-sm text-slate-500">Nenhum evento Master registrado ainda.</p>
    ) : (
      <ul className="text-xs space-y-2 max-h-40 overflow-y-auto">
        {events.map((e) => (
          <li key={e.id} className="border-b border-slate-100 dark:border-slate-800 pb-1">
            <span className="font-medium">{e.event}</span> — {new Date(e.createdAt).toLocaleString('pt-BR')}
          </li>
        ))}
      </ul>
    )}
  </div>
);
