/**
 * G2.1 — parse de SUPABASE_*_KEYS (Edge _shared/supabase_keys_parse.ts)
 */
import {
  parseNamedKeysJson,
  pickNamedKey,
  SupabaseKeysConfigError,
  isLegacySupabaseApiKeysEnabled,
} from '../../supabase/functions/_shared/supabase_keys_parse.ts';

describe('supabase_keys_parse', () => {
  it('parseia JSON com default', () => {
    const map = parseNamedKeysJson('{"default":"sb_secret_x"}', 'SUPABASE_SECRET_KEYS');
    expect(map.default).toBe('sb_secret_x');
  });

  it('rejeita JSON inválido', () => {
    expect(() => parseNamedKeysJson('{', 'X')).toThrow(SupabaseKeysConfigError);
  });

  it('rejeita ausência', () => {
    expect(() => parseNamedKeysJson(undefined, 'X')).toThrow(/not set/);
  });

  it('rejeita nome ausente', () => {
    const map = parseNamedKeysJson('{"default":"k"}', 'X');
    expect(() => pickNamedKey(map, 'other', 'X')).toThrow(/no entry named/);
  });

  it('legacy flag desligada por padrão', () => {
    expect(isLegacySupabaseApiKeysEnabled(() => undefined)).toBe(false);
    expect(isLegacySupabaseApiKeysEnabled(() => 'false')).toBe(false);
  });

  it('legacy flag explícita', () => {
    expect(isLegacySupabaseApiKeysEnabled(() => 'true')).toBe(true);
  });
});