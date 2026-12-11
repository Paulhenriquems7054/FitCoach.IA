-- ============================================================================
-- FitCoach.IA — Remediação auditoria 010/011 (Fase 1)
-- Depende de: 010_billing_security_phase1.sql, 011_phase1_gap_closure.sql
-- NÃO aplicar no Hosted até validação em staging.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Trigger: proteção ampliada de billing/créditos + trusted mutation vinculada ao uid
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
    trusted_kind TEXT := current_setting('app.trusted_billing_mutation', true);
    trusted_uid TEXT := current_setting('app.billing_trusted_uid', true);
    billing_changed BOOLEAN := FALSE;
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF trusted_kind IN ('redeem_master', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server')
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        RETURN NEW;
    END IF;

    billing_changed := (
        NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
        OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
        OR NEW.expiry_date IS DISTINCT FROM OLD.expiry_date
        OR NEW.gym_id IS DISTINCT FROM OLD.gym_id
        OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
        OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
        OR NEW.academy_id IS DISTINCT FROM OLD.academy_id
        OR NEW.is_gym_managed IS DISTINCT FROM OLD.is_gym_managed
        OR NEW.ai_subscription_status IS DISTINCT FROM OLD.ai_subscription_status
        OR NEW.ai_plan_type IS DISTINCT FROM OLD.ai_plan_type
        OR NEW.ai_trial_start_at IS DISTINCT FROM OLD.ai_trial_start_at
        OR NEW.ai_trial_end_at IS DISTINCT FROM OLD.ai_trial_end_at
        OR NEW.subscription_active IS DISTINCT FROM OLD.subscription_active
        OR NEW.trial_active IS DISTINCT FROM OLD.trial_active
        OR NEW.trial_expires_at IS DISTINCT FROM OLD.trial_expires_at
        OR NEW.role IS DISTINCT FROM OLD.role
        OR NEW.voice_daily_limit_seconds IS DISTINCT FROM OLD.voice_daily_limit_seconds
        OR NEW.voice_used_today_seconds IS DISTINCT FROM OLD.voice_used_today_seconds
        OR NEW.voice_balance_upsell IS DISTINCT FROM OLD.voice_balance_upsell
        OR NEW.boost_minutes_balance IS DISTINCT FROM OLD.boost_minutes_balance
        OR NEW.boost_expires_at IS DISTINCT FROM OLD.boost_expires_at
        OR NEW.saldo_voz_extra IS DISTINCT FROM OLD.saldo_voz_extra
        OR NEW.text_msg_count_today IS DISTINCT FROM OLD.text_msg_count_today
        OR NEW.last_usage_date IS DISTINCT FROM OLD.last_usage_date
        OR NEW.last_msg_date IS DISTINCT FROM OLD.last_msg_date
    );

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- redeem_master_code: admin somente por owner_id verificável
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.redeem_master_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    comp RECORD;
    used_licenses INTEGER;
    v_gym_role TEXT := 'student';
    v_is_admin BOOLEAN := false;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT id, name, email, owner_id, max_licenses, plan_type
    INTO comp
    FROM companies
    WHERE master_code = upper(trim(p_code)) AND status = 'active'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'invalid_master_code';
    END IF;

    SELECT public.get_active_licenses_count(comp.id) INTO used_licenses;
    IF used_licenses >= comp.max_licenses THEN
        RAISE EXCEPTION 'no_licenses';
    END IF;

    IF comp.owner_id = uid THEN
        v_gym_role := 'admin';
        v_is_admin := true;
    ELSE
        IF EXISTS (SELECT 1 FROM company_licenses WHERE company_id = comp.id AND user_id = uid AND status = 'active') THEN
            RETURN jsonb_build_object('ok', true, 'companyId', comp.id, 'isAdmin', v_is_admin, 'alreadyLinked', true);
        END IF;
        INSERT INTO company_licenses (company_id, user_id, status, activated_at)
        VALUES (comp.id, uid, 'active', NOW());
    END IF;

    IF comp.owner_id IS NULL AND v_is_admin THEN
        UPDATE companies SET owner_id = uid WHERE id = comp.id AND owner_id IS NULL;
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    UPDATE users
    SET
        gym_id = comp.id::text,
        academy_id = comp.id::text,
        gym_role = v_gym_role,
        tenant_role = CASE WHEN v_gym_role = 'admin' THEN 'admin_academy' ELSE 'student' END,
        is_gym_managed = true,
        plan_type = COALESCE(comp.plan_type, plan_type),
        updated_at = NOW()
    WHERE id = uid;

    RETURN jsonb_build_object('ok', true, 'companyId', comp.id, 'isAdmin', v_is_admin);
END;
$$;

-- ---------------------------------------------------------------------------
-- RPCs 011: trusted uid nos updates de users
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.activate_b2b_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    row RECORD;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT *
    INTO row
    FROM b2b_codes
    WHERE code = upper(trim(p_code))
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'not_found';
    END IF;

    IF row.status <> 'active' OR (row.expires_at IS NOT NULL AND row.expires_at < NOW()) THEN
        RAISE EXCEPTION 'invalid_code';
    END IF;

    IF row.current_activations >= row.max_activations THEN
        RAISE EXCEPTION 'exhausted';
    END IF;

    IF EXISTS (SELECT 1 FROM b2b_code_activations WHERE code_id = row.id AND user_id = uid) THEN
        RAISE EXCEPTION 'already_activated';
    END IF;

    INSERT INTO b2b_code_activations (code_id, user_id, activated_at)
    VALUES (row.id, uid, NOW());

    UPDATE b2b_codes
    SET current_activations = current_activations + 1, updated_at = NOW()
    WHERE id = row.id;

    PERFORM set_config('app.trusted_billing_mutation', 'b2b_code', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    UPDATE users
    SET
        plan_type = row.plan_type,
        gym_id = row.business_id::text,
        gym_role = 'student',
        is_gym_managed = true,
        subscription_status = 'active',
        updated_at = NOW()
    WHERE id = uid;

    RETURN jsonb_build_object('ok', true, 'planType', row.plan_type);
END;
$$;

CREATE OR REPLACE FUNCTION public.apply_paid_recharge(p_recharge_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    r RECORD;
    now_ts TIMESTAMPTZ := NOW();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT *
    INTO r
    FROM recharges
    WHERE id = p_recharge_id AND user_id = uid
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'recharge_not_found';
    END IF;

    IF r.payment_status IS DISTINCT FROM 'paid' THEN
        RAISE EXCEPTION 'payment_not_confirmed';
    END IF;

    IF r.status NOT IN ('pending', 'active') THEN
        RAISE EXCEPTION 'invalid_recharge_state';
    END IF;

    IF r.used_at IS NOT NULL THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    IF r.recharge_type = 'turbo' THEN
        UPDATE users
        SET boost_minutes_balance = COALESCE(boost_minutes_balance, 0) + COALESCE(r.quantity, 30),
            boost_expires_at = now_ts + INTERVAL '24 hours'
        WHERE id = uid;
    ELSIF r.recharge_type IN ('voice_bank', 'reserve') THEN
        UPDATE users
        SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + COALESCE(r.quantity, 100) * 60
        WHERE id = uid;
    ELSIF r.recharge_type = 'pass_libre' THEN
        UPDATE recharges SET status = 'expired'
        WHERE user_id = uid AND recharge_type = 'pass_libre' AND status = 'active' AND id <> r.id;
    END IF;

    UPDATE recharges
    SET status = 'active',
        used_at = now_ts,
        expires_at = COALESCE(r.expires_at, CASE WHEN r.recharge_type = 'turbo' THEN now_ts + INTERVAL '24 hours' WHEN r.recharge_type = 'pass_libre' THEN now_ts + INTERVAL '30 days' ELSE NULL END)
    WHERE id = r.id;

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- ---------------------------------------------------------------------------
-- issue_b2b_code: idempotência por transação Cakto
-- (requer 009b_b2b_codes_baseline ou schema legado de pagamentos)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'b2b_codes'
    ) THEN
        RAISE EXCEPTION 'Tabela public.b2b_codes ausente — aplique supabase/migrations/009b_b2b_codes_baseline.sql antes da 012';
    END IF;
END $$;

ALTER TABLE public.b2b_codes
    ADD COLUMN IF NOT EXISTS cakto_transaction_id TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_b2b_codes_cakto_transaction_unique
    ON public.b2b_codes (cakto_transaction_id)
    WHERE cakto_transaction_id IS NOT NULL AND cakto_transaction_id <> '';

CREATE OR REPLACE FUNCTION public.issue_b2b_code(
    p_business_id UUID,
    p_business_name TEXT,
    p_plan_type TEXT,
    p_payment_id UUID,
    p_max_activations INTEGER,
    p_cakto_transaction_id TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_code TEXT;
    v_try INTEGER := 0;
    row_id UUID;
    existing_id UUID;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_cakto_transaction_id IS NOT NULL AND length(trim(p_cakto_transaction_id)) > 0 THEN
        SELECT id INTO existing_id
        FROM b2b_codes
        WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
        LIMIT 1;
        IF existing_id IS NOT NULL THEN
            RETURN jsonb_build_object('ok', true, 'duplicate', true, 'id', existing_id);
        END IF;
    ELSIF p_payment_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM b2b_codes WHERE payment_id = p_payment_id
    ) THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    LOOP
        v_try := v_try + 1;
        v_code := upper(
            substr(md5(random()::text || clock_timestamp()::text), 1, 3)
            || lpad((floor(random() * 100000)::int)::text, 5, '0')
        );
        EXIT WHEN NOT EXISTS (SELECT 1 FROM b2b_codes WHERE code = v_code);
        IF v_try > 20 THEN
            RAISE EXCEPTION 'code_generation_failed';
        END IF;
    END LOOP;

    INSERT INTO b2b_codes (
        code, business_id, business_name, plan_type, max_activations,
        current_activations, status, payment_id, expires_at, cakto_transaction_id
    ) VALUES (
        v_code, p_business_id, p_business_name, p_plan_type, COALESCE(p_max_activations, 20),
        0, 'active', p_payment_id, NOW() + INTERVAL '365 days', NULLIF(trim(p_cakto_transaction_id), '')
    )
    RETURNING id INTO row_id;

    RETURN jsonb_build_object('ok', true, 'code', v_code, 'id', row_id);
EXCEPTION
    WHEN unique_violation THEN
        IF p_cakto_transaction_id IS NOT NULL THEN
            SELECT id INTO existing_id FROM b2b_codes WHERE cakto_transaction_id = trim(p_cakto_transaction_id);
        END IF;
        RETURN jsonb_build_object('ok', true, 'duplicate', true, 'id', existing_id);
END;
$$;

REVOKE ALL ON FUNCTION public.issue_b2b_code(UUID, TEXT, TEXT, UUID, INTEGER, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.issue_b2b_code(UUID, TEXT, TEXT, UUID, INTEGER, TEXT) TO service_role;

-- ---------------------------------------------------------------------------
-- Recarga Cakto atômica (idempotência + apply)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.register_and_apply_cakto_recharge(
    p_user_id UUID,
    p_recharge_type TEXT,
    p_recharge_name TEXT,
    p_amount_paid NUMERIC,
    p_quantity INTEGER,
    p_cakto_transaction_id TEXT,
    p_cakto_checkout_id TEXT,
    p_valid_until TIMESTAMPTZ,
    p_expires_at TIMESTAMPTZ
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_recharge_id UUID;
    v_apply JSONB;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_cakto_transaction_id IS NULL OR length(trim(p_cakto_transaction_id)) < 1 THEN
        RAISE EXCEPTION 'missing_transaction_id';
    END IF;

    SELECT id INTO v_recharge_id
    FROM recharges
    WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
    LIMIT 1;

    IF v_recharge_id IS NULL THEN
        INSERT INTO recharges (
            user_id, recharge_type, recharge_name, amount_paid, currency, quantity,
            valid_from, valid_until, expires_at, status, payment_status,
            cakto_checkout_id, cakto_transaction_id
        ) VALUES (
            p_user_id, p_recharge_type, p_recharge_name, p_amount_paid, 'BRL', p_quantity,
            NOW(), p_valid_until, p_expires_at, 'pending', 'paid',
            p_cakto_checkout_id, trim(p_cakto_transaction_id)
        )
        RETURNING id INTO v_recharge_id;
    END IF;

    v_apply := public.apply_paid_recharge_service(v_recharge_id);
    RETURN jsonb_build_object('ok', true, 'recharge_id', v_recharge_id, 'apply', v_apply);
EXCEPTION
    WHEN unique_violation THEN
        SELECT id INTO v_recharge_id
        FROM recharges
        WHERE cakto_transaction_id = trim(p_cakto_transaction_id)
        LIMIT 1;
        IF v_recharge_id IS NULL THEN
            RAISE;
        END IF;
        v_apply := public.apply_paid_recharge_service(v_recharge_id);
        RETURN jsonb_build_object('ok', true, 'recharge_id', v_recharge_id, 'duplicate', true, 'apply', v_apply);
END;
$$;

REVOKE ALL ON FUNCTION public.register_and_apply_cakto_recharge(UUID, TEXT, TEXT, NUMERIC, INTEGER, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.register_and_apply_cakto_recharge(UUID, TEXT, TEXT, NUMERIC, INTEGER, TEXT, TEXT, TIMESTAMPTZ, TIMESTAMPTZ) TO service_role;

-- ---------------------------------------------------------------------------
-- RPCs legadas — restringir e validar titularidade
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.increment_voice_balance(
    user_id_param UUID,
    seconds_to_add INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF seconds_to_add IS NULL OR seconds_to_add <= 0 OR seconds_to_add > 864000 THEN
        RAISE EXCEPTION 'invalid_amount';
    END IF;

    UPDATE public.users
    SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + seconds_to_add,
        updated_at = NOW()
    WHERE id = user_id_param;

    RETURN FOUND;
END;
$$;

REVOKE ALL ON FUNCTION public.increment_voice_balance(UUID, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_voice_balance(UUID, INTEGER) TO service_role;

CREATE OR REPLACE FUNCTION public.processar_recarga_paga(
    p_recarga_id UUID,
    p_cakto_transaction_id TEXT
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_aluno_id UUID;
    v_minutos_comprados INTEGER;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    SELECT aluno_id, minutos_comprados
    INTO v_aluno_id, v_minutos_comprados
    FROM public.recargas
    WHERE id = p_recarga_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Recarga não encontrada';
    END IF;

    UPDATE public.recargas
    SET
        status = 'paid',
        cakto_transaction_id = p_cakto_transaction_id,
        data_confirmacao = NOW(),
        updated_at = NOW()
    WHERE id = p_recarga_id;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', v_aluno_id::text, true);

    UPDATE public.users
    SET
        saldo_voz_extra = COALESCE(saldo_voz_extra, 0) + v_minutos_comprados,
        updated_at = NOW()
    WHERE id = v_aluno_id;
END;
$$;

REVOKE ALL ON FUNCTION public.processar_recarga_paga(UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.processar_recarga_paga(UUID, TEXT) TO service_role;

CREATE OR REPLACE FUNCTION public.validate_and_apply_coupon(
    coupon_code TEXT,
    user_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    coupon_record public.coupons%ROWTYPE;
    caller UUID := auth.uid();
BEGIN
    IF caller IS NULL OR caller <> user_id THEN
        RETURN jsonb_build_object('success', false, 'error', 'Não autorizado');
    END IF;

    SELECT * INTO coupon_record
    FROM public.coupons
    WHERE code = upper(trim(coupon_code));

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não encontrado');
    END IF;

    IF NOT coupon_record.is_active THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não está ativo');
    END IF;

    IF coupon_record.current_uses >= coupon_record.max_uses THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom esgotado');
    END IF;

    IF coupon_record.valid_until IS NOT NULL AND coupon_record.valid_until < NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom expirado');
    END IF;

    IF coupon_record.valid_from > NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom ainda não está válido');
    END IF;

    UPDATE public.coupons
    SET current_uses = current_uses + 1,
        updated_at = NOW()
    WHERE id = coupon_record.id;

    PERFORM set_config('app.trusted_billing_mutation', 'coupon_apply', true);
    PERFORM set_config('app.billing_trusted_uid', caller::text, true);

    UPDATE public.users
    SET plan_type = coupon_record.plan_linked,
        subscription_status = 'active',
        updated_at = NOW()
    WHERE id = user_id;

    RETURN jsonb_build_object(
        'success', true,
        'plan', coupon_record.plan_linked,
        'message', 'Cupom aplicado com sucesso'
    );
END;
$$;

REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) TO authenticated;

-- ---------------------------------------------------------------------------
-- start_user_trial: marcar trusted uid ao atualizar users (futuro) — trial só em user_subscriptions hoje
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.apply_paid_recharge_service(p_recharge_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    r RECORD;
    now_ts TIMESTAMPTZ := NOW();
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    SELECT *
    INTO r
    FROM recharges
    WHERE id = p_recharge_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'recharge_not_found';
    END IF;

    IF r.payment_status IS DISTINCT FROM 'paid' THEN
        RAISE EXCEPTION 'payment_not_confirmed';
    END IF;

    IF r.status NOT IN ('pending', 'active') THEN
        RAISE EXCEPTION 'invalid_recharge_state';
    END IF;

    IF r.used_at IS NOT NULL THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);
    PERFORM set_config('app.billing_trusted_uid', r.user_id::text, true);

    IF r.recharge_type = 'turbo' THEN
        UPDATE users
        SET boost_minutes_balance = COALESCE(boost_minutes_balance, 0) + COALESCE(r.quantity, 30),
            boost_expires_at = now_ts + INTERVAL '24 hours'
        WHERE id = r.user_id;
    ELSIF r.recharge_type IN ('voice_bank', 'reserve') THEN
        UPDATE users
        SET voice_balance_upsell = COALESCE(voice_balance_upsell, 0) + COALESCE(r.quantity, 100) * 60
        WHERE id = r.user_id;
    ELSIF r.recharge_type = 'pass_libre' THEN
        UPDATE recharges SET status = 'expired'
        WHERE user_id = r.user_id AND recharge_type = 'pass_libre' AND status = 'active' AND id <> r.id;
    END IF;

    UPDATE recharges
    SET status = 'active',
        used_at = now_ts,
        expires_at = COALESCE(r.expires_at, CASE WHEN r.recharge_type = 'turbo' THEN now_ts + INTERVAL '24 hours' WHEN r.recharge_type = 'pass_libre' THEN now_ts + INTERVAL '30 days' ELSE NULL END)
    WHERE id = r.id;

    RETURN jsonb_build_object('ok', true);
END;
$$;

-- Dropar assinatura antiga de issue_b2b_code (5 parâmetros) se existir
DROP FUNCTION IF EXISTS public.issue_b2b_code(UUID, TEXT, TEXT, UUID, INTEGER);

CREATE OR REPLACE FUNCTION public.start_user_trial()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    monthly_plan RECORD;
    trial_end TIMESTAMPTZ;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    IF EXISTS (
        SELECT 1 FROM user_subscriptions
        WHERE user_id = uid AND status IN ('active', 'trialing')
    ) THEN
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
        user_id, plan_id, status, billing_cycle,
        current_period_start, current_period_end, cancel_at_period_end
    ) VALUES (
        uid, monthly_plan.id, 'trialing', 'trial',
        NOW(), trial_end, TRUE
    );

    RETURN jsonb_build_object('ok', true, 'trial_end', trial_end, 'plan', monthly_plan.name);
END;
$$;
