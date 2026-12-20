/**
 * Adesão do aluno à academia via código compartilhado (pós-login).
 */

import React, { useEffect, useState } from 'react';
import { Card } from '../components/ui/Card';
import { Button } from '../components/ui/Button';
import { Alert } from '../components/ui/Alert';
import { useUser } from '../context/UserContext';
import { useActiveCompany } from '../context/ActiveCompanyContext';
import { useToast } from '../components/ui/Toast';
import {
  mapJoinCodeError,
  previewCompanyJoinCode,
  redeemCompanyJoinCode,
} from '../services/joinCodeService';
import { getAccountType } from '../utils/accountType';
import {
  clearPendingAcademyJoinCode,
  getPendingAcademyJoinCode,
} from '../utils/pendingAcademyJoinCode';
import { getSupabaseClient } from '../services/supabaseService';

const AcademyJoinPage: React.FC = () => {
  const { user } = useUser();
  const { refreshLinks, setActiveCompanyId } = useActiveCompany();
  const { showSuccess, showError } = useToast();
  const [code, setCode] = useState('');
  const [previewName, setPreviewName] = useState<string | null>(null);
  const [step, setStep] = useState<'input' | 'confirm' | 'done'>('input');
  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState<string | null>(null);

  const userEmail = user?.email ?? user?.username ?? undefined;

  useEffect(() => {
    const pending = getPendingAcademyJoinCode(userEmail);
    if (pending) {
      setCode(pending);
    }
  }, [userEmail]);

  useEffect(() => {
    if (!user?.id) return;

    let cancelled = false;
    (async () => {
      const accountType = getAccountType(user);
      let isPlatformSuperAdmin = false;
      let isPlatformDeveloper = false;
      try {
        const supabase = getSupabaseClient();
        const { data: ctx } = await supabase.rpc('get_platform_authorization_context');
        if (ctx && typeof ctx === 'object' && (ctx as { ok?: boolean }).ok) {
          isPlatformSuperAdmin = Boolean(
            (ctx as { is_platform_super_admin?: boolean }).is_platform_super_admin,
          );
          isPlatformDeveloper = Boolean(
            (ctx as { is_platform_developer?: boolean }).is_platform_developer,
          );
        }
      } catch {
        /* sem RPC — só heurística de perfil */
      }

      const staffProfile =
        isPlatformSuperAdmin ||
        isPlatformDeveloper ||
        user.gymRole === 'admin' ||
        user.gymRole === 'trainer' ||
        user.gymRole === 'receptionist' ||
        user.tenantRole === 'admin_academy';

      if (!cancelled && staffProfile) {
        clearPendingAcademyJoinCode();
        window.location.hash = '#/home';
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [user, userEmail]);

  const skipAcademyJoin = () => {
    clearPendingAcademyJoinCode();
    window.location.hash = '#/home';
  };

  if (!user?.id) {
    return (
      <div className="min-h-screen flex items-center justify-center p-4 bg-slate-50 dark:bg-slate-900">
        <Card className="max-w-md w-full p-6">
          <h1 className="text-xl font-bold mb-4">Vincular à academia</h1>
          <p className="text-slate-600 dark:text-slate-400 mb-4">
            Faça login para informar o código compartilhado da sua academia.
          </p>
          <Button variant="primary" onClick={() => { window.location.hash = '#/login'; }}>
            Ir para login
          </Button>
        </Card>
      </div>
    );
  }

  const handlePreview = async () => {
    if (!code.trim()) return;
    setLoading(true);
    setMessage(null);
    setPreviewName(null);
    try {
      const result = await previewCompanyJoinCode(code);
      if (result.alreadyLinked) {
        setMessage(mapJoinCodeError('already_linked'));
        setStep('done');
        return;
      }
      if (!result.ok) {
        showError(mapJoinCodeError(result.error));
        return;
      }
      setPreviewName(result.companyDisplayName ?? 'Academia');
      setStep('confirm');
    } finally {
      setLoading(false);
    }
  };

  const handleRedeem = async () => {
    setLoading(true);
    try {
      const result = await redeemCompanyJoinCode(code);
      if (result.ok) {
        clearPendingAcademyJoinCode();
        await refreshLinks();
        if (result.companyId) {
          setActiveCompanyId(result.companyId);
        }
        showSuccess(
          result.error === 'already_linked'
            ? mapJoinCodeError('already_linked')
            : 'Vínculo com a academia confirmado!',
        );
        setStep('done');
        setTimeout(() => {
          window.location.hash = '#/home';
        }, 1500);
      } else {
        showError(mapJoinCodeError(result.error));
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center p-4 bg-slate-50 dark:bg-slate-900">
      <Card className="max-w-lg w-full p-6 space-y-4">
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          Código da academia
        </h1>
        <p className="text-sm text-slate-600 dark:text-slate-400">
          Peça o código compartilhado ao responsável da academia. Este código não é sua senha de login.
        </p>

        {message && <Alert variant="info">{message}</Alert>}

        {step === 'input' && (
          <>
            <input
              type="text"
              className="w-full rounded-lg border border-slate-300 dark:border-slate-600 px-3 py-2 uppercase"
              placeholder="Código da academia"
              value={code}
              onChange={(e) => setCode(e.target.value.toUpperCase())}
              autoComplete="off"
            />
            <div className="flex flex-col gap-2 sm:flex-row sm:items-center">
              <Button variant="primary" disabled={loading || !code.trim()} onClick={handlePreview}>
                Validar código
              </Button>
              <Button variant="secondary" type="button" onClick={skipAcademyJoin}>
                Continuar sem academia
              </Button>
            </div>
          </>
        )}

        {step === 'confirm' && previewName && (
          <>
            <Alert variant="success">
              Academia: <strong>{previewName}</strong>
            </Alert>
            <div className="flex gap-2">
              <Button variant="secondary" onClick={() => setStep('input')}>
                Voltar
              </Button>
              <Button variant="primary" disabled={loading} onClick={handleRedeem}>
                Confirmar adesão
              </Button>
            </div>
          </>
        )}

        {step === 'done' && (
          <Button variant="primary" onClick={() => { window.location.hash = '#/home'; }}>
            Ir para início
          </Button>
        )}
      </Card>
    </div>
  );
};

export default AcademyJoinPage;