/**
 * Supabase Edge Function: Verificar Status de Sessão de Checkout Stripe
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { AuthError, requireAuthenticatedUser } from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';

const STRIPE_SECRET_KEY = Deno.env.get('STRIPE_SECRET_KEY');
const STRIPE_API_URL = 'https://api.stripe.com/v1';

serve(async (req) => {
  const opt = handleOptions(req);
  if (opt) return opt;

  try {
    if (!STRIPE_SECRET_KEY) {
      return json({ error: 'Stripe secret key não configurada' }, 500);
    }

    const { user } = await requireAuthenticatedUser(req);
    const { sessionId } = (await req.json()) as { sessionId?: string };

    if (!sessionId) {
      return json({ error: 'sessionId é obrigatório' }, 400);
    }

    const response = await fetch(`${STRIPE_API_URL}/checkout/sessions/${sessionId}`, {
      method: 'GET',
      headers: { Authorization: `Bearer ${STRIPE_SECRET_KEY}` },
    });

    const session = await response.json();

    if (!response.ok) {
      return json({ error: session.error?.message || 'Erro ao buscar sessão' }, 500);
    }

    const metadata = (session.metadata ?? {}) as Record<string, string>;
    const ownerId = metadata.user_id;

    if (!ownerId || ownerId !== user.id) {
      return json({ error: 'Forbidden' }, 403);
    }

    return json(
      {
        status: session.payment_status === 'paid' ? 'complete' : session.status,
        subscriptionId: session.subscription,
        paymentStatus: session.payment_status,
      },
      200
    );
  } catch (err) {
    if (err instanceof AuthError) {
      return json({ error: err.message }, err.status);
    }
    return json({ error: err instanceof Error ? err.message : 'Erro desconhecido' }, 500);
  }
});

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...getCorsHeaders(), 'Content-Type': 'application/json' },
  });
}
