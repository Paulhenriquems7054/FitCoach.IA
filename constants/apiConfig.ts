/**
 * @deprecated Legado Nutria/FitCoach — chaves de API no cliente foram substituídas por BYOK (Edge).
 * Mantido apenas para migração limpa de preferências antigas sem reutilizar segredos.
 */

export type ApiMode = 'paid' | 'free';

export interface ApiConfig {
  mode: ApiMode;
  paidKey: string;
  freeKey: string;
  providerLink: string;
}

export const API_MODE_STORAGE_KEY = 'nutria.api.mode';
export const PAID_API_KEY_STORAGE_KEY = 'nutria.api.paidKey';
export const FREE_API_KEY_STORAGE_KEY = 'nutria.api.freeKey';
export const PROVIDER_LINK_STORAGE_KEY = 'nutria.api.providerLink';

/** Removido na Fase 047.1 — não usar fallback hardcoded. */
export const DEFAULT_FREE_API_KEY = '';

export const DEFAULT_PROVIDER_LINK = 'https://ai.google.dev/gemini-api/docs/api-key';

const DEFAULT_CONFIG: ApiConfig = {
  mode: 'free',
  paidKey: '',
  freeKey: '',
  providerLink: DEFAULT_PROVIDER_LINK,
};

function readLocalStorage(key: string): string {
  if (typeof window === 'undefined') {
    return '';
  }
  try {
    return window.localStorage.getItem(key) ?? '';
  } catch {
    return '';
  }
}

/**
 * @deprecated Use byokCredentialService — não carrega mais chaves ativas.
 */
export async function getStoredApiConfig(): Promise<ApiConfig> {
  return { ...DEFAULT_CONFIG };
}

/**
 * @deprecated BYOK — sempre undefined no cliente.
 */
export function resolveActiveApiKey(_envApiKey?: string | null): string | undefined {
  return undefined;
}

/** Remove chaves legadas do armazenamento local (não bloqueia o app). */
export function purgeLegacyApiKeysFromLocalStorage(): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.removeItem(PAID_API_KEY_STORAGE_KEY);
    window.localStorage.removeItem(FREE_API_KEY_STORAGE_KEY);
    window.localStorage.removeItem(API_MODE_STORAGE_KEY);
  } catch {
    // ignore
  }
}