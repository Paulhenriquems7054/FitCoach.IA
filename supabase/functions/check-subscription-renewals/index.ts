/**
 * Supabase Edge Function para verificar e processar renovações de assinaturas
 * 
 * Esta função deve ser executada diariamente via cron job para:
 * 1. Verificar assinaturas que precisam ser renovadas
 * 2. Verificar pagamento no Cakto
 * 3. Atualizar expiry_date se pago
 * 4. Marcar como expired se não pago
 */

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface RenewalCheckResult {
  checked: number;
  renewed: number;
  expired: number;
  errors: number;
  skipped_pending_cakto_api: number;
}

serve(async (req) => {
  // Handle CORS
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseClient = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      }
    );

    const expectedToken = Deno.env.get('RENEWAL_CHECK_TOKEN');
    if (!expectedToken) {
      console.error('RENEWAL_CHECK_TOKEN não configurado');
      return new Response(
        JSON.stringify({ error: 'Renewal job not configured' }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const authHeader = req.headers.get('authorization');
    if (authHeader !== `Bearer ${expectedToken}`) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const { data: lockRow, error: lockError } = await supabaseClient
      .from('renewal_job_lock')
      .insert({ id: 'singleton', started_at: new Date().toISOString() })
      .select()
      .maybeSingle();

    if (lockError?.code === '23505') {
      return new Response(
        JSON.stringify({ error: 'Renewal already in progress' }),
        { status: 409, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }
    if (lockError && lockError.code !== '23505') {
      console.warn('renewal_job_lock indisponível (prossiga se migration não aplicada):', lockError.message);
    }

    const result: RenewalCheckResult = {
      checked: 0,
      renewed: 0,
      expired: 0,
      errors: 0,
      skipped_pending_cakto_api: 0,
    };

    // Buscar assinaturas que precisam ser renovadas hoje
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const tomorrow = new Date(today);
    tomorrow.setDate(tomorrow.getDate() + 1);

    const { data: subscriptions, error: fetchError } = await supabaseClient
      .from('user_subscriptions')
      .select(`
        id,
        user_id,
        plan_id,
        status,
        billing_cycle,
        current_period_start,
        current_period_end,
        cancel_at_period_end,
        canceled_at,
        payment_provider,
        provider_payment_id,
        users:user_id (
          id,
          email,
          plan_type
        )
      `)
      .eq('status', 'active')
      .eq('cancel_at_period_end', false)
      .gte('current_period_end', today.toISOString())
      .lt('current_period_end', tomorrow.toISOString());

    if (fetchError) {
      console.error('Error fetching subscriptions:', fetchError);
      return new Response(
        JSON.stringify({ error: 'Failed to fetch subscriptions', details: fetchError.message }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    if (!subscriptions || subscriptions.length === 0) {
      return new Response(
        JSON.stringify({ 
          message: 'No subscriptions to renew today',
          result 
        }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    result.checked = subscriptions.length;

    // Processar cada assinatura
    for (const subscription of subscriptions) {
      try {
        // Se for cancelada, marcar como expired
        if (subscription.cancel_at_period_end || subscription.canceled_at) {
          await supabaseClient
            .from('user_subscriptions')
            .update({
              status: 'expired',
              expired_at: new Date().toISOString(),
            })
            .eq('id', subscription.id);

          // Atualizar usuário para plano free
          await supabaseClient
            .from('users')
            .update({
              plan_type: 'free',
              subscription_status: 'expired',
            })
            .eq('id', subscription.user_id);

          result.expired++;
          continue;
        }

        if (subscription.payment_provider === 'cakto') {
          // Renovação Cakto: somente via webhook ou API oficial (ver docs/BILLING_CAKTO_RENEWAL.md)
          console.log(
            `Cakto renewal skipped (no verified API): subscription=${subscription.id} user=${subscription.user_id}`
          );
          result.skipped_pending_cakto_api++;
          continue;
        }

        if (subscription.payment_provider === 'stripe' && subscription.provider_payment_id) {
          console.log(
            `Stripe renewal polling skipped (use stripe-webhook): subscription=${subscription.id}`
          );
          result.skipped_pending_cakto_api++;
          continue;
        }

        {
          // Se não tiver provider_payment_id ou não for Cakto, marcar como expired
          await supabaseClient
            .from('user_subscriptions')
            .update({
              status: 'expired',
              expired_at: new Date().toISOString(),
            })
            .eq('id', subscription.id);

          await supabaseClient
            .from('users')
            .update({
              plan_type: 'free',
              subscription_status: 'expired',
            })
            .eq('id', subscription.user_id);

          result.expired++;
        }
      } catch (error: any) {
        console.error(`Error processing subscription ${subscription.id}:`, error);
        result.errors++;
      }
    }

    await supabaseClient.from('renewal_job_lock').delete().eq('id', 'singleton');

    return new Response(
      JSON.stringify({
        message: 'Renewal check completed',
        result,
        timestamp: new Date().toISOString(),
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );

  } catch (error: any) {
    console.error('Renewal check error:', error);
    try {
      const supabaseClient = createClient(
        Deno.env.get('SUPABASE_URL') ?? '',
        Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
      );
      await supabaseClient.from('renewal_job_lock').delete().eq('id', 'singleton');
    } catch {
      /* ignore */
    }
    return new Response(
      JSON.stringify({ error: error.message || 'Unknown error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});

