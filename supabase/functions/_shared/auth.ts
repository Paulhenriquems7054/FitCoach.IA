import { createClient, type SupabaseClient, type User } from './supabase_js.ts';
import {
  getSupabaseUrl,
  resolvePublishableKey,
  resolveSecretKey,
  SupabaseKeysConfigError,
} from './supabase_keys.ts';

export function getBearerToken(req: Request): string | null {
  const auth = req.headers.get('Authorization');
  if (!auth?.startsWith('Bearer ')) return null;
  return auth.slice(7).trim() || null;
}

function mapKeysError(err: unknown): AuthError {
  if (err instanceof SupabaseKeysConfigError) {
    return new AuthError(err.message, 500);
  }
  if (err instanceof AuthError) {
    return err;
  }
  return new AuthError('Supabase configuration error', 500);
}

/**
 * Valida JWT do usuário via Supabase Auth (publishable + Authorization header).
 */
export async function requireAuthenticatedUser(req: Request): Promise<{
  user: User;
  supabaseAuth: SupabaseClient;
}> {
  const token = getBearerToken(req);
  if (!token) {
    throw new AuthError('Missing Authorization Bearer token', 401);
  }

  try {
    const url = getSupabaseUrl();
    const publishable = resolvePublishableKey();

    const supabaseAuth = createClient(url, publishable, {
      global: { headers: { Authorization: `Bearer ${token}` } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data, error } = await supabaseAuth.auth.getUser(token);
    if (error || !data.user) {
      throw new AuthError('Invalid or expired token', 401);
    }

    return { user: data.user, supabaseAuth };
  } catch (err) {
    throw mapKeysError(err);
  }
}

/** Cliente administrativo (secret key / service_role legado só com flag explícita). */
export function createServiceClient(): SupabaseClient {
  try {
    const url = getSupabaseUrl();
    const secret = resolveSecretKey();
    return createClient(url, secret, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
  } catch (err) {
    throw mapKeysError(err);
  }
}

export class AuthError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.status = status;
  }
}