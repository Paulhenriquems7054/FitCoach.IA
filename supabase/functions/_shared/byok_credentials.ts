import type { SupabaseClient } from './supabase_js.ts';
import { credentialHint, decryptSecret, encryptSecret } from './byok_crypto.ts';

export type ActiveCredential = {
  apiKey: string;
  defaultModel: string | null;
  id: string;
};

/** PostgREST/Supabase JSON espera bytea como string hex com prefixo \\x. */
function encodeByteaForPostgrest(bytes: Uint8Array): string {
  let hex = '';
  for (const b of bytes) {
    hex += b.toString(16).padStart(2, '0');
  }
  return `\\x${hex}`;
}

function bytesFromDb(value: unknown): Uint8Array {
  if (value instanceof Uint8Array) return value;
  if (typeof value === 'string') {
    const bin = atob(value);
    return Uint8Array.from(bin, (c) => c.charCodeAt(0));
  }
  if (value && typeof value === 'object' && 'type' in value && (value as { type: string }).type === 'Buffer') {
    return new Uint8Array((value as { data: number[] }).data);
  }
  throw new Error('invalid_bytea');
}

export async function getActiveCredential(
  supabase: SupabaseClient,
  userId: string,
): Promise<ActiveCredential | null> {
  const { data, error } = await supabase
    .from('user_ai_credentials')
    .select('id, key_ciphertext, key_iv, default_model')
    .eq('user_id', userId)
    .is('revoked_at', null)
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();

  if (error) {
    throw new Error('credential_lookup_failed');
  }
  if (!data) return null;

  const ciphertext = bytesFromDb(data.key_ciphertext);
  const iv = bytesFromDb(data.key_iv);
  if (iv.length !== 12) {
    throw new Error('credential_decrypt_failed');
  }
  let apiKey: string;
  try {
    apiKey = await decryptSecret(ciphertext, iv);
  } catch {
    throw new Error('credential_decrypt_failed');
  }

  return {
    id: data.id as string,
    apiKey,
    defaultModel: (data.default_model as string | null) ?? null,
  };
}

export async function upsertUserCredential(
  supabase: SupabaseClient,
  userId: string,
  apiKey: string,
  defaultModel: string | null,
  validatedAt: string,
): Promise<void> {
  const trimmed = apiKey.trim();
  if (!trimmed) {
    throw new Error('empty_api_key');
  }

  const { ciphertext, iv, keyVersion } = await encryptSecret(trimmed);
  const hint = credentialHint(trimmed);
  const now = new Date().toISOString();

  const { data: existing } = await supabase
    .from('user_ai_credentials')
    .select('id')
    .eq('user_id', userId)
    .eq('provider', 'google_gemini')
    .is('revoked_at', null)
    .maybeSingle();

  if (existing?.id) {
    const { error } = await supabase
      .from('user_ai_credentials')
      .update({
        key_ciphertext: encodeByteaForPostgrest(ciphertext),
        key_iv: encodeByteaForPostgrest(iv),
        encryption_key_version: keyVersion,
        default_model: defaultModel,
        credential_hint: hint,
        last_validated_at: validatedAt,
        updated_at: now,
      })
      .eq('id', existing.id);
    if (error) {
      console.error(
        JSON.stringify({
          event: 'credential_update_failed',
          message: error.message,
          code: error.code,
        }),
      );
      throw new Error('credential_update_failed');
    }
    return;
  }

  const { error } = await supabase.from('user_ai_credentials').insert({
    user_id: userId,
    provider: 'google_gemini',
    key_ciphertext: encodeByteaForPostgrest(ciphertext),
    key_iv: encodeByteaForPostgrest(iv),
    encryption_key_version: keyVersion,
    default_model: defaultModel,
    credential_hint: hint,
    last_validated_at: validatedAt,
    updated_at: now,
  });
  if (error) {
    console.error(
      JSON.stringify({
        event: 'credential_insert_failed',
        message: error.message,
        code: error.code,
      }),
    );
    throw new Error('credential_insert_failed');
  }
}

export async function revokeUserCredential(supabase: SupabaseClient, userId: string): Promise<boolean> {
  const now = new Date().toISOString();
  const { data, error } = await supabase
    .from('user_ai_credentials')
    .update({ revoked_at: now, updated_at: now })
    .eq('user_id', userId)
    .eq('provider', 'google_gemini')
    .is('revoked_at', null)
    .select('id');

  if (error) throw new Error('credential_revoke_failed');
  return (data?.length ?? 0) > 0;
}