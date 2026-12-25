/**
 * Wizard — Ativar meu Coach Virtual (BYOK Gemini).
 */

import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Card } from '../ui/Card';
import { Button } from '../ui/Button';
import { Alert } from '../ui/Alert';
import type { ByokCredentialStatus } from '../../services/byokCredentialService';
import type { StudentAiConsentKnowledge } from '../../services/studentAiConsentService';
import { maskCredentialHint } from '../../utils/byokRedact';
import { STUDENT_AI_INDIVIDUAL_TERMS_VERSION } from '../../services/studentAiConsentConstants';
import {
  buildByokCredentialFingerprint,
  connectionTestUserMessage,
  isConnectionTestValidForCredential,
  resolveWizardStepAfterDeepLink,
  resolveWizardStepDefault,
  testByokConnectionViaPolicy,
  type ConnectionTestStatus,
  type CoachByokWizardStep,
} from '../../services/coachByokActivationService';

const MODEL_OPTIONS = [
  { value: 'gemini-1.5-flash', label: 'Gemini 1.5 Flash (recomendado)' },
  { value: 'gemini-2.0-flash', label: 'Gemini 2.0 Flash' },
  { value: 'gemini-flash-lite-latest', label: 'Flash Lite (chatbot)' },
];

const AI_STUDIO_URL = 'https://aistudio.google.com/apikey';

export type CoachByokActivationWizardProps = {
  loading: boolean;
  saving: boolean;
  status: ByokCredentialStatus;
  consentKnowledge: StudentAiConsentKnowledge;
  consentOptedIn: boolean;
  consentTermsVersion: string | null;
  optInIntent: boolean;
  setOptInIntent: (value: boolean) => void;
  apiKeyInput: string;
  setApiKeyInput: (value: string) => void;
  defaultModel: string;
  setDefaultModel: (value: string) => void;
  chatEligibilityAllowed: boolean;
  chatEligibilityMessage?: string;
  /** Troca de usuário — zera estado local do wizard (B1). */
  ownerUserId?: string | null;
  /** Servidor negou perfil (gate SQL) — bloqueia adesão até sync/migration. */
  profileGateBlocked?: boolean;
  onConfirmConsent: () => Promise<void> | void;
  onSaveKey: () => Promise<void> | void;
  onCancelKeyEntry: () => void;
  onDisableAiOnly: () => Promise<void> | void;
  onRevoke: () => Promise<void> | void;
  onRetryCredentialRevoke: () => Promise<void> | void;
  onRefresh: () => void;
};

export const CoachByokActivationWizard: React.FC<CoachByokActivationWizardProps> = (props) => {
  const {
    loading,
    saving,
    status,
    consentKnowledge,
    consentOptedIn,
    consentTermsVersion,
    optInIntent,
    setOptInIntent,
    apiKeyInput,
    setApiKeyInput,
    defaultModel,
    setDefaultModel,
    chatEligibilityAllowed,
    chatEligibilityMessage,
    ownerUserId,
    profileGateBlocked = false,
    onConfirmConsent,
    onSaveKey,
    onCancelKeyEntry,
    onDisableAiOnly,
    onRevoke,
    onRetryCredentialRevoke,
    onRefresh,
  } = props;

  const [showApiKey, setShowApiKey] = useState(false);
  const [step, setStep] = useState<CoachByokWizardStep>(1);
  const [connectionTestStatus, setConnectionTestStatus] = useState<
    'idle' | 'testing' | ConnectionTestStatus
  >('idle');
  const [connectionTestMessage, setConnectionTestMessage] = useState<string | null>(null);
  const [testedCredentialFingerprint, setTestedCredentialFingerprint] = useState<string | null>(
    null,
  );

  const testInFlightRef = useRef(false);
  const mountedRef = useRef(true);
  const deepLinkAppliedRef = useRef(false);
  const lastOwnerUserIdRef = useRef<string | null | undefined>(ownerUserId);

  const credentialFingerprint = useMemo(
    () => buildByokCredentialFingerprint(status),
    [
      status.configured,
      status.credential_hint,
      status.last_validated_at,
      status.updated_at,
      status.default_model,
      status.provider,
    ],
  );

  const connectionValidated = isConnectionTestValidForCredential(
    connectionTestStatus,
    testedCredentialFingerprint,
    credentialFingerprint,
  );

  const resetConnectionTestState = useCallback(() => {
    setTestedCredentialFingerprint(null);
    setConnectionTestStatus('idle');
    setConnectionTestMessage(null);
  }, []);

  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
    };
  }, []);

  useEffect(() => {
    if (lastOwnerUserIdRef.current === ownerUserId) return;
    lastOwnerUserIdRef.current = ownerUserId;
    resetConnectionTestState();
    setShowApiKey(false);
    deepLinkAppliedRef.current = false;
    testInFlightRef.current = false;
  }, [ownerUserId, resetConnectionTestState]);

  useEffect(() => {
    if (
      testedCredentialFingerprint &&
      testedCredentialFingerprint !== credentialFingerprint
    ) {
      resetConnectionTestState();
    }
  }, [credentialFingerprint, testedCredentialFingerprint, resetConnectionTestState]);

  useEffect(() => {
    if (!consentOptedIn) {
      resetConnectionTestState();
    }
  }, [consentOptedIn, resetConnectionTestState]);

  useEffect(() => {
    if (!status.configured) {
      resetConnectionTestState();
    }
  }, [status.configured, resetConnectionTestState]);

  useEffect(() => {
    if (loading) return;

    const hash = typeof window !== 'undefined' ? window.location.hash : '';
    const wantsDeepLink = hash.includes('wizard=1') || hash.includes('ativar');

    if (wantsDeepLink) {
      if (!deepLinkAppliedRef.current) {
        const deepStep = resolveWizardStepAfterDeepLink(
          loading,
          consentOptedIn,
          status.configured,
        );
        if (deepStep != null) {
          setStep(deepStep);
          deepLinkAppliedRef.current = true;
        }
      }
      return;
    }

    setStep(resolveWizardStepDefault(consentOptedIn, status.configured));
  }, [loading, consentOptedIn, status.configured]);

  const keyFieldsEditable = !loading && consentKnowledge !== 'unknown';

  const runConnectionTest = async () => {
    if (testInFlightRef.current) return;
    if (!status.configured) {
      setConnectionTestStatus('configuration');
      setConnectionTestMessage(
        'Salve sua chave na etapa anterior antes de testar a conexão.',
      );
      return;
    }
    testInFlightRef.current = true;
    setConnectionTestStatus('testing');
    setConnectionTestMessage(null);
    setTestedCredentialFingerprint(null);
    const model = status.default_model ?? defaultModel;
    const fingerprintAtStart = credentialFingerprint;
    try {
      const result = await testByokConnectionViaPolicy(model);
      if (!mountedRef.current) return;
      if (fingerprintAtStart !== buildByokCredentialFingerprint(status)) {
        resetConnectionTestState();
        return;
      }
      if (result.ok) {
        setConnectionTestStatus('success');
        setTestedCredentialFingerprint(fingerprintAtStart);
        setConnectionTestMessage(connectionTestUserMessage('success'));
      } else {
        setConnectionTestStatus(result.status);
        setConnectionTestMessage(result.message);
      }
    } finally {
      testInFlightRef.current = false;
    }
  };

  const stepTitle = (n: CoachByokWizardStep, label: string) => {
    const active = step === n;
    const done =
      (n === 1 && consentOptedIn) ||
      (n === 2 && status.configured) ||
      (n === 3 && connectionValidated);
    return (
      <button
        type="button"
        onClick={() => setStep(n)}
        className={`flex-1 min-w-[5rem] rounded-lg border px-2 py-2 text-xs sm:text-sm font-medium transition ${
          active
            ? 'border-emerald-500 bg-emerald-50 text-emerald-900 dark:bg-emerald-950/40 dark:text-emerald-100'
            : done
              ? 'border-slate-300 text-slate-700 dark:border-slate-600 dark:text-slate-300'
              : 'border-slate-200 text-slate-500 dark:border-slate-700'
        }`}
      >
        <span className="block font-bold">{n}</span>
        {label}
      </button>
    );
  };

  return (
    <div id="ativar-coach" className="max-w-2xl mx-auto space-y-6 scroll-mt-4">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">Ativar meu Coach Virtual</h1>
        <p className="text-sm text-slate-500 mt-1">Minha IA (opcional)</p>
      </div>

      <Alert type="info" title="Coach opcional">
        O Coach Virtual pode ajudar com dúvidas de treino, exercícios e recuperação. Não é
        obrigatório: treinos, histórico e evolução funcionam normalmente sem IA. Se ativar, você usa
        sua própria chave do Google Gemini; limites e eventuais custos dependem da sua conta Google.
        A academia e o FitCoach não pagam esse consumo nesta modalidade.
      </Alert>

      <div className="flex flex-wrap gap-2">
        {stepTitle(1, 'Obter chave')}
        {stepTitle(2, 'Configurar')}
        {stepTitle(3, 'Testar')}
      </div>

      {consentKnowledge === 'unknown' && (
        <Alert type="error" title="Servidor indisponível">
          Não foi possível verificar sua adesão no servidor. Cadastro e teste ficam bloqueados até a
          consulta voltar.
          <Button type="button" variant="secondary" className="mt-2" onClick={onRefresh}>
            Tentar novamente
          </Button>
        </Alert>
      )}

      {step === 1 && (
        <Card>
          <div className="p-6 space-y-4">
            <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
              Etapa 1 — Obter minha chave
            </h2>
            <ol className="list-decimal list-inside text-sm text-slate-700 dark:text-slate-300 space-y-2">
              <li>Entre com sua conta Google.</li>
              <li>
                Abra o{' '}
                <a
                  href={AI_STUDIO_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-primary-600 underline font-medium"
                >
                  Google AI Studio — API keys
                </a>
                .
              </li>
              <li>Crie ou copie uma chave de API.</li>
              <li>Volte aqui na etapa 2 para colar a chave com segurança.</li>
            </ol>
            <p className="text-xs text-slate-500">
              Guarde a chave como uma senha. Não compartilhe com a academia ou com outros alunos.
            </p>
            <Button type="button" onClick={() => setStep(2)} disabled={saving}>
              Já tenho minha chave — continuar
            </Button>
          </div>
        </Card>
      )}

      {step === 2 && (
        <Card>
          <div className="p-6 space-y-4">
            <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
              Etapa 2 — Configurar minha chave e adesão
            </h2>

            <div className="rounded-lg border border-slate-200 dark:border-slate-700 p-4 space-y-3">
              <h3 className="text-sm font-semibold text-slate-800 dark:text-slate-200">
                Adesão (obrigatória)
              </h3>
              <p className="text-xs text-slate-500">
                Versão técnica: <code>{STUDENT_AI_INDIVIDUAL_TERMS_VERSION}</code>
                {consentTermsVersion && consentOptedIn
                  ? ` (registrada: ${consentTermsVersion})`
                  : ' — textos informativos provisórios, sem aprovação jurídica definitiva.'}
              </p>
              <label
                className={`flex items-start gap-3 text-sm text-slate-700 dark:text-slate-300 rounded-lg border-2 p-3 cursor-pointer transition ${
                  consentOptedIn
                    ? 'border-emerald-300 dark:border-emerald-800'
                    : optInIntent
                      ? 'border-emerald-500 bg-emerald-50/50 dark:bg-emerald-950/20'
                      : 'border-primary-400 dark:border-primary-600 bg-primary-50/40 dark:bg-primary-950/20'
                }`}
              >
                <input
                  type="checkbox"
                  className="mt-1 h-4 w-4 shrink-0"
                  checked={optInIntent}
                  onChange={(e) => setOptInIntent(e.target.checked)}
                  disabled={consentOptedIn}
                />
                <span>
                  Entendo que uso minha chave Google, que o consumo segue as condições do Google, que
                  a ativação é opcional e que posso desativar depois.
                </span>
              </label>
              {!consentOptedIn ? (
                <div className="space-y-2">
                  <Button
                    type="button"
                    onClick={() => void onConfirmConsent()}
                    disabled={saving || !optInIntent || consentKnowledge === 'unknown'}
                  >
                    Confirmar adesão
                  </Button>
                  {!optInIntent && (
                    <p className="text-xs text-slate-500">
                      Marque a caixa de termos acima para ativar este botão. Colar a chave da API não
                      substitui a adesão — primeiro confirme aqui, depois use{' '}
                      <strong>Salvar chave</strong>.
                    </p>
                  )}
                  {optInIntent && consentKnowledge === 'unknown' && (
                    <p className="text-xs text-amber-800 dark:text-amber-200">
                      Aguardando resposta do servidor sobre adesão. Use{' '}
                      <button
                        type="button"
                        className="underline font-medium"
                        onClick={onRefresh}
                      >
                        Tentar novamente
                      </button>
                      .
                    </p>
                  )}
                  {optInIntent && profileGateBlocked && consentKnowledge !== 'unknown' && (
                    <p className="text-xs text-amber-800 dark:text-amber-200">
                      Você pode clicar em Confirmar adesão; se o servidor recusar o perfil, siga o
                      aviso no topo da página (migration 060 ou vínculo com a academia).
                    </p>
                  )}
                </div>
              ) : (
                <p className="text-xs text-emerald-600 dark:text-emerald-400">Adesão ativa no servidor.</p>
              )}
              <Button
                type="button"
                variant="secondary"
                onClick={() => void onDisableAiOnly()}
                disabled={saving || !consentOptedIn}
              >
                Revogar adesão (treinos não são afetados)
              </Button>
            </div>

            <div className="space-y-3">
              {!consentOptedIn && consentKnowledge === 'known' && (
                <p className="text-xs text-amber-800 dark:text-amber-200 rounded-md border border-amber-200 dark:border-amber-800 bg-amber-50 dark:bg-amber-950/30 px-3 py-2">
                  Você pode colar a chave abaixo enquanto confirma a adesão. O botão{' '}
                  <strong>Salvar chave</strong> só é liberado depois de{' '}
                  <strong>Confirmar adesão</strong>.
                </p>
              )}
              <p className="text-sm text-slate-500">
                {status.configured
                  ? 'Para substituir, cole a nova chave abaixo. A chave completa nunca é exibida após salvar.'
                  : 'Cole a chave criada no Google AI Studio (formato AIza ou AQ.). Use Copiar chave na tela da chave — a lista mascarada pode estar incompleta.'}
              </p>
              {status.configured && (
                <p className="text-sm text-slate-700 dark:text-slate-300">
                  Chave atual: <strong>{maskCredentialHint(status.credential_hint ?? null)}</strong>
                </p>
              )}
              <label className="block text-sm font-medium text-slate-700 dark:text-slate-300">
                Chave da API Gemini
                <div className="mt-1 flex gap-2">
                  <input
                    type={showApiKey ? 'text' : 'password'}
                    autoComplete="off"
                    className="flex-1 rounded-lg border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-900 px-3 py-2 text-sm"
                    value={apiKeyInput}
                    onChange={(e) => setApiKeyInput(e.target.value)}
                    placeholder="AIza… ou AQ.… (Copiar chave no AI Studio)"
                    disabled={!keyFieldsEditable}
                  />
                  <Button
                    type="button"
                    variant="secondary"
                    onClick={() => setShowApiKey((v) => !v)}
                    disabled={!keyFieldsEditable}
                    aria-pressed={showApiKey}
                  >
                    {showApiKey ? 'Ocultar' : 'Mostrar'}
                  </Button>
                </div>
              </label>
              <label className="block text-sm font-medium text-slate-700 dark:text-slate-300">
                Modelo padrão
                <select
                  className="mt-1 w-full rounded-lg border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-900 px-3 py-2 text-sm"
                  value={defaultModel}
                  onChange={(e) => setDefaultModel(e.target.value)}
                  disabled={!keyFieldsEditable}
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
                  onClick={() => void onSaveKey()}
                  disabled={
                    saving || !consentOptedIn || consentKnowledge === 'unknown' || !apiKeyInput.trim()
                  }
                >
                  {status.configured ? 'Salvar nova chave' : 'Salvar chave'}
                </Button>
                <Button
                  type="button"
                  variant="secondary"
                  onClick={onCancelKeyEntry}
                  disabled={saving || !apiKeyInput}
                >
                  Cancelar
                </Button>
              </div>
            </div>

            {status.configured && (
              <Button type="button" variant="secondary" onClick={() => setStep(3)}>
                Ir para teste de conexão
              </Button>
            )}
          </div>
        </Card>
      )}

      {step === 3 && (
        <Card>
          <div className="p-6 space-y-4">
            <h2 className="text-lg font-semibold text-slate-900 dark:text-white">
              Etapa 3 — Testar minha conexão
            </h2>
            <p className="text-sm text-slate-600 dark:text-slate-400">
              Enviamos uma pergunta mínima ao Gemini usando sua chave <strong>no servidor</strong>. O
              teste conta no <strong>limite de requisições desta aplicação</strong>; o Google pode
              aplicar <strong>limites ou cobranças</strong> conforme sua conta — isso não é controlado
              pelo FitCoach.
            </p>
            {!status.configured && (
              <Alert type="error" title="Chave pendente">
                Cadastre a chave na etapa 2 antes de testar.
              </Alert>
            )}
            <Button
              type="button"
              onClick={() => void runConnectionTest()}
              disabled={saving || loading || connectionTestStatus === 'testing' || !status.configured}
            >
              {connectionTestStatus === 'testing' ? 'Testando conexão…' : 'Testar conexão'}
            </Button>
            {connectionTestMessage && connectionTestStatus !== 'idle' && (
              <Alert
                type={
                  connectionTestStatus === 'success'
                    ? 'success'
                    : connectionTestStatus === 'testing'
                      ? 'info'
                      : 'error'
                }
                title={
                  connectionTestStatus === 'success'
                    ? 'Conexão validada'
                    : connectionTestStatus === 'testing'
                      ? 'Aguarde'
                      : 'Teste não concluído'
                }
              >
                {connectionTestMessage}
              </Alert>
            )}
          </div>
        </Card>
      )}

      <Card>
        <div className="p-6 space-y-3 text-sm">
          <h2 className="text-lg font-semibold text-slate-900 dark:text-white">Resumo</h2>
          <ul className="space-y-1 text-slate-700 dark:text-slate-300">
            <li>
              <strong>1. Credencial no servidor:</strong>{' '}
              {status.configured ? 'Sim' : 'Não'}
            </li>
            <li>
              <strong>2. Conexão Gemini testada nesta sessão:</strong>{' '}
              {connectionValidated
                ? 'Sim'
                : connectionTestStatus === 'testing'
                  ? 'Em andamento…'
                  : 'Não / pendente'}
            </li>
            <li>
              <strong>3. Consentimento vigente:</strong>{' '}
              {consentKnowledge === 'unknown'
                ? 'Não verificado'
                : consentOptedIn
                  ? 'Sim'
                  : 'Não'}
            </li>
            <li>
              <strong>4. Autorizado a usar o chat do Coach:</strong>{' '}
              {chatEligibilityAllowed ? (
                <span className="text-emerald-600 dark:text-emerald-400">Sim</span>
              ) : (
                <span className="text-amber-700 dark:text-amber-400">
                  Não{chatEligibilityMessage ? ` — ${chatEligibilityMessage}` : ''}
                </span>
              )}
            </li>
          </ul>
          <p className="text-xs text-slate-500">
            Validar a conexão <strong>não substitui</strong> a autorização do chat. São etapas
            distintas.
          </p>
          {chatEligibilityAllowed && status.configured && (
            <p className="text-sm text-emerald-700 dark:text-emerald-300">
              Coach configurado. Use o ícone verde do Coach no canto inferior da tela para conversar
              (texto). Voz ao vivo Gemini não está disponível no BYOK nesta versão.
            </p>
          )}
        </div>
      </Card>

      <Card>
        <div className="p-6 space-y-3 text-sm text-slate-600 dark:text-slate-400">
          <p>
            <strong>Gemini Live / voz BYOK:</strong> indisponível. O chat por texto usa sua chave
            apenas via proxy autenticado.
          </p>
          <div className="flex flex-wrap gap-3">
            {(status.configured || consentOptedIn) && (
              <Button type="button" variant="secondary" onClick={() => void onRevoke()} disabled={saving}>
                Desativar IA e revogar chave
              </Button>
            )}
            {status.configured && consentKnowledge === 'known' && !consentOptedIn && (
              <Button
                type="button"
                variant="secondary"
                onClick={() => void onRetryCredentialRevoke()}
                disabled={saving}
              >
                Remover chave (adesão já revogada)
              </Button>
            )}
          </div>
        </div>
      </Card>
    </div>
  );
};