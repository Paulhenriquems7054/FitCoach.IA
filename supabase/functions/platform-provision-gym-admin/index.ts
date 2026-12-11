/**
 * Edge: cria usuário Auth do administrador da academia e vincula como owner (Super Admin).
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import {
  AuthError,
  createServiceClient,
  requireAuthenticatedUser,
} from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';

type Body = {
  company_id?: string;
  email?: string;
  password?: string;
  username?: string | null;
  nome?: string | null;
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...getCorsHeaders(), 'Content-Type': 'application/json' },
  });
}

function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

serve(async (req) => {
  const opt = handleOptions(req);
  if (opt) return opt;

  if (req.method !== 'POST') {
    return json({ ok: false, error: 'method_not_allowed' }, 405);
  }

  try {
    const { user: caller, supabaseAuth } = await requireAuthenticatedUser(req);
    const body = (await req.json()) as Body;

    const companyId = body.company_id?.trim();
    const email = body.email ? normalizeEmail(body.email) : '';
    const password = body.password ?? '';
    const username = body.username?.trim() || null;
    const nome = body.nome?.trim() || null;

    if (!companyId || !email || password.length < 6) {
      return json({ ok: false, error: 'invalid_payload' }, 400);
    }

    const { data: authCtx, error: ctxErr } = await supabaseAuth.rpc(
      'get_platform_authorization_context',
    );
    if (ctxErr || !authCtx?.ok || !authCtx?.is_platform_super_admin) {
      return json({ ok: false, error: 'unauthorized' }, 403);
    }

    const service = createServiceClient();

    const { data: company, error: companyErr } = await service
      .from('companies')
      .select('id, email, name')
      .eq('id', companyId)
      .maybeSingle();

    if (companyErr || !company) {
      return json({ ok: false, error: 'company_not_found' }, 404);
    }

    if (normalizeEmail(company.email ?? '') !== email) {
      return json({ ok: false, error: 'email_mismatch' }, 400);
    }

    let ownerUserId: string | null = null;
    let resolvedUsername: string | null = username;

    const { data: created, error: createErr } = await service.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: {
        nome: nome ?? company.name,
        username: username ?? undefined,
      },
    });

    if (createErr) {
      const msg = createErr.message?.toLowerCase() ?? '';
      if (msg.includes('already') || msg.includes('registered')) {
        const { data: list } = await service.auth.admin.listUsers({ perPage: 1000 });
        const existing = list?.users?.find((u) => normalizeEmail(u.email ?? '') === email);
        if (!existing?.id) {
          return json({ ok: false, error: 'user_exists_lookup_failed' }, 409);
        }
        ownerUserId = existing.id;
        await service.auth.admin.updateUserById(existing.id, {
          password,
          user_metadata: {
            ...(existing.user_metadata ?? {}),
            nome: nome ?? company.name,
            ...(username ? { username } : {}),
          },
        });
        resolvedUsername =
          username ??
          (existing.user_metadata as { username?: string } | undefined)?.username ??
          null;
      } else {
        return json({ ok: false, error: 'auth_create_failed' }, 500);
      }
    } else if (created.user?.id) {
      ownerUserId = created.user.id;
      resolvedUsername =
        username ??
        (created.user.user_metadata as { username?: string } | undefined)?.username ??
        null;
    }

    if (!ownerUserId) {
      return json({ ok: false, error: 'auth_create_failed' }, 500);
    }

    await new Promise((r) => setTimeout(r, 400));

    const { data: boot, error: bootErr } = await supabaseAuth.rpc('platform_bootstrap_company_owner', {
      p_company_id: companyId,
      p_owner_user_id: ownerUserId,
    });

    if (bootErr || !boot?.ok) {
      return json(
        {
          ok: false,
          error: (boot?.error as string) ?? 'bootstrap_failed',
          user_id: ownerUserId,
        },
        500,
      );
    }

    if (!resolvedUsername) {
      const { data: profile } = await service
        .from('users')
        .select('username')
        .eq('id', ownerUserId)
        .maybeSingle();
      resolvedUsername = profile?.username ?? null;
    }

    return json({
      ok: true,
      user_id: ownerUserId,
      username: resolvedUsername,
      company_id: companyId,
      provisioned_by: caller.id,
    });
  } catch (e) {
    if (e instanceof AuthError) {
      return json({ ok: false, error: 'unauthorized' }, e.status);
    }
    return json({ ok: false, error: 'internal_error' }, 500);
  }
});