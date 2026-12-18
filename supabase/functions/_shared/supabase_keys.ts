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

export function resolvePublishableKey(keyName = DEFAULT_KEY_NAME): string {
  const modernRaw = getEnv(PUBLISHABLE_JSON_ENV);
  if (modernRaw?.trim()) {
    const map = parseNamedKeysJson(modernRaw, PUBLISHABLE_JSON_ENV);
    return pickNamedKey(map, keyName, PUBLISHABLE_JSON_ENV);
  }
  if (isLegacySupabaseApiKeysEnabled(getEnv)) {
    const legacy = getEnv(LEGACY_ANON_ENV)?.trim();
    if (legacy) {
      return legacy;
    }
    throw new SupabaseKeysConfigError(
      `${LEGACY_ANON_ENV} is not set (legacy fallback enabled)`,
    );
  }
  throw new SupabaseKeysConfigError(
    `${PUBLISHABLE_JSON_ENV} is not set; set modern keys or enable ${ALLOW_LEGACY_SUPABASE_API_KEYS_ENV}=true temporarily`,
  );
}

export function resolveSecretKey(keyName = DEFAULT_KEY_NAME): string {
  const modernRaw = getEnv(SECRET_JSON_ENV);
  if (modernRaw?.trim()) {
    const map = parseNamedKeysJson(modernRaw, SECRET_JSON_ENV);
    return pickNamedKey(map, keyName, SECRET_JSON_ENV);
  }
  if (isLegacySupabaseApiKeysEnabled(getEnv)) {
    const legacy = getEnv(LEGACY_SERVICE_ENV)?.trim();
    if (legacy) {
      return legacy;
    }
    throw new SupabaseKeysConfigError(
      `${LEGACY_SERVICE_ENV} is not set (legacy fallback enabled)`,
    );
  }
  throw new SupabaseKeysConfigError(
    `${SECRET_JSON_ENV} is not set; set modern keys or enable ${ALLOW_LEGACY_SUPABASE_API_KEYS_ENV}=true temporarily`,
  );
}