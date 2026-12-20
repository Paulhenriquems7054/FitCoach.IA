/**
 * Resolve Supabase publishable/secret keys for Edge (G2.1).
 */

import {
  ALLOW_LEGACY_SUPABASE_API_KEYS_ENV,
  isLegacySupabaseApiKeysEnabled,
  parseNamedKeysJson,
  pickNamedKey,
  SupabaseKeysConfigError,
} from './supabase_keys_parse.ts';

export { SupabaseKeysConfigError };

const PUBLISHABLE_JSON_ENV = 'SUPABASE_PUBLISHABLE_KEYS';
const SECRET_JSON_ENV = 'SUPABASE_SECRET_KEYS';
const LEGACY_ANON_ENV = 'SUPABASE_ANON_KEY';
const LEGACY_SERVICE_ENV = 'SUPABASE_SERVICE_ROLE_KEY';
const URL_ENV = 'SUPABASE_URL';

const DEFAULT_KEY_NAME = 'default';

function getEnv(name: string): string | undefined {
  return Deno.env.get(name);
}

export function getSupabaseUrl(): string {
  const url = getEnv(URL_ENV)?.trim();
  if (!url) {
    throw new SupabaseKeysConfigError(`${URL_ENV} is not set`);
  }
  return url;
}

function resolveKeyFromModernOrLegacy(
  jsonEnv: string,
  legacyEnv: string,
  keyName: string,
): string {
  const modernRaw = getEnv(jsonEnv);
  if (modernRaw?.trim()) {
    try {
      const map = parseNamedKeysJson(modernRaw, jsonEnv);
      if (map[keyName]) {
        return pickNamedKey(map, keyName, jsonEnv);
      }
      const first = Object.values(map)[0];
      if (first) return first;
    } catch {
      // Hosted pode injetar JSON inválido temporariamente — cair para legacy abaixo.
    }
  }
  const legacy = getEnv(legacyEnv)?.trim();
  if (legacy) {
    return legacy;
  }
  if (isLegacySupabaseApiKeysEnabled(getEnv)) {
    throw new SupabaseKeysConfigError(`${legacyEnv} is not set (legacy fallback enabled)`);
  }
  throw new SupabaseKeysConfigError(
    `${jsonEnv} or ${legacyEnv} must be set on Edge (add ${ALLOW_LEGACY_SUPABASE_API_KEYS_ENV}=true only if needed)`,
  );
}

export function resolvePublishableKey(keyName = DEFAULT_KEY_NAME): string {
  return resolveKeyFromModernOrLegacy(PUBLISHABLE_JSON_ENV, LEGACY_ANON_ENV, keyName);
}

export function resolveSecretKey(keyName = DEFAULT_KEY_NAME): string {
  return resolveKeyFromModernOrLegacy(SECRET_JSON_ENV, LEGACY_SERVICE_ENV, keyName);
}