/**
 * Troca de contexto (hat) no header — opcional.
 * Fluxo padrão: um login por usuário; o hat vem do vínculo + precedência (pickDefaultHat).
 */
export function isHatContextSwitcherEnabled(): boolean {
  return import.meta.env.VITE_ENABLE_HAT_SWITCHER === 'true';
}