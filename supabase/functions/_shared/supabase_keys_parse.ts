/**
 * Parse Supabase named API keys JSON (publishable/secret).
 * G2.1 — sem Deno; testável via Jest.
 */

export class SupabaseKeysConfigError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'SupabaseKeysConfigError';
  }
}

export function parseNamedKeysJson(
  raw: string | undefined,
  envVarName: string,
): Record<string, string> {
  if (!raw?.trim()) {
    throw new SupabaseKeysConfigError(`${envVarName} is not set`);
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch {
    throw new SupabaseKeysConfigError(`${envVarName} must be valid JSON`);
  }
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    throw new SupabaseKeysConfigError(`${envVarName} must be a JSON object`);
  }
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(parsed as Record<string, unknown>)) {
    if (typeof v !== 'string' || !v.trim()) {
      throw new SupabaseKeysConfigError(
        `${envVarName} entry "${k}" must be a non-empty string`,
      );
    }
    out[k] = v.trim();
  }
  if (Object.keys(out).length === 0) {
    throw new SupabaseKeysConfigError(`${envVarName} has no keys`);
  }
  return out;
}

export function pickNamedKey(
  map: Record<string, string>,
  name: string,
  envVarName: string,
): string {
  const key = map[name];
  if (!key) {
    throw new SupabaseKeysConfigError(
      `${envVarName} has no entry named "${name}"`,
    );
  }
  return key;
}

/** Explicit opt-in only; default off. Remove after legacy API keys deactivated (G2 cutover). */
export const ALLOW_LEGACY_SUPABASE_API_KEYS_ENV = 'ALLOW_LEGACY_SUPABASE_API_KEYS';

export function isLegacySupabaseApiKeysEnabled(
  getEnv: (name: string) => string | undefined,
): boolean {
  const v = getEnv(ALLOW_LEGACY_SUPABASE_API_KEYS_ENV)?.trim().toLowerCase();
  return v === 'true' || v === '1' || v === 'yes';
}