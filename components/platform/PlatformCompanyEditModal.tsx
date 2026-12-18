import React, { useState } from 'react';
import { Modal } from '../ui/Modal';
import { Button } from '../ui/Button';
import type { PlatformCompanyListItem } from '../../services/companyService';
import {
  mapProvisionError,
  updateCompanyForPlatformSuperAdmin,
  rotateJoinCodePlatformSuperAdmin,
} from '../../services/platformProvisionService';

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
  const [saving, setSaving] = useState(false);
  const [rotating, setRotating] = useState(false);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !email.trim()) {
      showToast.error('Preencha nome e e-mail.');
      return;
    }
    setSaving(true);
    try {
      const res = await updateCompanyForPlatformSuperAdmin({
        companyId: company.id,
        name: name.trim(),
        email: email.trim(),
      });
      if (!res.ok) {
        const msg = mapProvisionError(res.error);
        showToast.error(
          res.error === 'rpc_not_deployed'
            ? 'Execute supabase/migrations/057_master_finance_access_hardening.sql quando autorizado.'
            : msg,
        );
        return;
      }
      showToast.success('Dados de contato atualizados.');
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

        <p className="text-xs text-slate-500">
          Plano, vigência, pagamento e status operacional são geridos em{' '}
          <strong>Contrato</strong> e <strong>Financeiro</strong> (MASTER-03.1). Esta tela altera apenas
          nome e e-mail de contato.
        </p>

        <ReadonlySummary company={company} />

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
        </div>

        <div className="flex flex-wrap gap-2 pt-2 border-t border-slate-200 dark:border-slate-700">
          <Button type="submit" variant="primary" disabled={saving}>
            {saving ? 'Salvando…' : 'Salvar contato'}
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

const ReadonlySummary: React.FC<{ company: PlatformCompanyListItem }> = ({ company }) => (
  <div className="grid grid-cols-2 gap-2 text-sm rounded-lg border border-slate-200 dark:border-slate-700 p-3 bg-slate-50 dark:bg-slate-900/40">
    <SummaryField label="Plano" value={company.planName || company.planType} />
    <SummaryField label="Status" value={company.status} />
    <SummaryField label="Pagamento" value={company.paymentStatus} />
    <SummaryField
      label="Vagas"
      value={`${company.licensesUsed ?? '—'} / ${company.maxLicenses}`}
    />
    {company.expiresAt && (
      <SummaryField
        label="Vigência até"
        value={new Date(company.expiresAt).toLocaleDateString('pt-BR')}
      />
    )}
    {(company.confirmedPaymentsCount ?? 0) > 0 && (
      <SummaryField label="PIX confirmados" value={String(company.confirmedPaymentsCount)} />
    )}
  </div>
);

function SummaryField({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <span className="text-xs text-slate-500">{label}</span>
      <p className="font-medium">{value}</p>
    </div>
  );
}