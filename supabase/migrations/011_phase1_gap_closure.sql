-- ============================================================================
-- FitCoach.IA — Fase 1 (lacunas): master code, B2B, recargas
-- NÃO aplicar automaticamente no Supabase Hosted.
-- ============================================================================

-- Permitir mutações confiáveis via RPC/webhook no trigger de users (migration 010)
CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF current_setting('app.trusted_billing_mutation', true) IN ('redeem_master', 'b2b_code', 'webhook', 'recharge_apply') THEN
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

-- ---------------------------------------------------------------------------
-- Companies: impedir SELECT amplo por master_code (validação só via RPC)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'companies') THEN
        EXECUTE 'DROP POLICY IF EXISTS "Public validate master code" ON public.companies';
    END IF;
END $$;

CREATE OR REPLACE FUNCTION public.validate_master_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    comp RECORD;
    used_licenses INTEGER;
BEGIN
  IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'invalid_code');
  END IF;

  SELECT id, name, status, max_licenses, plan_type
  INTO comp
  FROM companies
  WHERE master_code = upper(trim(p_code)) AND status = 'active'
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'not_found');
  END IF;

  SELECT public.get_active_licenses_count(comp.id) INTO used_licenses;

  IF used_licenses >= comp.max_licenses THEN
    RETURN jsonb_build_object('isValid', false, 'error', 'no_licenses');
  END IF;

  RETURN jsonb_build_object(
    'isValid', true,
    'company', jsonb_build_object(
      'id', comp.id,
      'name', comp.name,
      'planType', comp.plan_type,
      'status', comp.status,
      'licensesUsed', used_licenses,
      'maxLicenses', comp.max_licenses
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.validate_master_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_master_code(TEXT) TO authenticated;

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
    v_email TEXT;
    comp_email TEXT;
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

    SELECT email INTO v_email FROM auth.users WHERE id = uid;
    comp_email := lower(trim(comp.email));

    IF comp.owner_id = uid OR (v_email IS NOT NULL AND comp_email IS NOT NULL AND lower(v_email) = comp_email) THEN
        v_gym_role := 'admin';
        v_is_admin := true;
        IF comp.owner_id IS NULL THEN
            UPDATE companies SET owner_id = uid WHERE id = comp.id;
        END IF;
    ELSE
        IF EXISTS (SELECT 1 FROM company_licenses WHERE company_id = comp.id AND user_id = uid AND status = 'active') THEN
            RETURN jsonb_build_object('ok', true, 'companyId', comp.id, 'isAdmin', v_is_admin, 'alreadyLinked', true);
        END IF;
        INSERT INTO company_licenses (company_id, user_id, status, activated_at)
        VALUES (comp.id, uid, 'active', NOW());
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);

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

REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.redeem_master_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- B2B codes
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'b2b_codes') THEN
        EXECUTE 'ALTER TABLE public.b2b_codes ENABLE ROW LEVEL SECURITY';
        EXECUTE 'DROP POLICY IF EXISTS "b2b_codes_no_direct_access" ON public.b2b_codes';
        EXECUTE 'CREATE POLICY "b2b_codes_business_read" ON public.b2b_codes FOR SELECT USING (business_id = auth.uid())';
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'b2b_code_activations') THEN
        EXECUTE 'ALTER TABLE public.b2b_code_activations ENABLE ROW LEVEL SECURITY';
        EXECUTE 'CREATE POLICY "b2b_activations_own_read" ON public.b2b_code_activations FOR SELECT USING (user_id = auth.uid())';
    END IF;
END $$;

CREATE OR REPLACE FUNCTION public.preview_b2b_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    row RECORD;
BEGIN
    SELECT id, status, expires_at, max_activations, current_activations, plan_type
    INTO row
    FROM b2b_codes
    WHERE code = upper(trim(p_code))
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('valid', false, 'error', 'not_found');
    END IF;

    IF row.status <> 'active' THEN
        RETURN jsonb_build_object('valid', false, 'error', 'inactive');
    END IF;

    IF row.expires_at IS NOT NULL AND row.expires_at < NOW() THEN
        RETURN jsonb_build_object('valid', false, 'error', 'expired');
    END IF;

    IF row.current_activations >= row.max_activations THEN
        RETURN jsonb_build_object('valid', false, 'error', 'exhausted');
    END IF;

    RETURN jsonb_build_object('valid', true, 'planType', row.plan_type);
END;
$$;

REVOKE ALL ON FUNCTION public.preview_b2b_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.preview_b2b_code(TEXT) TO authenticated;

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

REVOKE ALL ON FUNCTION public.activate_b2b_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.activate_b2b_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- Recargas: cliente não aplica benefícios
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'recharges') THEN
        EXECUTE 'ALTER TABLE public.recharges ENABLE ROW LEVEL SECURITY';
        EXECUTE 'DROP POLICY IF EXISTS "recharges_user_select" ON public.recharges';
        EXECUTE 'CREATE POLICY "recharges_user_select" ON public.recharges FOR SELECT USING (user_id = auth.uid())';
    END IF;
END $$;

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

    IF r.status = 'active' AND r.used_at IS NOT NULL THEN
        RETURN jsonb_build_object('ok', true, 'duplicate', true);
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'recharge_apply', true);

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

REVOKE ALL ON FUNCTION public.apply_paid_recharge(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.apply_paid_recharge(UUID) TO authenticated;

-- Aplicação de recarga paga pelo webhook (service_role)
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

REVOKE ALL ON FUNCTION public.apply_paid_recharge_service(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.apply_paid_recharge_service(UUID) TO service_role;

-- Emissão de código B2B somente após pagamento (webhook)
CREATE OR REPLACE FUNCTION public.issue_b2b_code(
    p_business_id UUID,
    p_business_name TEXT,
    p_plan_type TEXT,
    p_payment_id UUID,
    p_max_activations INTEGER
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
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_payment_id IS NOT NULL AND EXISTS (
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
        current_activations, status, payment_id, expires_at
    ) VALUES (
        v_code, p_business_id, p_business_name, p_plan_type, COALESCE(p_max_activations, 20),
        0, 'active', p_payment_id, NOW() + INTERVAL '365 days'
    )
    RETURNING id INTO row_id;

    RETURN jsonb_build_object('ok', true, 'code', v_code, 'id', row_id);
END;
$$;

REVOKE ALL ON FUNCTION public.issue_b2b_code(UUID, TEXT, TEXT, UUID, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.issue_b2b_code(UUID, TEXT, TEXT, UUID, INTEGER) TO service_role;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'recharges') THEN
        ALTER TABLE public.recharges DROP CONSTRAINT IF EXISTS recharges_status_check;
        ALTER TABLE public.recharges ADD CONSTRAINT recharges_status_check
            CHECK (status IN ('pending', 'active', 'expired', 'used'));
    END IF;
END $$;
