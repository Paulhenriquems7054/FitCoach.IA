/**
 * Callbacks de auth na URL (confirmação de e-mail, recovery de senha, etc.).
 * O roteador por hash não pode redirecionar para landing antes do cliente Supabase ler os tokens.
 */

import { getSupabaseClient } from '../services/supabaseService';

export const SUPABASE_PASSWORD_RECOVERY_SESSION_KEY = 'fitcoach.supabase.password_recovery';

/** Parâmetros OAuth/recovery no hash (antes ou sem rota #/...) */
export function parseSupabaseAuthHashParams(): URLSearchParams | null {
  if (typeof window === 'undefined') return null;

  const raw = window.location.hash.startsWith('#')
    ? window.location.hash.slice(1)
    : window.location.hash;

  if (!raw) return null;

  if (raw.includes('access_token=') || raw.includes('type=recovery')) {
    const authPart = raw.startsWith('/') ? raw.split('/').find((p) => p.includes('access_token=')) ?? raw : raw;
    const idx = authPart.indexOf('access_token=');
    const fragment = idx >= 0 ? authPart.slice(idx) : authPart;
    try {
      return new URLSearchParams(fragment);
    } catch {
      return null;
    }
  }

  const q = raw.indexOf('?');
  if (q >= 0) {
    return new URLSearchParams(raw.slice(q + 1));
  }

  return null;
}

export function isSupabaseAuthCallback(): boolean {
  if (typeof window === 'undefined') return false;

  const params = parseSupabaseAuthHashParams();
  if (params?.get('access_token')) return true;
  if (params?.get('type') === 'recovery') return true;

  const search = new URLSearchParams(window.location.search);
  return Boolean(search.get('code'));

}

/**
 * Lê tokens da URL e deixa o Supabase JS estabelecer a sessão (detectSessionInUrl).
 */
export async function ingestSupabaseAuthCallbackFromUrl(): Promise<{ recovery: boolean }> {
  if (!isSupabaseAuthCallback()) {
    return { recovery: false };
  }

  const params = parseSupabaseAuthHashParams();
  const recovery = params?.get('type') === 'recovery';

  const supabase = getSupabaseClient();
  await supabase.auth.getSession();

  return { recovery };
}

export function clearSupabaseAuthHashFromUrl(): void {
  if (typeof window === 'undefined') return;
  const path = window.location.pathname + window.location.search;
  window.history.replaceState({}, document.title, path);
}