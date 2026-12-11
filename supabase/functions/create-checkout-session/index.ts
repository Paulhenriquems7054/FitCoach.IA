/**
 * Supabase Edge Function: Criar Sessão de Checkout Stripe
 * JWT obrigatório; preço e user_id somente no backend.
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { AuthError, createServiceClient, requireAuthenticatedUser } from '../_shared/auth.ts';
import { getCorsHeaders, handleOptions } from '../_shared/cors.ts';

const STRIPE_SECRET_KEY = Deno.env.get('STRIPE_SECRET_KEY');
const STRIPE_API_URL = 'https://api.stripe.com/v1';

interface RequestBody {
  planId: string;
  billingCycle?: 'monthly' | 'yearly';
}

serve(async (req) => {
  const opt = handleOptions(req);
  if (opt) return opt;

  try {
    if (!STRIPE_SECRET_KEY) {
      return json({ error: 'Stripe secret key não configurada' }, 500);
    }

    const { user } = await requireAuthenticatedUser(req);
    const body = (await req.json()) as RequestBody;
    const { planId, billingCycle = 'monthly' } = body;

    if (!planId) {
      return json({ error: 'planId é obrigatório' }, 400);
    }

    const supabase = createServiceClient();

    const { data: plan, error: planError } = await supabase
      .from('subscription_plans')
      .select('*')
      .eq('id', planId)
      .eq('is_active', true)
      .single();

    if (planError || !plan) {
      return json({ error: 'Plano não encontrado' }, 404);
    }

    const price =
      billingCycle === 'yearly'
        ? Number(plan.price_yearly ?? plan.price_monthly)
        : Number(plan.price_monthly);

    if (!price || Number.isNaN(price)) {
      return json({ error: 'Preço do plano inválido' }, 400);
    }

    const amountInCents = Math.round(price * 100);
    const planName = plan.name as string;

    const stripeResponse = await fetch(`${STRIPE_API_URL}/checkout/sessions`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${STRIPE_SECRET_KEY}`,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({
        mode: 'subscription',
        'payment_method_types[]': 'card',
        'line_items[0][price_data][currency]': 'brl',
        'line_items[0][price_data][product_data][name]': plan.display_name ?? planName,
        'line_items[0][price_data][product_data][description]': plan.description || '',
        'line_items[0][price_data][recurring][interval]': billingCycle === 'yearly' ? 'year' : 'month',
        'line_items[0][price_data][unit_amount]': amountInCents.toString(),
        'line_items[0][quantity]': '1',
        customer_email: user.email ?? '',
        success_url: `${Deno.env.get('APP_URL') || 'http://localhost:3000'}/#/premium?session_id={CHECKOUT_SESSION_ID}`,
        cancel_url: `${Deno.env.get('APP_URL') || 'http://localhost:3000'}/#/premium?canceled=true`,
        'metadata[plan_id]': planId,
        'metadata[plan_name]': planName,
        'metadata[user_id]': user.id,
        'metadata[billing_cycle]': billingCycle,
      }),
    });

    const sessionData = await stripeResponse.json();

    if (!stripeResponse.ok) {
      return json({ error: sessionData.error?.message || 'Erro ao criar sessão' }, 500);
    }

    return json({ sessionId: sessionData.id, url: sessionData.url }, 200);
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
