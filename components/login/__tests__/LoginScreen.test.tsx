/**
 * FASE UX Login — testes do layout principal (sem auth/Supabase).
 */

import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';
import { describe, it, expect, jest, beforeEach } from '@jest/globals';
jest.mock('../../Logo', () => ({
  Logo: () => <div data-testid="login-logo">FitCoach.IA</div>,
}));

import { LoginScreen } from '../LoginScreen';

const baseProps = () => ({
  username: '',
  password: '',
  showPassword: false,
  isLoading: false,
  error: null as string | null,
  success: null as string | null,
  inviteError: null as string | null,
  themeToggleLabel: 'Escuro',
  themeToggleIcon: <span data-testid="theme-icon">🌙</span>,
  onUsernameChange: jest.fn(),
  onPasswordChange: jest.fn(),
  onToggleShowPassword: jest.fn(),
  onSubmitLogin: jest.fn((e: React.FormEvent) => e.preventDefault()),
  onForgotPassword: jest.fn(),
  onOpenSignup: jest.fn(),
  onToggleTheme: jest.fn(),
});

describe('LoginScreen', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('renderiza título, campos e botão Entrar', () => {
    render(<LoginScreen {...baseProps()} />);
    expect(screen.getByRole('heading', { name: /bem-vindo de volta/i })).toBeInTheDocument();
    expect(screen.getByText(/entre na sua conta para continuar/i)).toBeInTheDocument();
    expect(screen.getByTestId('login-username')).toBeInTheDocument();
    expect(screen.getByTestId('login-password')).toBeInTheDocument();
    expect(screen.getByTestId('login-submit')).toHaveTextContent('Entrar');
  });

  it('validação HTML5 exige campos no envio', () => {
    render(<LoginScreen {...baseProps()} />);
    const form = screen.getByTestId('login-submit').closest('form');
    expect(form).toBeTruthy();
    const username = screen.getByTestId('login-username') as HTMLInputElement;
    expect(username).toBeRequired();
    expect(screen.getByTestId('login-password')).toBeRequired();
  });

  it('dispara onSubmitLogin ao enviar formulário preenchido', () => {
    const props = baseProps();
    props.username = 'user@test.com';
    props.password = 'secret12';
    render(<LoginScreen {...props} />);
    fireEvent.click(screen.getByTestId('login-submit'));
    expect(props.onSubmitLogin).toHaveBeenCalled();
  });

  it('alterna visibilidade da senha', () => {
    const props = baseProps();
    render(<LoginScreen {...props} />);
    fireEvent.click(screen.getByTestId('login-toggle-password'));
    expect(props.onToggleShowPassword).toHaveBeenCalledTimes(1);
  });

  it('mostra senha em texto quando showPassword é true', () => {
    const props = baseProps();
    props.showPassword = true;
    props.password = 'abc';
    render(<LoginScreen {...props} />);
    expect(screen.getByTestId('login-password')).toHaveAttribute('type', 'text');
  });

  it('abre recuperação de senha', () => {
    const props = baseProps();
    render(<LoginScreen {...props} />);
    fireEvent.click(screen.getByTestId('login-forgot-password'));
    expect(props.onForgotPassword).toHaveBeenCalledTimes(1);
  });

  it('abre modal de cadastro', () => {
    const props = baseProps();
    render(<LoginScreen {...props} />);
    fireEvent.click(screen.getByTestId('login-open-signup'));
    expect(props.onOpenSignup).toHaveBeenCalledTimes(1);
  });

  it('exibe erro e estado de carregamento', () => {
    const props = baseProps();
    props.error = 'Credenciais inválidas';
    props.isLoading = true;
    render(<LoginScreen {...props} />);
    expect(screen.getByText(/credenciais inválidas/i)).toBeInTheDocument();
    expect(screen.getByTestId('login-submit')).toBeDisabled();
    expect(screen.getByTestId('login-submit')).toHaveTextContent(/entrando/i);
  });

  it('exibe mensagem de convite legado quando presente', () => {
    const props = baseProps();
    props.inviteError = 'Use o código compartilhado após login.';
    render(<LoginScreen {...props} />);
    expect(screen.getByText(/código compartilhado/i)).toBeInTheDocument();
  });

  it('altera tema pelo controle superior', () => {
    const props = baseProps();
    render(<LoginScreen {...props} />);
    fireEvent.click(screen.getByRole('button', { name: /alternar tema/i }));
    expect(props.onToggleTheme).toHaveBeenCalledTimes(1);
  });
});