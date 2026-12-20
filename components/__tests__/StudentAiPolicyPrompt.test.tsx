import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';
import { describe, it, expect, jest, beforeEach } from '@jest/globals';
import { StudentAiPolicyPrompt } from '../StudentAiPolicyPrompt';
import { STUDENT_AI_NOT_STUDENT } from '../../services/studentAiPolicyErrors';

jest.mock('../../hooks/useRouter', () => ({
  useRouter: () => ({ navigate: jest.fn() }),
}));

describe('StudentAiPolicyPrompt — modal coach', () => {
  beforeEach(() => {
    window.location.hash = '#/home';
  });

  it('exibe blocos do modal STUDENT_AI_NOT_STUDENT', () => {
    render(
      <StudentAiPolicyPrompt
        code={STUDENT_AI_NOT_STUDENT}
        featureLabel="Coach de treino"
        variant="coachModal"
      />,
    );
    expect(screen.getByRole('heading', { name: /Ativar meu Coach Virtual/i })).toBeInTheDocument();
    expect(screen.getByText(/apenas para alunos/i)).toBeInTheDocument();
    expect(screen.getByText(/perfil pode ainda não estar reconhecido/i)).toBeInTheDocument();
    expect(screen.getByText(/Gemini Live/i)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /Ir para Minha IA/i })).toBeInTheDocument();
  });

  it('chama onDismiss ao ir para Minha IA', () => {
    const onDismiss = jest.fn();
    render(
      <StudentAiPolicyPrompt
        code={STUDENT_AI_NOT_STUDENT}
        variant="coachModal"
        featureLabel="Coach de treino"
        onDismiss={onDismiss}
      />,
    );
    fireEvent.click(screen.getByRole('button', { name: /Ir para Minha IA/i }));
    expect(window.location.hash).toBe('#/minha-ia?wizard=1');
    expect(onDismiss).toHaveBeenCalledTimes(1);
  });
});