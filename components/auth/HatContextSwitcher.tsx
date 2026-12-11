/**
 * FASE 049-E — Troca de hat/contexto (UX); persistência validada via reload RPC.
 */

import React, { useState } from 'react';
import { useAuthorization } from '../../context/AuthorizationContext';
import { HAT_LABELS } from '../../auth/roleDefinitions';
import type { ActiveHat } from '../../auth/authorizationTypes';

export const HatContextSwitcher: React.FC = () => {
  const { availableHats, activeHat, switchHat, loading, hatInvalid } = useAuthorization();
  const [pending, setPending] = useState(false);

  if (availableHats.length <= 1) {
    return null;
  }

  const handleChange = async (e: React.ChangeEvent<HTMLSelectElement>) => {
    const hat = e.target.value as ActiveHat;
    if (!hat || hat === activeHat) return;
    setPending(true);
    try {
      await switchHat(hat);
    } finally {
      setPending(false);
    }
  };

  return (
    <label className="flex items-center gap-2 text-xs text-slate-600 dark:text-slate-300">
      <span className="hidden sm:inline">Contexto</span>
      <select
        className="text-xs rounded border border-slate-300 dark:border-slate-600 bg-white dark:bg-slate-800 px-2 py-1 max-w-[10rem] sm:max-w-xs"
        value={activeHat ?? ''}
        disabled={loading || pending}
        onChange={handleChange}
        aria-invalid={hatInvalid}
        title={hatInvalid ? 'Preferência anterior inválida — escolha um contexto' : undefined}
      >
        {!activeHat && <option value="">Selecionar…</option>}
        {availableHats.map((hat) => (
          <option key={hat} value={hat}>
            {HAT_LABELS[hat]}
          </option>
        ))}
      </select>
    </label>
  );
};