import React, { useEffect, useState } from 'react';
import { Card } from './ui/Card';
import { Button } from './ui/Button';
import { Alert } from './ui/Alert';
import { getOwnerJoinCode, mapJoinCodeError } from '../services/joinCodeService';

interface AcademyJoinCodeAdminProps {
  companyId: string;
}

export const AcademyJoinCodeAdmin: React.FC<AcademyJoinCodeAdminProps> = ({ companyId }) => {
  const [joinCode, setJoinCode] = useState<string | null>(null);
  const [version, setVersion] = useState<number | null>(null);
  const [rotatedAt, setRotatedAt] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = async () => {
    setLoading(true);
    setError(null);
    const result = await getOwnerJoinCode(companyId);
    if (result.ok && result.joinCode) {
      setJoinCode(result.joinCode);
      setVersion(result.version ?? null);
      setRotatedAt(result.rotatedAt ?? null);
    } else {
      setError(mapJoinCodeError(result.error));
    }
    setLoading(false);
  };

  useEffect(() => {
    load();
  }, [companyId]);

  const copyCode = () => {
    if (joinCode && navigator.clipboard?.writeText) {
      navigator.clipboard.writeText(joinCode).catch(() => {});
    }
  };

  if (loading) {
    return <p className="text-sm text-slate-500">Carregando código compartilhado…</p>;
  }

  return (
    <Card className="p-4 border border-emerald-200 dark:border-emerald-800">
      <h3 className="text-lg font-semibold mb-2">Código compartilhado (alunos)</h3>
      <p className="text-sm text-slate-600 dark:text-slate-400 mb-3">
        Distribua este código aos alunos. Eles criam conta, fazem login e usam a tela &quot;Vincular à academia&quot;.
        O código não muda quando você altera o nome da academia; troca somente pelo Super Admin, se necessário.
      </p>
      {error && (
        <Alert type="error" title="Erro">
          {error}
        </Alert>
      )}
      {joinCode && (
        <>
          <div className="flex items-center gap-2 mb-2">
            <code className="flex-1 p-2 bg-slate-100 dark:bg-slate-800 rounded text-sm break-all font-semibold tracking-wide">
              {joinCode}
            </code>
            <Button variant="secondary" size="sm" onClick={copyCode}>
              Copiar
            </Button>
          </div>
          <p className="text-xs text-slate-500 mb-3">
            Versão {version ?? 1}
            {rotatedAt ? ` · Última rotação: ${new Date(rotatedAt).toLocaleString('pt-BR')}` : ''}
          </p>
        </>
      )}
    </Card>
  );
};