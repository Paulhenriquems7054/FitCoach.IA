/**
 * FASE UX Login — layout principal da tela de autenticação (apresentação).
 * Lógica de auth permanece em LoginPage.tsx.
 */

import React from 'react';
import { Card } from '../ui/Card';
import { Button } from '../ui/Button';
import { Alert } from '../ui/Alert';
import { Logo } from '../Logo';
import { EyeIcon } from '../icons/EyeIcon';
import { EyeSlashIcon } from '../icons/EyeSlashIcon';
import { KeyIcon } from '../icons/KeyIcon';

export interface LoginScreenProps {
  username: string;
  password: string;
  showPassword: boolean;
  isLoading: boolean;
  error: string | null;
  success: string | null;
  inviteError: string | null;
  themeToggleLabel: string;
  themeToggleIcon: React.ReactNode;
  onUsernameChange: (value: string) => void;
  onPasswordChange: (value: string) => void;
  onToggleShowPassword: () => void;
  onSubmitLogin: (e: React.FormEvent) => void;
  onForgotPassword: () => void;
  onOpenSignup: () => void;
  onToggleTheme: () => void;
}

export const LoginScreen: React.FC<LoginScreenProps> = ({
  username,
  password,
  showPassword,
  isLoading,
  error,
  success,
  inviteError,
  themeToggleLabel,
  themeToggleIcon,
  onUsernameChange,
  onPasswordChange,
  onToggleShowPassword,
  onSubmitLogin,
  onForgotPassword,
  onOpenSignup,
  onToggleTheme,
}) => {
  return (
    <div className="min-h-[100dvh] flex flex-col auth-shell relative overflow-x-hidden">
      <div className="absolute top-3 right-3 sm:top-4 sm:right-4 z-20 safe-top">
        <button
          type="button"
          onClick={onToggleTheme}
          className="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-2 text-xs sm:text-sm text-[var(--muted-foreground)] hover:text-[var(--foreground)] hover:bg-[var(--muted)]/60 transition-colors focus:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
          aria-label={`Alternar tema (${themeToggleLabel})`}
        >
          {themeToggleIcon}
          <span className="hidden sm:inline">{themeToggleLabel}</span>
        </button>
      </div>

      <main className="flex-1 flex items-center justify-center px-4 py-8 sm:py-10 pb-[max(2rem,env(safe-area-inset-bottom))]">
        <div className="w-full max-w-[420px] space-y-6 animate-fade-in">
          <header className="text-center space-y-2">
            <div className="flex justify-center mb-1">
              <Logo size="lg" />
            </div>
            <h1 className="text-2xl sm:text-[1.65rem] font-bold tracking-tight text-[var(--foreground)]">
              Bem-vindo de volta
            </h1>
            <p className="text-sm text-[var(--muted-foreground)] leading-relaxed max-w-sm mx-auto">
              Entre na sua conta para continuar seus treinos.
            </p>
          </header>

          <Card className="shadow-[var(--shadow-elevated)] ring-1 ring-[var(--border)] bg-[var(--surface)] hover:translate-y-0 hover:shadow-[var(--shadow-elevated)]">
            <div className="p-5 sm:p-6 space-y-5">
              {error && (
                <Alert type="error" title="Erro" role="alert">
                  {error}
                </Alert>
              )}
              {success && (
                <Alert type="success" title="Sucesso" role="status">
                  {success}
                </Alert>
              )}
              {inviteError && (
                <Alert type="info" title="Sobre convites" className="">
                  {inviteError}
                </Alert>
              )}

              <form onSubmit={onSubmitLogin} className="space-y-4" noValidate={false}>
                <div>
                  <label
                    htmlFor="login-username"
                    className="block text-sm font-medium text-[var(--foreground)] mb-1.5"
                  >
                    E-mail ou usuário
                  </label>
                  <input
                    id="login-username"
                    data-testid="login-username"
                    type="text"
                    value={username}
                    onChange={(e) => onUsernameChange(e.target.value)}
                    className="auth-field focus:ring-2 focus:ring-primary-500 dark:bg-[var(--surface-elevated)]"
                    placeholder="seu@email.com ou usuário"
                    required
                    autoComplete="username"
                    disabled={isLoading}
                  />
                </div>

                <div>
                  <label
                    htmlFor="login-password"
                    className="block text-sm font-medium text-[var(--foreground)] mb-1.5"
                  >
                    Senha
                  </label>
                  <div className="relative">
                    <input
                      id="login-password"
                      data-testid="login-password"
                      type={showPassword ? 'text' : 'password'}
                      value={password}
                      onChange={(e) => onPasswordChange(e.target.value)}
                      className="auth-field pr-11 focus:ring-2 focus:ring-primary-500 dark:bg-[var(--surface-elevated)]"
                      placeholder="••••••••"
                      required
                      autoComplete="current-password"
                      minLength={6}
                      disabled={isLoading}
                    />
                    <button
                      type="button"
                      data-testid="login-toggle-password"
                      onClick={onToggleShowPassword}
                      className="absolute right-2 top-1/2 -translate-y-1/2 p-2 rounded-md text-[var(--muted-foreground)] hover:text-[var(--foreground)] focus:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
                      aria-label={showPassword ? 'Ocultar senha' : 'Mostrar senha'}
                      aria-pressed={showPassword}
                      disabled={isLoading}
                    >
                      {showPassword ? (
                        <EyeSlashIcon className="w-5 h-5" aria-hidden />
                      ) : (
                        <EyeIcon className="w-5 h-5" aria-hidden />
                      )}
                    </button>
                  </div>
                </div>

                <div className="flex justify-end">
                  <button
                    type="button"
                    data-testid="login-forgot-password"
                    onClick={onForgotPassword}
                    className="text-sm font-medium text-primary-600 dark:text-primary-400 hover:underline inline-flex items-center gap-1.5 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 rounded px-1"
                    disabled={isLoading}
                  >
                    <KeyIcon className="w-4 h-4" aria-hidden />
                    Esqueci minha senha
                  </button>
                </div>

                <Button
                  type="submit"
                  variant="primary"
                  className="w-full min-h-[44px] touch-manipulation"
                  disabled={isLoading}
                  data-testid="login-submit"
                >
                  {isLoading ? 'Entrando…' : 'Entrar'}
                </Button>
              </form>

              <div className="relative py-1" role="separator" aria-hidden>
                <div className="absolute inset-0 flex items-center">
                  <div className="w-full border-t border-[var(--border)]" />
                </div>
                <ProgressDividerLabel />
              </div>

              <button
                type="button"
                data-testid="login-open-signup"
                onClick={onOpenSignup}
                className="w-full text-left text-sm rounded-lg px-3 py-3 min-h-[44px] border border-[var(--border)] bg-[var(--muted)]/20 hover:bg-[var(--muted)]/45 text-[var(--foreground)] transition-colors focus:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
                disabled={isLoading}
              >
                <span className="block font-medium text-[var(--foreground)]">
                  Criar conta
                </span>
                <span className="block text-xs text-[var(--muted-foreground)] mt-0.5 leading-snug">
                  Aluno com código, academia ou profissional — escolha no próximo passo
                </span>
              </button>
            </div>
          </Card>
        </div>
      </main>
    </div>
  );
};

function ProgressDividerLabel() {
  return (
    <div className="relative flex justify-center text-xs uppercase tracking-wide">
      <span className="bg-[var(--surface)] px-2 text-[var(--muted-foreground)]">ou</span>
    </div>
  );
}