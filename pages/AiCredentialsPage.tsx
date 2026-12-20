/**
 * Configuração BYOK — ativação guiada do Coach Virtual (Fase IA-A.1 / IA-A.2.4).
 */

import React, { useEffect, useState, useCallback, useRef } from 'react';
import { Card } from '../components/ui/Card';
import { Button } from '../components/ui/Button';
import { Alert } from '../components/ui/Alert';
import { useRouter } from '../hooks/useRouter';
import { useToast } from '../components/ui/Toast';
import { useUser } from '../context/UserContext';
import {
  fetchByokCredentialStatus,
  validateAndSaveByokCredential,
  type ByokCredentialStatus,
} from '../services/byokCredentialService';
import { BYOK_INVALID_KEY, ByokError } from '../services/byokErrors';
import { purgeLegacyApiKeysFromLocalStorage } from '../constants/apiConfig';
import { isEligibleStudentForIndividualAi } from '../services/studentAiProfile';
import {
  disableStudentAiIndividualFully,
  fetchStudentAiConsentStatus,
  fetchStudentAiProfileGateStatus,
  prepareStudentAiByokProfile,
  optInStudentAiIndividual,
  optOutStudentAiIndividual,
  revokeByokCredentialOnly,
  type StudentAiConsentKnowledge,
} from '../services/studentAiConsentService';
import {
  isPlatformDeveloperAuthorized,
  isPlatformSuperAdminAuthorized,
} from '../services/platformAuthorizationService';
import { STUDENT_AI_INDIVIDUAL_TERMS_VERSION } from '../services/studentAiConsentConstants';
import { getStudentAiEligibility } from '../services/invokeAiWithPolicy';
import { CoachByokActivationWizard } from '../components/coach/CoachByokActivationWizard';

const AiCredentialsPage: React.FC = () => {
  const { navigate } = useRouter();
  const { showSuccess, showError, showWarning } = useToast();
  const { user } = useUser();
  const [status, setStatus] = useState<ByokCredentialStatus>({ configured: false });
  const [consentOptedIn, setConsentOptedIn] = useState(false);
  const [consentKnowledge, setConsentKnowledge] = useState<StudentAiConsentKnowledge>('unknown');
  const [consentTermsVersion, setConsentTermsVersion] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [apiKeyInput, setApiKeyInput] = useState('');
  const [defaultModel, setDefaultModel] = useState('gemini-1.5-flash');
  const [saving, setSaving] = useState(false);
  const [optInIntent, setOptInIntent] = useState(false);
  const [chatEligibilityAllowed, setChatEligibilityAllowed] = useState(false);
  const [chatEligibilityMessage, setChatEligibilityMessage] = useState<string | undefined>();
  const [serverProfileAllowed, setServerProfileAllowed] = useState<boolean | null>(null);
  const [serverProfileKnowledge, setServerProfileKnowledge] = useState<StudentAiConsentKnowledge>(
    'unknown',
  );

  const loadGenerationRef = useRef(0);
  const loadedUserIdRef = useRef<string | undefined>(undefined);

  const platformDev = user?.id ? isPlatformDeveloperAuthorized(user.id) : false;
  const platformSa = user?.id ? isPlatformSuperAdminAuthorized(user.id) : false;
  const studentEligible = isEligibleStudentForIndividualAi(user, {
    platformDeveloper: platformDev,
    platformSuperAdmin: platformSa,
  });

  const refreshChatEligibility = useCallback(async (expectedUserId: string) => {
    const eligibility = await getStudentAiEligibility();
    if (user?.id !== expectedUserId) return;
    setChatEligibilityAllowed(eligibility.allowed);
    setChatEligibilityMessage(eligibility.message);
  }, [user?.id]);

  const resetTransientStateForUserChange = useCallback(() => {
    setApiKeyInput('');
    setSaving(false);
    setStatus({ configured: false });
    setConsentOptedIn(false);
    setConsentKnowledge('unknown');
    setConsentTermsVersion(null);
    setOptInIntent(false);
    setChatEligibilityAllowed(false);
    setChatEligibilityMessage(undefined);
    setServerProfileAllowed(null);
    setServerProfileKnowledge('unknown');
    setDefaultModel('gemini-1.5-flash');
  }, []);

  const loadStatus = useCallback(async (expectedUserId: string) => {
    const generation = ++loadGenerationRef.current;
    setLoading(true);
    try {
      purgeLegacyApiKeysFromLocalStorage();
      const [s, consent, profileGate] = await Promise.all([
        fetchByokCredentialStatus(),
        fetchStudentAiConsentStatus(),
        fetchStudentAiProfileGateStatus(),
      ]);
      if (loadGenerationRef.current !== generation || user?.id !== expectedUserId) return;
      setStatus(s);
      setServerProfileAllowed(profileGate.allowed);
      setServerProfileKnowledge(profileGate.knowledge);
      setConsentKnowledge(consent.knowledge);
      if (consent.knowledge === 'known') {
        setConsentOptedIn(Boolean(consent.opted_in));
        setConsentTermsVersion(consent.terms_version ?? null);
        setOptInIntent(Boolean(consent.opted_in));
      }
      if (s.default_model) setDefaultModel(s.default_model);
      await refreshChatEligibility(expectedUserId);
    } finally {
      if (loadGenerationRef.current === generation && user?.id === expectedUserId) {
        setLoading(false);
      }
    }
  }, [refreshChatEligibility, user?.id]);

  useEffect(() => {
    const userId = user?.id;
    if (!userId) {
      loadGenerationRef.current += 1;
      loadedUserIdRef.current = undefined;
      resetTransientStateForUserChange();
      setLoading(false);
      return;
    }
    const userChanged = loadedUserIdRef.current !== userId;
    if (userChanged) {
      loadedUserIdRef.current = userId;
      resetTransientStateForUserChange();
    }
    void loadStatus(userId);
  }, [user?.id, loadStatus, resetTransientStateForUserChange]);

  useEffect(() => {
    const hash = typeof window !== 'undefined' ? window.location.hash : '';
    if (hash.includes('ativar') || hash.includes('wizard=1')) {
      const el = document.getElementById('ativar-coach');
      el?.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }
  }, [loading, studentEligible]);

  const handleConfirmConsent = async () => {
    if (!studentEligible) {
      showError('A IA opcional está disponível apenas para alunos.');
      return;
    }
    if (!optInIntent) {
      showError('Marque a caixa de adesão para continuar.');
      return;
    }
    setSaving(true);
    try {
      const prepared = await prepareStudentAiByokProfile();
      if (!prepared.allowed) {
        const isPlatform =
          platformDev || platformSa || user?.role === 'developer';
        if (isPlatform) {
          showError(
            'Contas de desenvolvedor ou administrador da plataforma não usam a IA BYOK de aluno. Use uma conta de aluno ou B2C para testar.',
          );
        } else if (prepared.code === 'ACCOUNT_ACCESS_BLOCKED') {
          showError('Sua conta está com acesso bloqueado. A IA opcional não está disponível.');
        } else if (prepared.knowledge === 'unknown') {
          showError(
            'Não foi possível validar seu perfil no servidor. Verifique se as migrations 050–051 e 061 estão aplicadas no Supabase.',
          );
        } else {
          showError(
            'O servidor ainda não reconhece seu perfil de aluno. Aplique a migration 061 no Supabase (após 050/051), use o código de vínculo da academia ou entre com uma conta B2C sem papel de staff.',
          );
        }
        setServerProfileAllowed(false);
        setServerProfileKnowledge(prepared.knowledge);
        return;
      }
      setServerProfileAllowed(true);
      setServerProfileKnowledge('known');

      const result = await optInStudentAiIndividual(STUDENT_AI_INDIVIDUAL_TERMS_VERSION);
      if (!result.success) {
        if (result.code === 'STUDENT_PROFILE_REQUIRED') {
          showError(
            'O servidor recusou a adesão após sincronizar o perfil. Aplique a migration 061 no Supabase ou confirme seu vínculo com a academia.',
          );
        } else {
          showError('Não foi possível registrar sua adesão. Tente novamente.');
        }
        return;
      }
      setServerProfileAllowed(true);
      setServerProfileKnowledge('known');
      setConsentKnowledge('known');
      setConsentOptedIn(true);
      setConsentTermsVersion(STUDENT_AI_INDIVIDUAL_TERMS_VERSION);
      showSuccess('Adesão registrada. Agora você pode cadastrar sua chave Gemini.');
      if (user?.id) await refreshChatEligibility(user.id);
    } finally {
      setSaving(false);
    }
  };

  const handleRetryCredentialRevoke = async () => {
    setSaving(true);
    try {
      const result = await revokeByokCredentialOnly();
      if (result.success) {
        setStatus({ configured: false });
        showSuccess('Chave removida no servidor.');
        if (user?.id) await refreshChatEligibility(user.id);
      } else {
        showError('Não foi possível remover a chave. Tente novamente.');
      }
    } finally {
      setSaving(false);
    }
  };

  const handleSave = async () => {
    if (!studentEligible) {
      showError('A IA opcional está disponível apenas para alunos.');
      return;
    }
    if (consentKnowledge === 'unknown') {
      showError('Não foi possível verificar sua adesão. Atualize a página e tente novamente.');
      return;
    }
    if (!consentOptedIn) {
      showError('Confirme a adesão antes de salvar a chave.');
      return;
    }
    if (!apiKeyInput.trim()) {
      showError('Informe sua chave da API Gemini.');
      return;
    }
    setSaving(true);
    try {
      const next = await validateAndSaveByokCredential(apiKeyInput.trim(), defaultModel);
      setStatus(next);
      setApiKeyInput('');
      showSuccess('Chave salva com segurança no servidor. Faça o teste de conexão na etapa 3.');
      if (user?.id) await refreshChatEligibility(user.id);
    } catch (e) {
      if (e instanceof ByokError) {
        showError(e.message);
      } else {
        showError(
          'Não foi possível salvar. Verifique a chave e se as migrations e Edge Functions estão publicadas no ambiente.',
        );
      }
    } finally {
      setSaving(false);
    }
  };

  const handleCancelKeyEntry = () => {
    setApiKeyInput('');
  };

  const handleRevoke = async () => {
    setSaving(true);
    try {
      const result = await disableStudentAiIndividualFully();
      setConsentKnowledge('known');
      setConsentOptedIn(false);
      setConsentTermsVersion(null);
      setOptInIntent(false);
      if (result.consentRevoked && !result.credentialError) {
        setStatus({ configured: false });
      } else if (result.credentialRevoked) {
        setStatus({ configured: false });
      }
      setApiKeyInput('');
      if (result.consentRevoked) {
        showSuccess('IA desativada. Novas chamadas à IA estão bloqueadas.');
      }
      if (result.credentialError) {
        showWarning(
          'O consentimento foi revogado, mas a remoção da chave no servidor falhou. Tente revogar novamente.',
        );
      }
      if (user?.id) await refreshChatEligibility(user.id);
    } catch {
      showError('Falha ao desativar a IA.');
    } finally {
      setSaving(false);
    }
  };

  const handleDisableAiOnly = async () => {
    setSaving(true);
    try {
      const result = await optOutStudentAiIndividual();
      if (!result.success) {
        showError('Não foi possível desativar a adesão.');
        return;
      }
      setConsentKnowledge('known');
      setConsentOptedIn(false);
      setOptInIntent(false);
      showSuccess(
        'Adesão à IA revogada. Novas chamadas à IA estão bloqueadas. Treinos e histórico não são afetados.',
      );
      if (user?.id) await refreshChatEligibility(user.id);
    } finally {
      setSaving(false);
    }
  };

  if (!studentEligible) {
    const needsTeardown =
      consentKnowledge === 'unknown' || consentOptedIn || status.configured;
    return (
      <div className="max-w-2xl mx-auto space-y-6">
        <Alert type="info" title="IA opcional">
          A IA opcional não está disponível para o seu perfil atual. Treinos e evolução continuam
          normais. Se você já aderiu antes como aluno, pode encerrar a adesão e remover sua chave
          abaixo.
        </Alert>
        {consentKnowledge === 'unknown' && (
          <Alert type="error" title="Verificação pendente">
            Não foi possível verificar o estado da adesão no servidor. Os botões de encerramento usam
            apenas o backend autenticado; confirme o resultado após a operação.
            <Button
              type="button"
              variant="secondary"
              className="mt-2"
              onClick={() => user?.id && void loadStatus(user.id)}
            >
              Tentar novamente
            </Button>
          </Alert>
        )}
        {needsTeardown ? (
          <Card>
            <div className="p-6 space-y-4">
              <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
                Encerrar IA opcional
              </h2>
              {loading ? (
                <p className="text-sm text-slate-500">Carregando…</p>
              ) : (
                <ul className="text-sm text-slate-700 dark:text-slate-300 space-y-1">
                  <li>
                    <strong>Adesão (servidor):</strong>{' '}
                    {consentKnowledge === 'unknown'
                      ? 'Indisponível — verifique novamente'
                      : consentOptedIn
                        ? 'Ativa'
                        : 'Desativada'}
                  </li>
                  <li>
                    <strong>Chave configurada:</strong> {status.configured ? 'Sim' : 'Não'}
                  </li>
                </ul>
              )}
              <div className="flex flex-wrap gap-3">
                <Button type="button" onClick={handleRevoke} disabled={saving}>
                  Desativar adesão e revogar chave
                </Button>
                {status.configured && consentKnowledge === 'known' && !consentOptedIn && (
                  <Button
                    type="button"
                    variant="secondary"
                    onClick={handleRetryCredentialRevoke}
                    disabled={saving}
                  >
                    Remover chave (adesão já desativada)
                  </Button>
                )}
              </div>
            </div>
          </Card>
        ) : null}
        <Button type="button" variant="secondary" onClick={() => navigate('/configuracoes')}>
          Voltar
        </Button>
      </div>
    );
  }

  const serverBlocksConsent =
    serverProfileKnowledge === 'known' && serverProfileAllowed === false;

  return (
    <div className="space-y-4">
      <div className="max-w-2xl mx-auto flex justify-end">
        <Button type="button" variant="secondary" onClick={() => navigate('/configuracoes')}>
          Voltar às configurações
        </Button>
      </div>
      {serverBlocksConsent && (
        <div className="max-w-2xl mx-auto">
          <Alert type="error" title="Perfil não confirmado no servidor">
            O app mostra Minha IA, mas o banco ainda pode recusar a adesão até o perfil de aluno estar
            sincronizado. Peça à academia para confirmar seu vínculo ou aplique no Supabase a migration{' '}
            <code>061_ia_byok_profile_gate_b2c_and_self_sync.sql</code> (após 050, 051 e ideally 060). Marque
            a caixa de termos e use <strong>Confirmar adesão</strong> — isso é independente de colar a
            chave.
            <Button
              type="button"
              variant="secondary"
              className="mt-2"
              onClick={() => user?.id && void loadStatus(user.id)}
            >
              Verificar novamente
            </Button>
          </Alert>
        </div>
      )}
      <CoachByokActivationWizard
        loading={loading}
        saving={saving}
        status={status}
        consentKnowledge={consentKnowledge}
        consentOptedIn={consentOptedIn}
        consentTermsVersion={consentTermsVersion}
        optInIntent={optInIntent}
        setOptInIntent={setOptInIntent}
        apiKeyInput={apiKeyInput}
        setApiKeyInput={setApiKeyInput}
        defaultModel={defaultModel}
        setDefaultModel={setDefaultModel}
        chatEligibilityAllowed={chatEligibilityAllowed}
        chatEligibilityMessage={chatEligibilityMessage}
        ownerUserId={user?.id ?? null}
        onConfirmConsent={handleConfirmConsent}
        onSaveKey={handleSave}
        onCancelKeyEntry={handleCancelKeyEntry}
        onDisableAiOnly={handleDisableAiOnly}
        onRevoke={handleRevoke}
        onRetryCredentialRevoke={handleRetryCredentialRevoke}
        onRefresh={() => user?.id && void loadStatus(user.id)}
        profileGateBlocked={serverBlocksConsent}
      />
    </div>
  );
};

export default AiCredentialsPage;