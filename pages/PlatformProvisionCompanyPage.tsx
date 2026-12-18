/**
 * FASE 045 — Cadastro de academias pelo Super Admin (Painel Master).
 */

import React, { useCallback, useEffect, useState } from 'react';
import { Card } from '../components/ui/Card';
import { Button } from '../components/ui/Button';
import { Alert } from '../components/ui/Alert';
import { useAdminPageGate } from '../hooks/useAdminPageGate';
import { useToast } from '../components/ui/Toast';
import type { Company } from '../services/companyService';
import {
  mapProvisionError,
  provisionAcademyWithGymAdmin,
  rotateJoinCodePlatformSuperAdmin,
  type ProvisionCommercialKind,
  type ProvisionCompanyResult,
} from '../services/platformProvisionService';
import { normalizeAcademyNameToJoinBase } from '../utils/joinCodeNormalization';
import {
  listCompaniesForPlatformSuperAdmin,
  type PlatformCompanyListItem,
} from '../services/companyService';
import { PlatformCompaniesTable } from '../components/platform/PlatformCompaniesTable';
import { PlatformCompanyEditModal } from '../components/platform/PlatformCompanyEditModal';
import { PlatformCompanyFinanceModal } from '../components/platform/PlatformCompanyFinanceModal';
import { PlatformCompanyContractModal } from '../components/platform/PlatformCompanyContractModal';

const PLAN_OPTIONS: { value: Company['planType']; label: string }[] = [
  { value: 'academy_starter_mini', label: 'Starter Mini' },
  { value: 'academy_starter', label: 'Pack Starter' },
  { value: 'academy_growth', label: 'Pack Growth' },
  { value: 'academy_pro', label: 'Pack Pro' },
];

const PlatformProvisionCompanyPage: React.FC = () => {
  const masterGate = useAdminPageGate('platform_master');
  const { showSuccess, showError } = useToast();

  const [name, setName] = useState('');
  const [responsibleName, setResponsibleName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [cnpj, setCnpj] = useState('');
  const [planType, setPlanType] = useState<Company['planType']>('academy_starter');
  const [maxLicenses, setMaxLicenses] = useState<string>('');
  const [commercialKind, setCommercialKind] = useState<ProvisionCommercialKind>('pending_payment');
  const [validityDays, setValidityDays] = useState<string>('90');
  const [adminUsername, setAdminUsername] = useState('');
  const [adminPassword, setAdminPassword] = useState('');
  const [adminPasswordConfirm, setAdminPasswordConfirm] = useState('');
  const [loading, setLoading] = useState(false);
  const [result, setResult] = useState<ProvisionCompanyResult | null>(null);
  const [rotateLoading, setRotateLoading] = useState(false);
  const [companies, setCompanies] = useState<PlatformCompanyListItem[]>([]);
  const [companiesLoading, setCompaniesLoading] = useState(true);
  const [companiesError, setCompaniesError] = useState<string | null>(null);
  const [showCreateForm, setShowCreateForm] = useState(false);
  const [editingCompany, setEditingCompany] = useState<PlatformCompanyListItem | null>(null);
  const [financeCompany, setFinanceCompany] = useState<PlatformCompanyListItem | null>(null);
  const [contractCompany, setContractCompany] = useState<PlatformCompanyListItem | null>(null);

  const loadCompanies = useCallback(async () => {
    setCompaniesLoading(true);
    setCompaniesError(null);
    const res = await listCompaniesForPlatformSuperAdmin();
    if (!res.ok) {
      setCompaniesError(
        res.error === 'unauthorized'
          ? 'Sem permissão para listar academias. Confira se admin123 tem platform_super_admin (seed_default_platform_roles.sql).'
          : res.error === 'rpc_not_deployed'
            ? 'RPC de listagem ausente no banco. Execute supabase/migrations/036_list_companies_platform_super_admin.sql no SQL Editor e recarregue (Ctrl+F5).'
            : 'Não foi possível carregar a lista. Veja o console ou execute a migration 036 no Supabase.',
      );
      setCompanies([]);
    } else {
      setCompanies(res.companies);
    }
    setCompaniesLoading(false);
  }, []);

  useEffect(() => {
    if (masterGate === 'allowed') {
      void loadCompanies();
    }
  }, [masterGate, loadCompanies]);

  const previewBase = name.trim() ? normalizeAcademyNameToJoinBase(name) : '';

  if (masterGate === 'loading') {
    return <p className="p-6 text-sm text-slate-500">Carregando permissões…</p>;
  }

  if (masterGate === 'denied') {
    return (
      <div className="max-w-lg mx-auto p-6">
        <Card className="p-6">
          <Alert type="error" title="Acesso negado">
            Somente Super Admin da plataforma pode cadastrar academias por este painel.
          </Alert>
        </Card>
      </div>
    );
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (adminPassword.length < 6) {
      showError('Senha inicial do administrador: mínimo 6 caracteres.');
      return;
    }
    if (adminPassword !== adminPasswordConfirm) {
      showError('Confirmação de senha não confere.');
      return;
    }

    setLoading(true);
    setResult(null);
    try {
      const res = await provisionAcademyWithGymAdmin({
        name,
        email,
        phone: phone || undefined,
        cnpj: cnpj || undefined,
        responsibleName: responsibleName || undefined,
        planType,
        maxLicenses: maxLicenses ? parseInt(maxLicenses, 10) : undefined,
        commercialKind,
        validityDays: parseInt(validityDays, 10) || 90,
        adminPassword,
        adminUsername: adminUsername.trim() || undefined,
      });

      if (!res.ok) {
        showError(mapProvisionError(res.error));
        return;
      }

      setResult(res);
      if (res.adminBootstrapOk) {
        showSuccess('Academia e administrador criados com sucesso.');
      } else {
        showError(
          mapProvisionError(res.adminBootstrapError) +
            ' A academia e o código de alunos já existem — veja o resumo abaixo.',
        );
      }
      void loadCompanies();
      setShowCreateForm(false);
    } finally {
      setLoading(false);
    }
  };

  const studentJoinUrl =
    typeof window !== 'undefined'
      ? `${window.location.origin}/#/academy-join`
      : '#/academy-join';

  const copyText = (text: string, label: string) => {
    if (navigator.clipboard?.writeText) {
      navigator.clipboard.writeText(text).catch(() => {});
      showSuccess(`${label} copiado.`);
    }
  };

  const copyJoinCode = () => {
    if (result?.joinCode && navigator.clipboard?.writeText) {
      navigator.clipboard.writeText(result.joinCode).catch(() => {});
      showSuccess('Código copiado.');
    }
  };

  const handleRotate = async () => {
    if (!result?.companyId) return;
    const msg =
      'Trocar o código invalida o código anterior para novas adesões. Alunos já vinculados não são removidos. Continuar?';
    if (!window.confirm(msg)) return;

    setRotateLoading(true);
    try {
      const rot = await rotateJoinCodePlatformSuperAdmin(result.companyId, true);
      if (!rot.ok || !rot.joinCode) {
        showError(mapProvisionError(rot.error));
        return;
      }
      setResult({ ...result, joinCode: rot.joinCode });
      showSuccess(rot.message ?? 'Código atualizado.');
    } finally {
      setRotateLoading(false);
    }
  };

  return (
    <div className="max-w-4xl mx-auto px-4 py-8 space-y-6">
      <header className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold text-slate-900 dark:text-white">Painel Master</h1>
          <p className="text-sm text-slate-600 dark:text-slate-400 mt-1">
            Academias B2B provisionadas na plataforma. Cadastro novo gera código de alunos em{' '}
            <strong>#/academy-join</strong>.
          </p>
        </div>
        <Button
          type="button"
          variant="primary"
          onClick={() => setShowCreateForm((v) => !v)}
        >
          {showCreateForm ? 'Fechar cadastro' : 'Cadastrar nova academia'}
        </Button>
      </header>

      <PlatformCompaniesTable
        companies={companies}
        loading={companiesLoading}
        error={companiesError}
        onRefresh={() => void loadCompanies()}
        onEditCompany={setEditingCompany}
        onFinanceCompany={setFinanceCompany}
        onContractCompany={setContractCompany}
      />

      {contractCompany && (
        <PlatformCompanyContractModal
          company={contractCompany}
          onClose={() => setContractCompany(null)}
          onSaved={() => void loadCompanies()}
          showToast={{ success: showSuccess, error: showError }}
          onOpenFinance={() => {
            setFinanceCompany(contractCompany);
          }}
        />
      )}

      {financeCompany && (
        <PlatformCompanyFinanceModal
          company={financeCompany}
          onClose={() => setFinanceCompany(null)}
          onRegistered={() => void loadCompanies()}
          showToast={{ success: showSuccess, error: showError }}
        />
      )}

      {editingCompany && (
        <PlatformCompanyEditModal
          company={editingCompany}
          onClose={() => setEditingCompany(null)}
          onSaved={() => void loadCompanies()}
          showToast={{ success: showSuccess, error: showError }}
        />
      )}

      {showCreateForm && (
      <Card className="p-6">
        <h2 className="text-lg font-semibold mb-4 text-slate-900 dark:text-white">
          Nova academia
        </h2>
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium mb-1">Nome da academia *</label>
            <input
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={name}
              onChange={(e) => setName(e.target.value)}
              required
            />
            {previewBase && (
              <p className="text-xs text-slate-500 mt-1">
                Prévia do código-base: <code>{previewBase}</code> (sufixo numérico se houver colisão)
              </p>
            )}
          </div>

          <div>
            <label className="block text-sm font-medium mb-1">Responsável</label>
            <input
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={responsibleName}
              onChange={(e) => setResponsibleName(e.target.value)}
            />
          </div>

          <div>
            <label className="block text-sm font-medium mb-1">E-mail administrativo *</label>
            <input
              type="email"
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              required
            />
          </div>

          <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-4 space-y-3 bg-slate-50/80 dark:bg-slate-800/40">
            <p className="text-sm font-semibold text-slate-800 dark:text-slate-200">
              Acesso do administrador da academia (contratante)
            </p>
            <div>
              <label className="block text-sm font-medium mb-1">Login (usuário)</label>
              <input
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={adminUsername}
                onChange={(e) => setAdminUsername(e.target.value)}
                placeholder="Opcional — padrão gerado a partir do nome"
                autoComplete="off"
              />
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className="block text-sm font-medium mb-1">Senha inicial *</label>
                <input
                  type="password"
                  minLength={6}
                  className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                  value={adminPassword}
                  onChange={(e) => setAdminPassword(e.target.value)}
                  required
                  autoComplete="new-password"
                />
              </div>
              <div>
                <label className="block text-sm font-medium mb-1">Confirmar senha *</label>
                <input
                  type="password"
                  minLength={6}
                  className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                  value={adminPasswordConfirm}
                  onChange={(e) => setAdminPasswordConfirm(e.target.value)}
                  required
                  autoComplete="new-password"
                />
              </div>
            </div>
            <p className="text-xs text-slate-500">
              O administrador entra em <strong>#/login</strong> com e-mail ou login acima e esta senha. Painel: academia
              (não plataforma).
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium mb-1">Telefone</label>
              <input
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={phone}
                onChange={(e) => setPhone(e.target.value)}
              />
            </div>
            <div>
              <label className="block text-sm font-medium mb-1">CNPJ</label>
              <input
                className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
                value={cnpj}
                onChange={(e) => setCnpj(e.target.value)}
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium mb-1">Plano *</label>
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
            <label className="block text-sm font-medium mb-1">Situação comercial *</label>
            <select
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={commercialKind}
              onChange={(e) => setCommercialKind(e.target.value as ProvisionCommercialKind)}
            >
              <option value="pending_payment">Pagamento pendente (padrão)</option>
              <option value="paid_confirmed">Pagamento confirmado</option>
              <option value="trial">Trial autorizado</option>
              <option value="pilot">Piloto autorizado</option>
              <option value="courtesy">Cortesia autorizada</option>
            </select>
            <p className="text-xs text-slate-500 mt-1">
              Cadastrar a academia não confirma pagamento. Use &quot;Pagamento confirmado&quot; somente com evidência legítima.
            </p>
          </div>

          <div>
            <label className="block text-sm font-medium mb-1">Validade (dias) *</label>
            <input
              type="number"
              min={1}
              max={1095}
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={validityDays}
              onChange={(e) => setValidityDays(e.target.value)}
              required
            />
          </div>

          <div>
            <label className="block text-sm font-medium mb-1">Capacidade de alunos (vagas)</label>
            <input
              type="number"
              min={1}
              placeholder="Padrão do plano se vazio"
              className="w-full px-3 py-2 border rounded-lg dark:bg-slate-800 dark:border-slate-600"
              value={maxLicenses}
              onChange={(e) => setMaxLicenses(e.target.value)}
            />
          </div>

          <Button type="submit" className="w-full" disabled={loading}>
            {loading ? 'Provisionando…' : 'Cadastrar academia'}
          </Button>
        </form>
      </Card>
      )}

      {result?.ok && result.joinCode && (
        <Card className="p-6 border border-emerald-200 dark:border-emerald-800">
          <h2 className="text-lg font-semibold mb-3">Academia criada</h2>
          {result.adminBootstrapOk === false && (
            <Alert type="info" title="Administrador não vinculado automaticamente" className="mb-4">
              <p>{mapProvisionError(result.adminBootstrapError)}</p>
              <p className="mt-2">
                <strong>Opção A (recomendada agora):</strong> crie o usuário no Auth (mesmo e-mail administrativo) →
                login em #/login → #/claim-academy com o código <strong>ACADEMIA-…</strong> abaixo.
              </p>
              <p className="mt-1">
                <strong>Opção B:</strong> aplique a migration 033, faça deploy da Edge{' '}
                <code>platform-provision-gym-admin</code> e use o script{' '}
                <code>supabase/scripts/manual_bootstrap_gym_admin.sql</code> no SQL Editor.
              </p>
            </Alert>
          )}
          <dl className="space-y-2 text-sm">
            <div>
              <dt className="text-slate-500">Nome</dt>
              <dd className="font-medium">{result.companyName}</dd>
            </div>
            {result.adminBootstrapOk && (
              <div className="rounded-md border border-amber-200 dark:border-amber-800 p-3 space-y-2 bg-amber-50/50 dark:bg-amber-900/10">
                <dt className="text-slate-600 dark:text-slate-300 font-medium">Credenciais do administrador</dt>
                <dd className="space-y-1">
                  <div>
                    E-mail: <code>{result.email}</code>
                    <Button
                      type="button"
                      size="sm"
                      variant="secondary"
                      className="ml-2"
                      onClick={() => copyText(result.email ?? '', 'E-mail')}
                    >
                      Copiar
                    </Button>
                  </div>
                  {result.adminUsername && (
                    <div>
                      Login: <code>{result.adminUsername}</code>
                      <Button
                        type="button"
                        size="sm"
                        variant="secondary"
                        className="ml-2"
                        onClick={() => copyText(result.adminUsername ?? '', 'Login')}
                      >
                        Copiar
                      </Button>
                    </div>
                  )}
                  {result.adminInitialPassword && (
                    <div>
                      Senha inicial: <code>{result.adminInitialPassword}</code>
                      <Button
                        type="button"
                        size="sm"
                        variant="secondary"
                        className="ml-2"
                        onClick={() => copyText(result.adminInitialPassword ?? '', 'Senha')}
                      >
                        Copiar
                      </Button>
                    </div>
                  )}
                </dd>
                <p className="text-xs text-slate-500">Guarde agora — a senha não é exibida novamente.</p>
              </div>
            )}
            <div>
              <dt className="text-slate-500">Código para alunos (compartilhar na academia)</dt>
              <dd className="flex items-center gap-2 flex-wrap">
                <code className="px-2 py-1 bg-slate-100 dark:bg-slate-800 rounded text-base">
                  {result.joinCode}
                </code>
                <Button type="button" size="sm" variant="secondary" onClick={copyJoinCode}>
                  Copiar código
                </Button>
                <Button
                  type="button"
                  size="sm"
                  variant="secondary"
                  onClick={() => copyText(`${studentJoinUrl}\nCódigo: ${result.joinCode}`, 'Link e código')}
                >
                  Copiar link + código
                </Button>
              </dd>
              <dd className="text-xs text-slate-500 mt-1">
                Alunos: abrem {studentJoinUrl} após criar conta ou login.
              </dd>
            </div>
            <div>
              <dt className="text-slate-500">Plano / vagas</dt>
              <dd>
                {result.planType} — {result.maxLicenses} vagas
              </dd>
            </div>
            {!result.adminBootstrapOk && result.masterCode && (
              <div>
                <dt className="text-slate-500">Código administrativo (claim manual)</dt>
                <dd>
                  <code>{result.masterCode}</code>
                </dd>
              </div>
            )}
          </dl>
          <p className="text-xs text-slate-500 mt-4 space-y-1">
            <span className="block">
              Administrador: painel da academia (Gerenciar alunos, configurações) — contexto{' '}
              <strong>Academia — Administração</strong>.
            </span>
            <span className="block">
              Alunos usam somente o <strong>código de vínculo</strong> — nunca o código administrativo.
            </span>
          </p>
          <Button
            type="button"
            variant="secondary"
            size="sm"
            className="mt-4"
            disabled={rotateLoading}
            onClick={handleRotate}
          >
            {rotateLoading ? 'Processando…' : 'Trocar código (Super Admin)'}
          </Button>
        </Card>
      )}
    </div>
  );
};

export default PlatformProvisionCompanyPage;