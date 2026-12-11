import React from 'react';
import { Card } from '../ui/Card';
import { Alert } from '../ui/Alert';
import type { RouteAccessResult } from '../../routes/routeTypes';

const TITLES: Record<string, string> = {
  loading: 'Carregando…',
  denied: 'Acesso negado',
  unauthenticated: 'Sessão necessária',
  authorization_unavailable: 'Autorização indisponível',
  session_local_demo: 'Modo demonstração',
  unknown_route: 'Rota não encontrada',
};

interface RouteAccessFallbackProps {
  result: RouteAccessResult;
  onRetry?: () => void;
}

export const RouteAccessFallback: React.FC<RouteAccessFallbackProps> = ({
  result,
  onRetry,
}) => {
  if (result.status === 'loading') {
    return (
      <div className="max-w-lg mx-auto px-4 py-12">
        <Card>
          <p className="text-sm text-slate-600 dark:text-slate-400 text-center">
            Validando permissões…
          </p>
        </Card>
      </div>
    );
  }

  const title = TITLES[result.status] ?? 'Acesso negado';

  return (
    <div className="max-w-lg mx-auto px-4 py-12">
      <Card>
        <Alert type="error" title={title}>
          <p className="text-sm text-slate-600 dark:text-slate-400">
            {result.reason ?? 'Você não tem permissão para acessar esta página.'}
          </p>
          {result.canonicalPath && result.status === 'unknown_route' && (
            <p className="text-xs text-slate-500 mt-2">Rota: {result.canonicalPath}</p>
          )}
          {onRetry && result.status === 'authorization_unavailable' && (
            <button
              type="button"
              className="mt-4 text-sm text-primary-600 underline"
              onClick={onRetry}
            >
              Tentar novamente
            </button>
          )}
        </Alert>
      </Card>
    </div>
  );
};