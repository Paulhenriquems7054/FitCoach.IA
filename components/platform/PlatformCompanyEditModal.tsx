import React, { useState } from 'react';
import { Modal } from '../ui/Modal';
import { Button } from '../ui/Button';
import type { Company } from '../../services/companyService';
import type { PlatformCompanyListItem } from '../../services/companyService';
import {
  mapProvisionError,
  updateCompanyForPlatformSuperAdmin,
  rotateJoinCodePlatformSuperAdmin,
} from '../../services/platformProvisionService';

const PLAN_OPTIONS: { value: Company['planType']; label: string }[] = [
  { value: 'academy_starter_mini', label: 'Starter Mini' },
  { value: 'academy_starter', label: 'Pack Starter' },
  { value: 'academy_growth', label: 'Pack Growth' },
  { value: 'academy_pro', label: 'Pack Pro' },
];

const STATUS_OPTIONS = ['active', 'suspended', 'inactive', 'cancelled'] as const;

const PAYMENT_OPTIONS = ['paid', 'pending', 'trialing', 'active', 'overdue', 'cancelled', 'failed'] as const;

interface PlatformCompanyEditModalProps {
  company: PlatformCompanyListItem;
  onClose: () => void;
  onSaved: () => void;
  showToast: { success: (m: string) => void; error: (m: string) => void };
}

export const PlatformCompanyEditModal: React.FC<PlatformCompanyEditModalProps> = ({
  company,
  onClose,
  onSaved,
  showToast,
}) => {
  const [name, setName] = useState(company.name);
  const [email, setEmail] = useState(company.email);
  const [planType, setPlanType] = useState(company.planType as Company['planType']);
  const [maxLicenses, setMaxLicenses] = useState(String(company.maxLicenses));
  const [status, setStatus] = useState<(typeof STATUS_OPTIONS)[number]>(
    STATUS_OPTIONS.includes(company.status as (typeof STATUS_OPTIONS)[number])
      ? (company.status as (typeof STATUS_OPTIONS)[number])
      : 'active',
  );
  const [paymentStatus, setPaymentStatus] = useState(
    PAYMENT_OPTIONS.includes(company.paymentStatus as (typeof PAYMENT_OPTIONS)[number])
      ? company.paymentStatus
      : 'paid',
  );
  const [extendDays, setExtendDays] = useState('');
  const [saving, setSaving] = useState(false);
  const [rotating, setRotating] = useState(false);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    const max = parseInt(maxLicenses, 10);
    if (!name.trim() || !email.trim() || !max || max < 1) {
      showToast.error('Preencha nome, e-mail e vagas válidas.');
      return;
    }
    setSaving(true);
    try {
      const days = extendDays.trim() ? parseInt(extendDays, 10) : undefined;
      const res = await updateCompanyForPlatformSuperAdmin({
        companyId: company.id,
        name: name.trim(),
        email: email.trim(),
        planType,
        maxLicenses: max,
        status,
        paymentStatus,
        validityDays: days && days >= 1 && days <= 1095 ? days : undefined,
      });
      if (!res.ok) {
        const msg = mapProvisionError(res.error);
        showToast.error(
          res.error === 'rpc_not_deployed'
            ? 'Execute supabase/migrations/037_update_company_platform_super_admin.sql no Supabase.'
            : msg,
        );
        return;
      }
      showToast.success('Academia atualizada.');
      onSaved();
      onClose();
    } finally {
      setSaving(false);
    }
  };

  const handleRotateJoin = async () => {
    if (
      !window.confirm(
        'Trocar o código de alunos invalida o código anterior para novas adesões. Continuar?',
      )
    ) {
      return;
    }
    setRotating(true);
    try {
      const rot = await rotateJoinCodePlatformSuperAdmin(company.id, true);
      if (!rot.ok) {
        showToast.error(mapProvisionError(rot.error));
        return;
      }
      showToast.success(rot.message ?? `Novo código: ${rot.joinCode}`);
      onSaved();
    } finally {
      setRotating(false);
    }
  };

  return (
    <Modal isOpen onClose={onClose} title={`Editar — ${company.name}`} size="lg">
      <form onSubmit={handleSave} className="space-y-4">
        {!company.ownerId && (
          <p className="text-sm text-amber-700 dark:text-amber-300 bg-amber-50 dark:bg-amber-900/20 rounded-lg p-3">
            Sem owner vinculado. Administrador pode usar master <code>{company.masterCode}</code> em{' '}
            <strong>#/claim-academy</strong> ou bootstrap manual.
          </p>
        )}

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div className="sm:col-span-2">
            <label className="block text-sm font-medium mb-1">Nome da academia</label>
            <input
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={name}
              onChange={(e) => setName(e.target.value)}
              required
            />
          </div>
          <div className="sm:col-span-2">
            <label className="block text-sm font-medium mb-1">E-mail administrativo</label>
            <input
              type="email"
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium mb-1">Plano</label>
            <select
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={planType}
              onChange={(e) => setPlanType(e.target.value as Company['planType'])}
            >
              {PLAN_OPTIONS.map((p) => (
                <option key={p.value} value={p.value}>
                  {p.label}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="block text-sm font-medium mb-1">Vagas (max licenças)</label>
            <input
              type="number"
              min={1}
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={maxLicenses}
              onChange={(e) => setMaxLicenses(e.target.value)}
              required
            />
          </div>
          <div>
            <label className="block text-sm font-medium mb-1">Status</label>
            <select
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={status}
              onChange={(e) => setStatus(e.target.value as (typeof STATUS_OPTIONS)[number])}
            >
              {STATUS_OPTIONS.map((s) => (
                <option key={s} value={s}>
                  {s}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="block text-sm font-medium mb-1">Pagamento</label>
            <select
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={paymentStatus}
              onChange={(e) => setPaymentStatus(e.target.value)}
            >
              {PAYMENT_OPTIONS.map((p) => (
                <option key={p} value={p}>
                  {p}
                </option>
              ))}
            </select>
          </div>
          <div className="sm:col-span-2">
            <label className="block text-sm font-medium mb-1">Renovar validade (dias, opcional)</label>
            <input
              type="number"
              min={1}
              max={1095}
              placeholder="Ex.: 365 — recalcula a partir de hoje"
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={extendDays}
              onChange={(e) => setExtendDays(e.target.value)}
            />
            {company.expiresAt && (
              <p className="text-xs text-slate-500 mt-1">
                Expira atualmente: {new Date(company.expiresAt).toLocaleDateString('pt-BR')}
              </p>
            )}
          </div>
        </div>

        <div className="flex flex-wrap gap-2 pt-2 border-t border-slate-200 dark:border-slate-700">
          <Button type="submit" variant="primary" disabled={saving}>
            {saving ? 'Salvando…' : 'Salvar alterações'}
          </Button>
          <Button type="button" variant="secondary" onClick={onClose} disabled={saving}>
            Cancelar
          </Button>
          <Button
            type="button"
            variant="secondary"
            disabled={rotating}
            onClick={() => void handleRotateJoin()}
          >
            {rotating ? 'Gerando…' : 'Trocar código de alunos'}
          </Button>
        </div>
      </form>
    </Modal>
  );
};