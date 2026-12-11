/**
 * FASE 046 — Ativação administrativa da academia (proprietário).
 */

import React, { useEffect, useState } from 'react';
import type { User } from '../types';
import { Card } from '../components/ui/Card';
import { Button } from '../components/ui/Button';
import { Alert } from '../components/ui/Alert';
import { useUser } from '../context/UserContext';
import { useActiveCompany } from '../context/ActiveCompanyContext';
import { useToast } from '../components/ui/Toast';
import {
  claimAcademyOwnership,
  fetchPendingCompanyAdminClaimHint,
  mapClaimAcademyError,
} from '../services/claimAcademyService';
import { getSupabaseClient } from '../services/supabaseService';

const ClaimAcademyPage: React.FC = () => {
  const { user, setUser } = useUser();
  const { refreshLinks, setActiveCompanyId } = useActiveCompany();
  const { showSuccess, showError } = useToast();
  const [code, setCode] = useState('');
  const [loading, setLoading] = useState(false);
  const [done, setDone] = useState(false);
  const [companyLabel, setCompanyLabel] = useState<string | null>(null);
  const [pendingName, setPendingName] = useState<string | null>(null);
  const [sessionEmail, setSessionEmail] = useState<string | null>(null);

  useEffect(() => {
    void getSupabaseClient()
      .auth.getUser()
      .then(({ data: { user: authUser } }) => {
        setSessionEmail(authUser?.email ?? null);
      })
      .catch(() => setSessionEmail(null));
  }, []);

  useEffect(() => {
    if (!user?.id) return;
    void fetchPendingCompanyAdminClaimHint().then((h) => {
      if (h.needsClaim && h.companyName) {
        setPendingName(h.companyName);
      }
    });
  }, [user?.id]);

  if (!sessionEmail && !user?.id) {
    return (
      <div className="min-h-screen flex items-center justify-center p-4 bg-slate-50 dark:bg-slate-900">
        <Card className="max-w-md w-full p-6 space-y-4">
          <h1 className="text-xl font-bold">Ativar administração da academia</h1>
          <p className="text-sm text-slate-600 dark:text-slate-400">
            Faça login com o e-mail administrativo cadastrado pela plataforma.
          </p>
          <Button variant="primary" onClick={() => { window.location.hash = '#/login'; }}>
            Ir para login
          </Button>
        </Card>
      </div>
    );
  }

  const handleClaim = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!code.trim()) return;

    setLoading(true);
    try {
      const result = await claimAcademyOwnership(code, user.id);
      if (!result.ok) {
        showError(mapClaimAcademyError(result.error));
        return;
      }

      setCompanyLabel(result.companyName ?? 'sua academia');
      setDone(true);

      if (result.companyId) {
        setActiveCompanyId(result.companyId);
        await refreshLinks();
      }

      try {
        const supabase = getSupabaseClient();
        const { data: row } = await supabase.from('users').select('*').eq('id', user.id).maybeSingle();
        if (row) {
          setUser({
            ...user,
            gymId: (row as { gym_id?: string }).gym_id ?? user.gymId,
            academyId: (row as { academy_id?: string }).academy_id ?? user.academyId,
            gymRole: ((row as { gym_role?: string }).gym_role as User['gymRole']) ?? user.gymRole,
            tenantRole: ((row as { tenant_role?: string }).tenant_role as User['tenantRole']) ?? user.tenantRole,
            planType: (row as { plan_type?: string }).plan_type ?? user.planType,
            accountType: 'academy',
          });
        }
      } catch {
        /* perfil será recarregado na próxima sessão */
      }

      showSuccess(
        result.alreadyOwner
          ? 'Você já é o administrador desta academia.'
          : 'Administração da academia ativada com sucesso.',
      );
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center p-4 bg-slate-50 dark:bg-slate-900">
      <Card className="max-w-lg w-full p-6 space-y-4">
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          Ativar administração da academia
        </h1>
        <p className="text-sm text-slate-600 dark:text-slate-400">
          Exclusivo para o proprietário autorizado. Use o{' '}
          <strong>código administrativo</strong> (master) fornecido no Painel Master — não use o código de
          alunos. O e-mail desta conta deve ser o <strong>e-mail administrativo</strong> da academia.
        </p>
        {pendingName && (
          <Alert type="warning" title="Academia pendente">
            Sua conta corresponde à academia <strong>{pendingName}</strong>. Informe o código
            administrativo que o Super Admin da plataforma forneceu no cadastro (coluna Admin na lista do
            Painel Master).
          </Alert>
        )}
        <Alert type="info" title="Alunos">
          Alunos não usam esta tela — eles vinculam-se em{' '}
          <button
            type="button"
            className="underline text-primary-600"
            onClick={() => { window.location.hash = '#/academy-join'; }}
          >
            Vincular à academia
          </button>{' '}
          com o código de vínculo da academia.
        </Alert>

        {done ? (
          <div className="space-y-4">
            <Alert type="success" title="Concluído">
              {companyLabel
                ? `Painel disponível para ${companyLabel}. Compartilhe o código de vínculo (não o código administrativo) com seus alunos.`
                : 'Painel administrativo disponível.'}
            </Alert>
            <Button
              variant="primary"
              className="w-full"
              onClick={() => {
                window.location.hash = '#/student-management';
              }}
            >
              Ir ao painel da academia
            </Button>
          </div>
        ) : (
          <form onSubmit={handleClaim} className="space-y-4">
            <div>
              <label className="block text-sm font-medium mb-1">Código administrativo</label>
              <input
                type="text"
                className="w-full rounded-lg border border-slate-300 dark:border-slate-600 px-3 py-2 uppercase tracking-wide"
                placeholder="Ex.: ACADEMIA-XXX (coluna Admin, com hífen)"
                value={code}
                onChange={(e) => setCode(e.target.value.toUpperCase())}
                autoComplete="off"
                disabled={loading}
              />
              <p className="text-xs text-slate-500 mt-1">
                Conta logada (Supabase): {sessionEmail ?? user.email ?? 'sessão não detectada — faça login por e-mail'}
              </p>
            </div>
            <Button type="submit" variant="primary" className="w-full" disabled={loading || !code.trim()}>
              {loading ? 'Ativando…' : 'Confirmar ativação'}
            </Button>
          </form>
        )}
      </Card>
    </div>
  );
};

export default ClaimAcademyPage;