/**
 * Supabase Edge Function: Webhook do Stripe
 * Valida assinatura criptográfica, idempotência e atualiza assinaturas (service role).
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { verifyStripeWebhookSignature } from '../_shared/stripe_verify.ts';

const STRIPE_WEBHOOK_SECRET = Deno.env.get('STRIPE_WEBHOOK_SECRET');

serve(async (req) => {
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  if (!STRIPE_WEBHOOK_SECRET) {
    console.error('STRIPE_WEBHOOK_SECRET não configurado');
    return jsonResponse({ error: 'Webhook not configured' }, 503);
  }

  const signature = req.headers.get('stripe-signature');
  const rawBody = await req.text();

  const verified = await verifyStripeWebhookSignature(rawBody, signature, STRIPE_WEBHOOK_SECRET);
  if (!verified.ok) {
    console.error('Stripe webhook rejeitado:', verified.reason);
    return jsonResponse({ error: 'Invalid signature', reason: verified.reason }, 400);
  }

  let event: {
    id: string;
    type: string;
    data: { object: Record<string, unknown> };
  };

  try {
    event = JSON.parse(rawBody);
  } catch {
    return jsonResponse({ error: 'Invalid JSON' }, 400);
  }

  if (!event?.id || !event?.type) {
    return jsonResponse({ error: 'Invalid event shape' }, 400);
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    { auth: { persistSession: false } }
  );

  const { error: idemError } = await supabase.from('stripe_webhook_events').insert({
    id: event.id,
    event_type: event.type,
    payload: event,
  });

  if (idemError) {
    if (idemError.code === '23505') {
      return jsonResponse({ received: true, duplicate: true }, 200);
    }
    console.error('Erro ao registrar idempotência:', idemError);
    return jsonResponse({ error: 'Idempotency store failed' }, 500);
  }

  try {
    switch (event.type) {
      case 'checkout.session.completed':
        await handleCheckoutCompleted(supabase, event.data.object);
        break;
      case 'customer.subscription.updated':
      case 'customer.subscription.deleted':
        await handleSubscriptionLifecycle(supabase, event.data.object, event.type);
        break;
      default:
        break;
    }

    return jsonResponse({ received: true }, 200);
  } catch (err) {
    console.error('Erro processando evento Stripe:', err);
    return jsonResponse({ error: err instanceof Error ? err.message : 'Unknown error' }, 500);
  }
});

async function handleCheckoutCompleted(
  supabase: ReturnType<typeof createClient>,
  session: Record<string, unknown>
) {
  const paymentStatus = session.payment_status as string | undefined;
  if (paymentStatus !== 'paid') {
    console.log('Checkout não pago, ignorando:', paymentStatus);
    return;
  }

  const metadata = (session.metadata ?? {}) as Record<string, string>;
  const userId = metadata.user_id;
  const planId = metadata.plan_id;
  const planName = metadata.plan_name;
  const billingCycle = (metadata.billing_cycle || 'monthly') as 'monthly' | 'yearly';

  if (!userId || !planId) {
    throw new Error('Missing metadata user_id or plan_id');
  }

  const currency = (session.currency as string | undefined)?.toLowerCase();
  if (currency && currency !== 'brl') {
    throw new Error(`Unexpected currency: ${currency}`);
  }

  const { data: plan, error: planError } = await supabase
    .from('subscription_plans')
    .select('*')
    .eq('id', planId)
    .single();

  if (planError || !plan) {
    throw new Error('Plan not found');
  }

  const amountTotal = session.amount_total as number | null;
  const expectedCents = Math.round(
    (billingCycle === 'yearly' ? Number(plan.price_yearly ?? plan.price_monthly) : Number(plan.price_monthly)) * 100
  );
  if (amountTotal != null && expectedCents > 0 && amountTotal < expectedCents) {
    throw new Error(`Amount mismatch: got ${amountTotal}, expected >= ${expectedCents}`);
  }

  const { data: userRow } = await supabase.from('users').select('id').eq('id', userId).maybeSingle();
  if (!userRow) {
    throw new Error('User not found for metadata.user_id');
  }

  const now = new Date();
  const periodEnd = new Date(now);
  if (billingCycle === 'yearly') {
    periodEnd.setFullYear(periodEnd.getFullYear() + 1);
  } else {
    periodEnd.setMonth(periodEnd.getMonth() + 1);
  }

  const sessionId = session.id as string;
  const paymentIntent = session.payment_intent as string | undefined;

  const { data: subscription, error: subError } = await supabase
    .from('user_subscriptions')
    .insert({
      user_id: userId,
      plan_id: planId,
      status: 'active',
      billing_cycle: billingCycle,
      current_period_start: now.toISOString(),
      current_period_end: periodEnd.toISOString(),
      payment_provider: 'stripe',
      payment_method_id: paymentIntent ?? sessionId,
      provider_payment_id: sessionId,
    })
    .select()
    .single();

  if (subError) {
    throw new Error(`Failed to create subscription: ${subError.message}`);
  }

  await supabase
    .from('users')
    .update({
      plan_type: planName || plan.name,
      subscription_status: 'active',
      expiry_date: periodEnd.toISOString(),
    })
    .eq('id', userId);

  await supabase.from('payments').insert({
    user_id: userId,
    subscription_id: subscription.id,
    amount: amountTotal != null ? amountTotal / 100 : plan.price_monthly,
    currency: 'brl',
    status: 'succeeded',
    payment_method: 'card',
    payment_provider: 'stripe',
    provider_payment_id: paymentIntent ?? sessionId,
    paid_at: now.toISOString(),
    metadata: { stripe_session_id: sessionId, plan_id: planId },
  });
}

async function handleSubscriptionLifecycle(
  supabase: ReturnType<typeof createClient>,
  subscription: Record<string, unknown>,
  eventType: string
) {
  const stripeSubId = subscription.id as string;
  const stripeStatus = subscription.status as string;

  const { data: subData } = await supabase
    .from('user_subscriptions')
    .select('user_id, id')
    .or(`payment_method_id.eq.${stripeSubId},provider_payment_id.eq.${stripeSubId}`)
    .maybeSingle();

  if (!subData) return;

  const status =
    stripeStatus === 'active'
      ? 'active'
      : stripeStatus === 'canceled'
        ? 'canceled'
        : 'expired';

  await supabase.from('user_subscriptions').update({ status }).eq('id', subData.id);

  if (eventType === 'customer.subscription.deleted' || status !== 'active') {
    await supabase
      .from('users')
      .update({ subscription_status: status === 'canceled' ? 'expired' : status })
      .eq('id', subData.user_id);
  }
}

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}
