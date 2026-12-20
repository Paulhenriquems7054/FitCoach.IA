/**
 * Testes de UI — wizard BYOK (hardening Prompt 3).
 */

import React, { useState } from 'react';
import { render, screen, fireEvent, waitFor, act } from '@testing-library/react';
import '@testing-library/jest-dom';
import { describe, it, expect, jest, beforeEach } from '@jest/globals';
import { CoachByokActivationWizard } from '../CoachByokActivationWizard';
import type { ByokCredentialStatus } from '../../../services/byokCredentialService';

const mockTestConnection = jest.fn();

jest.mock('../../../services/coachByokActivationService', () => {
  const actual = jest.requireActual('../../../services/coachByokActivationService') as Record<
    string,
    unknown
  >;
  return {
    ...actual,
    testByokConnectionViaPolicy: (...args: unknown[]) => mockTestConnection(...args),
  };
});

const baseStatus: ByokCredentialStatus = {
  configured: true,
  credential_hint: '1234',
  updated_at: '2026-01-01T00:00:00Z',
  default_model: 'gemini-1.5-flash',
};

function renderWizard(overrides: Partial<React.ComponentProps<typeof CoachByokActivationWizard>> = {}) {
  const props: React.ComponentProps<typeof CoachByokActivationWizard> = {
    loading: false,
    saving: false,
    status: baseStatus,
    consentKnowledge: 'known',
    consentOptedIn: true,
    consentTermsVersion: 'v1',
    optInIntent: true,
    setOptInIntent: jest.fn(),
    apiKeyInput: '',
    setApiKeyInput: jest.fn(),
    defaultModel: 'gemini-1.5-flash',
    setDefaultModel: jest.fn(),
    chatEligibilityAllowed: false,
    ownerUserId: 'user-a',
    onConfirmConsent: jest.fn(),
    onSaveKey: jest.fn(),
    onCancelKeyEntry: jest.fn(),
    onDisableAiOnly: jest.fn(),
    onRevoke: jest.fn(),
    onRetryCredentialRevoke: jest.fn(),
    onRefresh: jest.fn(),
    ...overrides,
  };
  return render(<CoachByokActivationWizard {...props} />);
}

describe('CoachByokActivationWizard — hardening', () => {
  beforeEach(() => {
    mockTestConnection.mockReset();
    window.location.hash = '#/minha-ia';
  });

  it('habilita campo da chave na etapa 2 sem adesão confirmada no servidor', () => {
    const Harness = () => {
      const [optInIntent, setOptInIntent] = useState(false);
      return (
        <CoachByokActivationWizard
          loading={false}
          saving={false}
          status={{ configured: false }}
          consentKnowledge="known"
          consentOptedIn={false}
          consentTermsVersion={null}
          optInIntent={optInIntent}
          setOptInIntent={setOptInIntent}
          apiKeyInput=""
          setApiKeyInput={jest.fn()}
          defaultModel="gemini-1.5-flash"
          setDefaultModel={jest.fn()}
          chatEligibilityAllowed={false}
          ownerUserId="user-a"
          onConfirmConsent={jest.fn()}
          onSaveKey={jest.fn()}
          onCancelKeyEntry={jest.fn()}
          onDisableAiOnly={jest.fn()}
          onRevoke={jest.fn()}
          onRetryCredentialRevoke={jest.fn()}
          onRefresh={jest.fn()}
        />
      );
    };
    render(<Harness />);
    fireEvent.click(screen.getByRole('button', { name: /já tenho minha chave/i }));
    expect(screen.getByPlaceholderText(/cole sua chave aqui/i)).not.toBeDisabled();
    expect(screen.getByRole('button', { name: /salvar chave/i })).toBeDisabled();
    expect(screen.getByRole('button', { name: /confirmar adesão/i })).toBeDisabled();
    fireEvent.click(screen.getByRole('checkbox'));
    expect(screen.getByRole('button', { name: /confirmar adesão/i })).not.toBeDisabled();
  });

  it('substituição de credencial invalida teste exibido no resumo', async () => {
    mockTestConnection.mockResolvedValue({ ok: true });
    const { rerender } = renderWizard();
    fireEvent.click(screen.getByRole('button', { name: /testar conexão/i }));
    await waitFor(() => {
      expect(screen.getByText(/Conexão Gemini testada nesta sessão/i).parentElement).toHaveTextContent(
        /Sim/,
      );
    });

    rerender(
      <CoachByokActivationWizard
        loading={false}
        saving={false}
        status={{
          ...baseStatus,
          credential_hint: '9999',
          updated_at: '2026-01-02T00:00:00Z',
        }}
        consentKnowledge="known"
        consentOptedIn
        consentTermsVersion="v1"
        optInIntent
        setOptInIntent={jest.fn()}
        apiKeyInput=""
        setApiKeyInput={jest.fn()}
        defaultModel="gemini-1.5-flash"
        setDefaultModel={jest.fn()}
        chatEligibilityAllowed={false}
        ownerUserId="user-a"
        onConfirmConsent={jest.fn()}
        onSaveKey={jest.fn()}
        onCancelKeyEntry={jest.fn()}
        onDisableAiOnly={jest.fn()}
        onRevoke={jest.fn()}
        onRetryCredentialRevoke={jest.fn()}
        onRefresh={jest.fn()}
      />,
    );

    await waitFor(() => {
      const row = screen.getByText(/Conexão Gemini testada nesta sessão/i).parentElement;
      expect(row).toHaveTextContent(/Não|pendente/i);
    });
  });

  it('opt-out invalida estado de teste', async () => {
    mockTestConnection.mockResolvedValue({ ok: true });
    const { rerender } = renderWizard();
    fireEvent.click(screen.getByRole('button', { name: /testar conexão/i }));
    await waitFor(() => {
      expect(mockTestConnection).toHaveBeenCalled();
    });

    rerender(
      <CoachByokActivationWizard
        loading={false}
        saving={false}
        status={baseStatus}
        consentKnowledge="known"
        consentOptedIn={false}
        consentTermsVersion="v1"
        optInIntent={false}
        setOptInIntent={jest.fn()}
        apiKeyInput=""
        setApiKeyInput={jest.fn()}
        defaultModel="gemini-1.5-flash"
        setDefaultModel={jest.fn()}
        chatEligibilityAllowed={false}
        ownerUserId="user-a"
        onConfirmConsent={jest.fn()}
        onSaveKey={jest.fn()}
        onCancelKeyEntry={jest.fn()}
        onDisableAiOnly={jest.fn()}
        onRevoke={jest.fn()}
        onRetryCredentialRevoke={jest.fn()}
        onRefresh={jest.fn()}
      />,
    );

    const row = screen.getByText(/Conexão Gemini testada nesta sessão/i).parentElement;
    expect(row).toHaveTextContent(/Não|pendente/i);
  });

  it('duplo clique dispara uma única chamada de teste', async () => {
    let resolve!: (v: { ok: boolean }) => void;
    mockTestConnection.mockImplementation(
      () =>
        new Promise((r) => {
          resolve = r;
        }),
    );
    renderWizard();
    const btn = screen.getByRole('button', { name: /testar conexão/i });
    fireEvent.click(btn);
    fireEvent.click(btn);
    expect(mockTestConnection).toHaveBeenCalledTimes(1);
    await act(async () => {
      resolve({ ok: true });
    });
  });

  it('deep-link wizard=1 com usuário configurado inicia na etapa de teste', () => {
    window.location.hash = '#/minha-ia?wizard=1';
    renderWizard({ loading: false, consentOptedIn: true, status: baseStatus });
    expect(screen.getByText(/Etapa 3 — Testar minha conexão/i)).toBeInTheDocument();
  });

  it('troca de ownerUserId zera resultado de teste', async () => {
    mockTestConnection.mockResolvedValue({ ok: true });
    const { rerender } = renderWizard({ ownerUserId: 'user-a' });
    fireEvent.click(screen.getByRole('button', { name: /testar conexão/i }));
    await waitFor(() => {
      expect(mockTestConnection).toHaveBeenCalled();
    });

    rerender(
      <CoachByokActivationWizard
        loading={false}
        saving={false}
        status={baseStatus}
        consentKnowledge="known"
        consentOptedIn
        consentTermsVersion="v1"
        optInIntent
        setOptInIntent={jest.fn()}
        apiKeyInput=""
        setApiKeyInput={jest.fn()}
        defaultModel="gemini-1.5-flash"
        setDefaultModel={jest.fn()}
        chatEligibilityAllowed={false}
        ownerUserId="user-b"
        onConfirmConsent={jest.fn()}
        onSaveKey={jest.fn()}
        onCancelKeyEntry={jest.fn()}
        onDisableAiOnly={jest.fn()}
        onRevoke={jest.fn()}
        onRetryCredentialRevoke={jest.fn()}
        onRefresh={jest.fn()}
      />,
    );

    const row = screen.getByText(/Conexão Gemini testada nesta sessão/i).parentElement;
    expect(row).toHaveTextContent(/Não|pendente/i);
  });
});