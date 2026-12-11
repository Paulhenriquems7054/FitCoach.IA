/**
 * Configuração BYOK — chave Gemini individual do aluno (Fase IA-A.1 / IA-A.2.4).
 */

import React, { useEffect, useState } from 'react';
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
import { maskCredentialHint } from '../utils/byokRedact';
import { BYOK_INVALID_KEY, ByokError } from '../services/byokErrors';
import { purgeLegacyApiKeysFromLocalStorage } from '../constants/apiConfig';
import { isEligibleStudentForIndividualAi } from '../services/studentAiProfile';
import {
  disableStudentAiIndividualFully,
  fetchStudentAiConsentStatus,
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

const MODEL_OPTIONS = [
  { value: 'gemini-1.5-flash', label: 'Gemini 1.5 Flash (recomendado)' },
  { value: 'gemini-2.0-flash', label: 'Gemini 2.0 Flash' },
  { value: 'gemini-flash-lite-latest', label: 'Flash Lite (chatbot)' },
];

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

  const platformDev = user?.id ? isPlatformDeveloperAuthorized(user.id) : false;
  const platformSa = user?.id ? isPlatformSuperAdminAuthorized(user.id) : false;
  const studentEligible = isEligibleStudentForIndividualAi(user, {
    platformDeveloper: platformDev,
    platformSuperAdmin: platformSa,
  });

  const loadStatus = async () => {
    setLoading(true);
    try {
      purgeLegacyApiKeysFromLocalStorage();
      const [s, consent] = await Promise.all([
        fetchByokCredentialStatus(),
        fetchStudentAiConsentStatus(),
      ]);
      setStatus(s);
      setConsentKnowledge(consent.knowledge);
      if (consent.knowledge === 'known') {
        setConsentOptedIn(Boolean(consent.opted_in));
        setConsentTermsVersion(consent.terms_version ?? null);
        setOptInIntent(Boolean(consent.opted_in));
      }
      if (s.default_model) setDefaultModel(s.default_model);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadStatus();
  }, []);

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
      const result = await optInStudentAiIndividual(STUDENT_AI_INDIVIDUAL_TERMS_VERSION);
      if (!result.success) {
        showError('Não foi possível registrar sua adesão. Tente novamente.');
        return;
      }
      setConsentKnowledge('known');
      setConsentOptedIn(true);
      setConsentTermsVersion(STUDENT_AI_INDIVIDUAL_TERMS_VERSION);
      showSuccess('Adesão registrada. Agora você pode cadastrar sua chave Gemini.');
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
      showSuccess(
        'Chave salva com validação estrutural. O uso na IA utiliza sua conta Google via proxy autenticado.',
      );
    } catch (e) {
      if (e instanceof ByokError && e.code === BYOK_INVALID_KEY) {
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
    } finally {
      setSaving(false);
    }
  };

  if (!studentEligible) {
    const needsTeardown =
      consentKnowledge === 'unknown' || consentOptedIn || status.configured;
    return (
      <div className="max-w-2xl mx-auto space-y-6">
        <Alert variant="info">
          A IA opcional não está disponível para o seu perfil atual. Treinos e evolução continuam
          normais. Se você já aderiu antes como aluno, pode encerrar a adesão e remover sua chave
          abaixo.
        </Alert>
        {consentKnowledge === 'unknown' && (
          <Alert variant="warning">
            Não foi possível verificar o estado da adesão no servidor. Os botões de encerramento
            usam apenas o backend autenticado; confirme o resultado após a operação.
            <Button type="button" variant="secondary" className="mt-2" onClick={() => loadStatus()}>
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

  return (
    <div className="max-w-2xl mx-auto space-y-6">
      <div className="flex items-center justify-between gap-3">
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">Minha IA (opcional)</h1>
        <Button type="button" variant="secondary" onClick={() => navigate('/configuracoes')}>
          Voltar
        </Button>
      </div>

      {consentKnowledge === 'unknown' && (
        <Alert variant="warning">
          Não foi possível verificar sua adesão no servidor. Cadastro de chave e uso de IA estão
          bloqueados até a consulta voltar.
          <Button type="button" variant="secondary" className="mt-2" onClick={() => loadStatus()}>
            Tentar novamente
          </Button>
        </Alert>
      )}

      <Alert variant="info">
        A IA <strong>não é obrigatória</strong> para treinos, histórico ou evolução. Se você optar
        por usar, cadastre sua chave <strong>pessoal</strong> do Google Gemini. O FitCoach.IA{' '}
        <strong>não garante</strong> uso gratuito: custos e limites dependem da{' '}
        <strong>sua conta Google</strong> e das políticas do Google. Academia e personal{' '}
        <strong>não</strong> fornecem nem pagam essa chave nem o consumo de IA.
      </Alert>

      <Card>
        <div className="p-6 space-y-4">
          <h2 className="text-lg font-semibold text-slate-900 dark:text-white">Adesão explícita</h2>
          <p className="text-xs text-slate-500">
            Versão dos termos técnicos registrada:{' '}
            <code>{STUDENT_AI_INDIVIDUAL_TERMS_VERSION}</code>
            {consentTermsVersion && consentOptedIn
              ? ` (ativa: ${consentTermsVersion})`
              : ' (conteúdo jurídico completo sujeito a aprovação formal)'}
          </p>
          <label className="flex items-start gap-2 text-sm text-slate-700 dark:text-slate-300">
            <input
              type="checkbox"
              className="mt-1"
              checked={optInIntent}
              onChange={(e) => setOptInIntent(e.target.checked)}
              disabled={consentOptedIn && loading === false}
            />
            <span>
              Li e aceito utilizar a IA opcional do FitCoach com minha própria chave Google Gemini,
              entendendo que sou responsável pela minha conta Google, pelos custos e pelas condições
              do provedor.
            </span>
          </label>
          {consentOptedIn ? (
            <p className="text-xs text-emerald-600 dark:text-emerald-400">
              Adesão ativa no servidor. Revogar a adesão bloqueia novas chamadas à IA imediatamente.
            </p>
          ) : (
            <Button
              type="button"
              onClick={handleConfirmConsent}
              disabled={saving || !optInIntent || consentKnowledge === 'unknown'}
            >
              Confirmar adesão
            </Button>
          )}
          <Button
            type="button"
            variant="secondary"
            onClick={handleDisableAiOnly}
            disabled={saving || !consentOptedIn}
          >
            Revogar adesão (manter treinos)
          </Button>
        </div>
      </Card>

      <Card>
        <div className="p-6 space-y-4">
          <h2 className="text-lg font-semibold text-slate-900 dark:text-white">Status BYOK</h2>
          {loading ? (
            <p className="text-sm text-slate-500">Carregando…</p>
          ) : (
            <ul className="text-sm text-slate-700 dark:text-slate-300 space-y-1">
              <li>
                <strong>Adesão:</strong>{' '}
                {consentKnowledge === 'unknown'
                  ? 'Não verificado'
                  : consentOptedIn
                    ? 'Ativa'
                    : 'Não confirmada'}
              </li>
              <li>
                <strong>Chave configurada:</strong> {status.configured ? 'Sim' : 'Não'}
              </li>
              {status.configured && (
                <>
                  <li>
                    <strong>Identificador:</strong>{' '}
                    {maskCredentialHint(status.credential_hint ?? null)}
                  </li>
                  <li>
                    <strong>Modelo padrão:</strong> {status.default_model ?? '—'}
                  </li>
                  <li>
                    <strong>Última validação:</strong>{' '}
                    {status.last_validated_at
                      ? new Date(status.last_validated_at).toLocaleString('pt-BR')
                      : '—'}
                  </li>
                </>
              )}
            </ul>
          )}
        </div>
      </Card>

      <Card>
        <div className="p-6 space-y-4">
          <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
            {status.configured ? 'Substituir chave' : 'Cadastrar chave'}
          </h2>
          <p className="text-sm text-slate-500">
            Crie uma chave na sua conta em{' '}
            <a
              href="https://aistudio.google.com/apikey"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary-600 underline"
            >
              Google AI Studio
            </a>
            . A validação nesta tela é estrutural; o Google pode cobrar conforme sua configuração de
            conta.
          </p>

          <label className="block text-sm font-medium text-slate-700 dark:text-slate-300">
            Chave da API Gemini
            <input
              type="password"
              autoComplete="off"
              className="mt-1 w-full rounded-lg border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-900 px-3 py-2 text-sm"
              value={apiKeyInput}
              onChange={(e) => setApiKeyInput(e.target.value)}
              placeholder="Cole sua chave aqui"
              disabled={!consentOptedIn}
            />
          </label>

          <label className="block text-sm font-medium text-slate-700 dark:text-slate-300">
            Modelo padrão
            <select
              className="mt-1 w-full rounded-lg border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-900 px-3 py-2 text-sm"
              value={defaultModel}
              onChange={(e) => setDefaultModel(e.target.value)}
              disabled={!consentOptedIn}
            >
              {MODEL_OPTIONS.map((m) => (
                <option key={m.value} value={m.value}>
                  {m.label}
                </option>
              ))}
            </select>
          </label>

          <div className="flex flex-wrap gap-3">
            <Button
              type="button"
              onClick={handleSave}
              disabled={saving || !consentOptedIn || consentKnowledge === 'unknown'}
            >
              Salvar chave
            </Button>
            {(status.configured || consentOptedIn) && (
              <Button type="button" variant="secondary" onClick={handleRevoke} disabled={saving}>
                Desativar IA e revogar chave
              </Button>
            )}
          </div>
        </div>
      </Card>

      <Card>
        <div className="p-6 text-sm text-slate-600 dark:text-slate-400 space-y-2">
          <p>
            <strong>Voz ao vivo (Gemini Live):</strong> indisponível nesta fase. Chat por texto e
            análises usam sua chave apenas via proxy autenticado (Edge).
          </p>
        </div>
      </Card>
    </div>
  );
};

export default AiCredentialsPage;