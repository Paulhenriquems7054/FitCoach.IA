import { createClient, type SupabaseClient, type User } from 'https://esm.sh/@supabase/supabase-js@2';

export function getBearerToken(req: Request): string | null {
  const auth = req.headers.get('Authorization');
  if (!auth?.startsWith('Bearer ')) return null;
  return auth.slice(7).trim() || null;
}

/**
 * Valida JWT do usuário via Supabase Auth (anon key + Authorization header).
 */
export async function requireAuthenticatedUser(req: Request): Promise<{
  user: User;
  supabaseAuth: SupabaseClient;
}> {
  const token = getBearerToken(req);
  if (!token) {
    throw new AuthError('Missing Authorization Bearer token', 401);
  }

  const url = Deno.env.get('SUPABASE_URL');
  const anon = Deno.env.get('SUPABASE_ANON_KEY');
  if (!url || !anon) {
    throw new AuthError('Supabase auth not configured', 500);
  }

  const supabaseAuth = createClient(url, anon, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await supabaseAuth.auth.getUser(token);
  if (error || !data.user) {
    throw new AuthError('Invalid or expired token', 401);
  }

  return { user: data.user, supabaseAuth };
}

export function createServiceClient(): SupabaseClient {
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) {
    throw new AuthError('Service role not configured', 500);
  }
  return createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export class AuthError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.status = status;
  }
}
