import React, { useCallback, useEffect, useRef, useState } from 'react';
import { Modal } from '../ui/Modal';
import { Button } from '../ui/Button';
import { Alert } from '../ui/Alert';
import type { PlatformCompanyListItem } from '../../services/companyService';
import {
  listCompanyPaymentRecordsPlatformSuperAdmin,
  mapCompanyFinanceError,
  registerCompanyManualPaymentPlatformSuperAdmin,
  confirmCompanyManualPaymentPlatformSuperAdmin,
  voidCompanyManualPaymentPlatformSuperAdmin,
  isPaymentFinanciallyConfirmed,
  validateManualPaymentForm,
  type CompanyPaymentRecord,
} from '../../services/platformCompanyFinanceService';

function formatMoney(amount: number, currency: string): string {
  try {
    return new Intl.NumberFormat('pt-BR', { style: 'currency', currency }).format(amount);
  } catch {
    return `${amount.toFixed(2)} ${currency}`;
  }
}

function formatDateTime(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleString('pt-BR');
}

function paymentStatusLabel(p: CompanyPaymentRecord): string {
  if (p.status === 'recorded' && p.confirmedAt) return 'Confirmado (PIX)';
  const map: Record<string, string> = {
    recorded: 'Registrado (aguarda confirmação)',
    voided: 'Anulado',
    pending: 'Pendente',
    succeeded: 'Confirmado',
    failed: 'Falhou',
    refunded: 'Estornado',
  };
  return map[p.status] ?? p.status;
}

interface PlatformCompanyFinanceModalProps {
  company: PlatformCompanyListItem;
  onClose: () => void;
  onRegistered: () => void;
  showToast: { success: (m: string) => void; error: (m: string) => void };
}

export const PlatformCompanyFinanceModal: React.FC<PlatformCompanyFinanceModalProps> = ({
  company,
  onClose,
  onRegistered,
  showToast,
}) => {
  const [payments, setPayments] = useState<CompanyPaymentRecord[]>([]);
  const [loadingHistory, setLoadingHistory] = useState(true);
  const [historyError, setHistoryError] = useState<string | null>(null);

  const [amount, setAmount] = useState('');
  const [receivedAt, setReceivedAt] = useState(() => {
    const d = new Date();
    d.setMinutes(d.getMinutes() - d.getTimezoneOffset());
    return d.toISOString().slice(0, 16);
  });
  const [externalReference, setExternalReference] = useState('');
  const [adminNotes, setAdminNotes] = useState('');
  const [ackNoReference, setAckNoReference] = useState(false);
  const [saving, setSaving] = useState(false);
  const [actionId, setActionId] = useState<string | null>(null);
  const [hasMoreHistory, setHasMoreHistory] = useState(false);
  const listOffsetRef = useRef(0);
  const pageSize = 50;

  const loadHistory = useCallback(async (append = false) => {
    setLoadingHistory(true);
    if (!append) {
      setHistoryError(null);
    }
    const offset = append ? listOffsetRef.current : 0;
    const res = await listCompanyPaymentRecordsPlatformSuperAdmin(company.id, {
      limit: pageSize,
      offset,
    });
    if (!res.ok) {
      setHistoryError(mapCompanyFinanceError(res.error));
      if (!append) {
        setPayments([]);
        listOffsetRef.current = 0;
      }
    } else {
      if (append) {
        setPayments((prev) => [...prev, ...res.payments]);
        listOffsetRef.current = offset + res.payments.length;
      } else {
        setPayments(res.payments);
        listOffsetRef.current = res.payments.length;
      }
      setHasMoreHistory(res.hasMore === true);
    }
    setLoadingHistory(false);
  }, [company.id]);

  useEffect(() => {
    void loadHistory();
  }, [loadHistory]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const refTrim = externalReference.trim();
    const validation = validateManualPaymentForm({
      amount,
      receivedAt,
      externalReference,
      ackNoReference: !refTrim && ackNoReference,
    });
    if (validation) {
      showToast.error(validation);
      return;
    }
    const receivedIso = new Date(receivedAt).toISOString();

    setSaving(true);
    try {
      const res = await registerCompanyManualPaymentPlatformSuperAdmin({
        companyId: company.id,
        amount: amount.trim(),
        receivedAt: receivedIso,
        paymentMethod: 'manual_pix',
        externalReference: refTrim || undefined,
        adminNotes: adminNotes.trim() || undefined,
        ackNoReference: !refTrim && ackNoReference,
      });
      if (!res.ok) {
        const base =
          res.error === 'rpc_not_deployed'
            ? mapCompanyFinanceError('rpc_not_deployed')
            : mapCompanyFinanceError(res.error);
        const extra =
          res.error === 'duplicate_reference' && res.existingPaymentId
            ? ` (ID existente: ${res.existingPaymentId})`
            : '';
        showToast.error(`${base}${extra}`);
        return;
      }
      showToast.success('Pagamento PIX registrado. O acesso da academia não foi alterado automaticamente.');
      setAmount('');
      setExternalReference('');
      setAdminNotes('');
      setAckNoReference(false);
      await loadHistory(false);
      onRegistered();
    } finally {
      setSaving(false);
    }
  };

  const handleConfirm = async (p: CompanyPaymentRecord) => {
    if (!window.confirm('Confirmar que este PIX foi validado administrativamente?')) return;
    setActionId(p.id);
    try {
      const res = await confirmCompanyManualPaymentPlatformSuperAdmin(p.id);
      if (!res.ok) {
        showToast.error(mapCompanyFinanceError(res.error));
        return;
      }
      showToast.success('Pagamento confirmado. Acesso operacional não foi alterado.');
      await loadHistory(false);
      onRegistered();
    } finally {
      setActionId(null);
    }
  };

  const handleVoid = async (p: CompanyPaymentRecord) => {
    if (!window.confirm('Anular este registro (somente se ainda não confirmado)?')) return;
    setActionId(p.id);
    try {
      const res = await voidCompanyManualPaymentPlatformSuperAdmin(p.id);
      if (!res.ok) {
        showToast.error(mapCompanyFinanceError(res.error));
        return;
      }
      showToast.success('Registro anulado.');
      await loadHistory(false);
      onRegistered();
    } finally {
      setActionId(null);
    }
  };

  return (
    <Modal isOpen onClose={onClose} title={`Financeiro — ${company.name}`} size="lg">
      <div className="space-y-6">
        <Alert type="info" title="Registro e confirmação financeira">
          <strong>Registrar</strong> grava o PIX no histórico. <strong>Confirmar pagamento</strong> valida o recebimento
          e atualiza <code>payment_status</code> quando aplicável — sem liberar acesso. Use <strong>Contrato</strong>{' '}
          para vigência e liberação operacional.
        </Alert>

        <MotionSummary company={company} payments={payments} />

        <form onSubmit={handleSubmit} className="space-y-4 border-t border-slate-200 dark:border-slate-700 pt-4">
          <h3 className="text-sm font-semibold text-slate-800 dark:text-slate-200">Registrar pagamento PIX</h3>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium mb-1">Valor recebido (R$) *</label>
              <input
                type="text"
                inputMode="decimal"
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={amount}
                onChange={(e) => setAmount(e.target.value)}
                placeholder="Ex.: 499,90"
                required
              />
            </div>
            <div>
              <label className="block text-sm font-medium mb-1">Data do recebimento *</label>
              <input
                type="datetime-local"
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={receivedAt}
                onChange={(e) => setReceivedAt(e.target.value)}
                required
              />
            </div>
            <div className="sm:col-span-2">
              <label className="block text-sm font-medium mb-1">Referência / ID da transação</label>
              <input
                type="text"
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={externalReference}
                onChange={(e) => {
                  setExternalReference(e.target.value);
                  if (e.target.value.trim()) {
                    setAckNoReference(false);
                  }
                }}
                placeholder="Recomendado — protege contra duplicidade por referência"
                maxLength={200}
              />
              {!externalReference.trim() && (
                <div className="mt-3 rounded-lg border border-amber-200 dark:border-amber-800 bg-amber-50/80 dark:bg-amber-900/20 p-3 space-y-2">
                  <p className="text-sm text-amber-900 dark:text-amber-200">
                    Sem referência, o sistema <strong>não</strong> poderá impedir registros duplicados pelo ID da
                    transação.
                  </p>
                  <label className="flex items-start gap-2 text-sm cursor-pointer">
                    <input
                      type="checkbox"
                      className="mt-1"
                      checked={ackNoReference}
                      onChange={(e) => setAckNoReference(e.target.checked)}
                    />
                    <span>Confirmo que desejo registrar este PIX sem referência externa.</span>
                  </label>
                </div>
              )}
            </div>
            <div className="sm:col-span-2">
              <label className="block text-sm font-medium mb-1">Observações administrativas</label>
              <textarea
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600 min-h-[72px]"
                value={adminNotes}
                onChange={(e) => setAdminNotes(e.target.value)}
                maxLength={2000}
                placeholder="Ex.: comprovante conferido, contrato anual"
              />
            </div>
          </div>
          <p className="text-xs text-slate-500">Método: PIX manual — o responsável pelo registro é o usuário autenticado (gravado no servidor).</p>
          <div className="flex flex-wrap gap-2 justify-end">
            <Button type="button" variant="secondary" onClick={onClose}>
              Fechar
            </Button>
            <Button type="submit" variant="primary" disabled={saving}>
              {saving ? 'Registrando…' : 'Registrar pagamento'}
            </Button>
          </div>
        </form>

        <div className="border-t border-slate-200 dark:border-slate-700 pt-4">
          <div className="flex items-center justify-between gap-2 mb-3">
            <h3 className="text-sm font-semibold text-slate-800 dark:text-slate-200">Histórico</h3>
            <Button
              type="button"
              size="sm"
              variant="secondary"
              onClick={() => void loadHistory(false)}
              disabled={loadingHistory}
            >
              Atualizar
            </Button>
          </div>
          {historyError && (
            <p className="text-sm text-red-600 dark:text-red-400 mb-2">
              {historyError}
              <span className="block text-xs mt-1">
                Se a RPC não existir, aplique{' '}
                <code className="text-xs">migrations/055_company_payment_records_master.sql</code> quando autorizado.
              </span>
            </p>
          )}
          {loadingHistory && payments.length === 0 ? (
            <p className="text-sm text-slate-500">Carregando histórico…</p>
          ) : payments.length === 0 ? (
            <p className="text-sm text-slate-500">Nenhum pagamento registrado para esta academia.</p>
          ) : (
            <div className="overflow-x-auto max-h-64 overflow-y-auto">
              <table className="w-full text-sm min-w-[520px]">
                <thead>
                  <tr className="border-b border-slate-200 dark:border-slate-700 text-left">
                    <th className="py-2 pr-2 font-medium text-slate-600">Data receb.</th>
                    <th className="py-2 pr-2 font-medium text-slate-600">Valor</th>
                    <th className="py-2 pr-2 font-medium text-slate-600">Método</th>
                    <th className="py-2 pr-2 font-medium text-slate-600">Referência</th>
                    <th className="py-2 pr-2 font-medium text-slate-600">Situação</th>
                    <th className="py-2 pr-2 font-medium text-slate-600">Registrado por</th>
                    <th className="py-2 font-medium text-slate-600">Ações</th>
                  </tr>
                </thead>
                <tbody>
                  {payments.map((p) => (
                    <tr key={p.id} className="border-b border-slate-100 dark:border-slate-800 align-top">
                      <td className="py-2 pr-2 whitespace-nowrap">{formatDateTime(p.receivedAt)}</td>
                      <td className="py-2 pr-2">{formatMoney(p.amount, p.currency)}</td>
                      <td className="py-2 pr-2">{p.paymentMethod}</td>
                      <td className="py-2 pr-2 max-w-[120px] truncate" title={p.externalReference ?? ''}>
                        {p.externalReference || '—'}
                      </td>
                      <td className="py-2 pr-2">{paymentStatusLabel(p)}</td>
                      <td className="py-2 pr-2 text-xs">
                        <div>{p.recordedByEmail || p.recordedByUserId.slice(0, 8)}</div>
                        <div className="text-slate-500">{formatDateTime(p.recordedAt)}</div>
                        {p.confirmedAt && (
                          <div className="text-emerald-600 dark:text-emerald-400 mt-1">
                            Confirmado: {formatDateTime(p.confirmedAt)}
                          </div>
                        )}
                      </td>
                      <td className="py-2">
                        <div className="flex flex-col gap-1">
                          {p.status === 'recorded' && !isPaymentFinanciallyConfirmed(p) && (
                            <Button
                              type="button"
                              size="sm"
                              variant="primary"
                              disabled={actionId === p.id}
                              onClick={() => void handleConfirm(p)}
                            >
                              Confirmar
                            </Button>
                          )}
                          {p.status === 'recorded' && !isPaymentFinanciallyConfirmed(p) && (
                            <Button
                              type="button"
                              size="sm"
                              variant="secondary"
                              disabled={actionId === p.id}
                              onClick={() => void handleVoid(p)}
                            >
                              Anular
                            </Button>
                          )}
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
          {hasMoreHistory && (
            <div className="mt-3 flex justify-center">
              <Button
                type="button"
                size="sm"
                variant="secondary"
                disabled={loadingHistory}
                onClick={() => void loadHistory(true)}
              >
                {loadingHistory ? 'Carregando…' : 'Carregar mais'}
              </Button>
            </div>
          )}
        </div>
      </div>
    </Modal>
  );
};

const MotionSummary: React.FC<{
  company: PlatformCompanyListItem;
  payments: CompanyPaymentRecord[];
}> = ({ company, payments }) => {
  const accessLabel =
    company.paymentStatus === 'paid'
      ? 'Comercial: pago (companies.payment_status)'
      : `Comercial: ${company.paymentStatus}`;

  const last = payments[0] ?? (company.lastPaymentReceivedAt
    ? {
        amount: company.lastPaymentAmount ?? 0,
        currency: 'BRL',
        receivedAt: company.lastPaymentReceivedAt,
        paymentMethod: company.lastPaymentMethod ?? 'manual_pix',
      }
    : null);

  return (
    <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-sm">
      <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
        <p className="text-xs text-slate-500 mb-1">Situação comercial (acesso)</p>
        <p className="font-medium">{accessLabel}</p>
        <p className="text-xs text-slate-500 mt-1">
          {company.paymentsCount != null && company.paymentsCount > 0
            ? `${company.paymentsCount} pagamento(s) no histórico`
            : 'Sem registros financeiros no histórico'}
        </p>
      </div>
      <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-3">
        <p className="text-xs text-slate-500 mb-1">Último pagamento registrado</p>
        {last ? (
          <p className="font-medium">
            {formatMoney(Number(last.amount), 'BRL')} — {formatDateTime(String(last.receivedAt))}
          </p>
        ) : (
          <p className="text-slate-600 dark:text-slate-400">Nenhum</p>
        )}
      </div>
    </div>
  );
};
