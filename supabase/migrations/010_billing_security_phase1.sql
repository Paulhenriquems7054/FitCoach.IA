-- ============================================================================
-- FitCoach.IA — Fase 1: Segurança de billing (Cakto + Stripe)
-- NÃO aplicar automaticamente no Hosted — revisar e executar manualmente.
-- Tabela canônica de assinaturas comerciais: public.user_subscriptions
-- Tabela legada paralela: public.subscriptions (migration 001)
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Idempotência Stripe
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.stripe_webhook_events (
    id TEXT PRIMARY KEY,
    event_type TEXT NOT NULL,
    payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    processed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.stripe_webhook_events ENABLE ROW LEVEL SECURITY;
-- Sem políticas para authenticated — somente service_role (bypass RLS).

-- ---------------------------------------------------------------------------
-- Idempotência Cakto (índice único em transaction id quando presente)
-- ---------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_cakto_webhooks_transaction_unique
    ON public.cakto_webhooks (cakto_transaction_id)
    WHERE cakto_transaction_id IS NOT NULL AND cakto_transaction_id <> '';

-- ---------------------------------------------------------------------------
-- Lock simples para job de renovação (concorrência)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.renewal_job_lock (
    id TEXT PRIMARY KEY DEFAULT 'singleton',
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.renewal_job_lock ENABLE ROW LEVEL SECURITY;

-- ---------------------------------------------------------------------------
-- user_subscriptions: remover escrita direta do cliente autenticado
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can create own subscriptions" ON public.user_subscriptions;
DROP POLICY IF EXISTS "Users can update own subscriptions" ON public.user_subscriptions;

-- Mantém leitura da própria assinatura (ajuste se política tiver outro nome no Hosted)
DROP POLICY IF EXISTS "Users can view own subscriptions" ON public.user_subscriptions;
CREATE POLICY "Users can view own subscriptions"
    ON public.user_subscriptions FOR SELECT
    USING (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- subscriptions (billing v2 / legado): remover UPDATE do cliente
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'subscriptions'
    ) THEN
        EXECUTE 'DROP POLICY IF EXISTS "subscriptions_user_update" ON public.subscriptions';
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- payments: INSERT apenas pending pelo próprio usuário; sem UPDATE pelo cliente
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Users can create own payments" ON public.payments;
CREATE POLICY "Users can insert own pending payments"
    ON public.payments FOR INSERT
    WITH CHECK (
        auth.uid() = user_id
        AND status = 'pending'
    );

DROP POLICY IF EXISTS "Users can view own payments" ON public.payments;
CREATE POLICY "Users can view own payments"
    ON public.payments FOR SELECT
    USING (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- Proteção de colunas de billing / privilégio em users (trigger)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF auth.uid() IS NULL THEN
        RETURN NEW;
    END IF;

    IF NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
        OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
        OR NEW.expiry_date IS DISTINCT FROM OLD.expiry_date
        OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
        OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
        OR NEW.academy_id IS DISTINCT FROM OLD.academy_id
        OR NEW.ai_subscription_status IS DISTINCT FROM OLD.ai_subscription_status
        OR NEW.subscription_active IS DISTINCT FROM OLD.subscription_active
        OR NEW.trial_active IS DISTINCT FROM OLD.trial_active
        OR NEW.trial_expires_at IS DISTINCT FROM OLD.trial_expires_at
        OR NEW.role IS DISTINCT FROM OLD.role
    THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
CREATE TRIGGER trg_protect_users_billing_columns
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_users_billing_columns();

-- ---------------------------------------------------------------------------
-- Trial server-side (7 dias) — SECURITY DEFINER
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.start_user_trial()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    monthly_plan RECORD;
    existing_sub RECORD;
    trial_end TIMESTAMPTZ;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT * INTO existing_sub
    FROM user_subscriptions
    WHERE user_id = uid
      AND status IN ('active', 'trialing')
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'subscription_already_active';
    END IF;

    IF EXISTS (
        SELECT 1 FROM user_subscriptions
        WHERE user_id = uid AND status IN ('trialing', 'expired_trial')
    ) THEN
        RAISE EXCEPTION 'trial_already_used';
    END IF;

    SELECT id, name INTO monthly_plan
    FROM subscription_plans
    WHERE name = 'monthly' AND is_active = TRUE
    LIMIT 1;

    IF monthly_plan.id IS NULL THEN
        RAISE EXCEPTION 'trial_plan_not_found';
    END IF;

    trial_end := NOW() + INTERVAL '7 days';

    INSERT INTO user_subscriptions (
        user_id,
        plan_id,
        status,
        billing_cycle,
        current_period_start,
        current_period_end,
        cancel_at_period_end
    ) VALUES (
        uid,
        monthly_plan.id,
        'trialing',
        'trial',
        NOW(),
        trial_end,
        TRUE
    );

  RETURN jsonb_build_object(
    'ok', true,
    'trial_end', trial_end,
    'plan', monthly_plan.name
  );
END;
$$;

REVOKE ALL ON FUNCTION public.start_user_trial() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.start_user_trial() TO authenticated;

COMMENT ON FUNCTION public.start_user_trial IS
    'Inicia trial Premium de 7 dias. Apenas uma vez por usuário. Backend autoritativo.';

-- ---------------------------------------------------------------------------
-- Solicitar cancelamento (sem ativar plano pago no cliente)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.request_subscription_cancel(p_immediate BOOLEAN DEFAULT FALSE)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    sub RECORD;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT * INTO sub
    FROM user_subscriptions
    WHERE user_id = uid AND status IN ('active', 'trialing')
    ORDER BY created_at DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'subscription_not_found';
    END IF;

    IF sub.payment_provider IN ('activation_code', 'master_code', 'promo') AND p_immediate THEN
        UPDATE user_subscriptions
        SET status = 'canceled',
            canceled_at = NOW(),
            cancel_at_period_end = FALSE,
            updated_at = NOW()
        WHERE id = sub.id;
    ELSE
        UPDATE user_subscriptions
        SET cancel_at_period_end = TRUE,
            canceled_at = NOW(),
            updated_at = NOW()
        WHERE id = sub.id;
    END IF;

    RETURN jsonb_build_object('ok', true, 'subscription_id', sub.id);
END;
$$;

REVOKE ALL ON FUNCTION public.request_subscription_cancel(BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.request_subscription_cancel(BOOLEAN) TO authenticated;

CREATE OR REPLACE FUNCTION public.set_cancel_at_period_end(p_subscription_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    UPDATE user_subscriptions
    SET cancel_at_period_end = TRUE,
        updated_at = NOW()
    WHERE id = p_subscription_id AND user_id = uid;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'subscription_not_found';
    END IF;

    RETURN jsonb_build_object('ok', true);
END;
$$;

REVOKE ALL ON FUNCTION public.set_cancel_at_period_end(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.set_cancel_at_period_end(UUID) TO authenticated;
