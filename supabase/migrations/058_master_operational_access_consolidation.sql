-- FitCoach.IA — MASTER-03.3: RPC operacional autoritativa + provision pending_payment sem acesso
-- Depende de: 017, 027/029 (provision), 055–057.
-- LOCAL — não aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- Avaliação operacional centralizada (alinhada a redeem 057 / release)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_company_operational_access(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_row public.companies%ROWTYPE;
  v_kind TEXT;
  v_requires_master_release BOOLEAN;
  v_granted TIMESTAMPTZ;
  v_sub public.user_subscriptions%ROWTYPE;
  v_has_confirmed_pix BOOLEAN;
BEGIN
  IF p_company_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'invalid_company');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'not_found');
  END IF;

  v_kind := lower(trim(coalesce(v_row.address->>'platform_commercial_kind', '')));
  IF v_kind = '' THEN
    v_kind := NULL;
  END IF;

  v_requires_master_release := public.company_requires_explicit_master_release(v_row);

  IF v_row.status IS DISTINCT FROM 'active' THEN
    RETURN jsonb_build_object(
      'ok', true,
      'allowed', false,
      'code', 'company_inactive',
      'commercial_kind', v_kind,
      'requires_explicit_master_release', v_requires_master_release,
      'subscription_id', v_row.subscription_id
    );
  END IF;

  IF NOT public.is_company_payment_allowed(v_row.payment_status) THEN
    RETURN jsonb_build_object(
      'ok', true,
      'allowed', false,
      'code', 'payment_required',
      'commercial_kind', v_kind,
      'requires_explicit_master_release', v_requires_master_release,
      'subscription_id', v_row.subscription_id
    );
  END IF;

  v_has_confirmed_pix := EXISTS (
    SELECT 1
    FROM public.company_payment_records r
    WHERE r.company_id = p_company_id
      AND r.status = 'recorded'
      AND r.confirmed_at IS NOT NULL
  );

  IF v_requires_master_release THEN
    IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'payment_not_confirmed',
        'commercial_kind', v_kind,
        'requires_explicit_master_release', true,
        'has_confirmed_manual_payment', v_has_confirmed_pix,
        'subscription_id', v_row.subscription_id
      );
    END IF;

    IF NOT v_has_confirmed_pix THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'manual_payment_not_confirmed',
        'commercial_kind', v_kind,
        'requires_explicit_master_release', true,
        'has_confirmed_manual_payment', false,
        'subscription_id', v_row.subscription_id
      );
    END IF;

    v_granted := public.company_effective_access_granted_at(v_row);
    IF v_granted IS NULL THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'access_not_released',
        'commercial_kind', v_kind,
        'requires_explicit_master_release', true,
        'has_confirmed_manual_payment', true,
        'subscription_id', v_row.subscription_id
      );
    END IF;
  END IF;

  IF v_row.started_at IS NOT NULL AND v_row.started_at > NOW() THEN
    RETURN jsonb_build_object(
      'ok', true,
      'allowed', false,
      'code', 'contract_not_started',
      'commercial_kind', v_kind,
      'requires_explicit_master_release', v_requires_master_release,
      'has_confirmed_manual_payment', v_has_confirmed_pix,
      'subscription_id', v_row.subscription_id
    );
  END IF;

  IF v_row.expires_at IS NOT NULL AND v_row.expires_at <= NOW() THEN
    RETURN jsonb_build_object(
      'ok', true,
      'allowed', false,
      'code', 'contract_expired',
      'commercial_kind', v_kind,
      'requires_explicit_master_release', v_requires_master_release,
      'has_confirmed_manual_payment', v_has_confirmed_pix,
      'subscription_id', v_row.subscription_id
    );
  END IF;

  IF v_row.subscription_id IS NOT NULL THEN
    SELECT * INTO v_sub
    FROM public.user_subscriptions us
    WHERE us.id = v_row.subscription_id;

    IF NOT FOUND THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'subscription_missing',
        'commercial_kind', v_kind,
        'requires_explicit_master_release', v_requires_master_release,
        'subscription_id', v_row.subscription_id
      );
    END IF;

    IF v_sub.status IS DISTINCT FROM 'active' THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'subscription_inactive',
        'commercial_kind', v_kind,
        'subscription_id', v_row.subscription_id
      );
    END IF;

    IF v_sub.current_period_end IS NOT NULL AND v_sub.current_period_end <= NOW() THEN
      RETURN jsonb_build_object(
        'ok', true,
        'allowed', false,
        'code', 'subscription_expired',
        'commercial_kind', v_kind,
        'subscription_id', v_row.subscription_id
      );
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'ok', true,
    'allowed', true,
    'code', 'operational_ok',
    'commercial_kind', v_kind,
    'requires_explicit_master_release', v_requires_master_release,
    'has_confirmed_manual_payment', CASE WHEN v_requires_master_release THEN v_has_confirmed_pix ELSE NULL END,
    'subscription_id', v_row.subscription_id,
    'payment_origin_legacy', (v_kind IS NULL AND v_row.cakto_transaction_id IS NOT NULL)
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'check_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.check_company_operational_access(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.check_company_operational_access(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.check_company_operational_access(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_company_operational_access(UUID) TO service_role;

COMMENT ON FUNCTION public.check_company_operational_access(UUID) IS
  'MASTER-03.3: gate operacional autoritativo (pending_payment + assinatura vinculada). Não expõe registros financeiros.';

-- ---------------------------------------------------------------------------
-- Provision: pending_payment nasce inativo (sem acesso operacional)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.provision_company_for_platform_super_admin(p_payload JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_name TEXT := trim(p_payload->>'name');
  v_email TEXT := lower(trim(p_payload->>'email'));
  v_phone TEXT := nullif(trim(p_payload->>'phone'), '');
  v_cnpj TEXT := nullif(trim(p_payload->>'cnpj'), '');
  v_plan TEXT := p_payload->>'plan_type';
  v_responsible TEXT := nullif(trim(p_payload->>'responsible_name'), '');
  v_kind TEXT := lower(trim(coalesce(nullif(p_payload->>'commercial_kind', ''), 'pending_payment')));
  v_days INT;
  v_max INT;
  v_plan_max INT;
  v_plan_display TEXT;
  v_payment TEXT;
  v_status TEXT := 'active';
  v_gym_active BOOLEAN := true;
  v_master TEXT;
  v_join TEXT;
  v_expires TIMESTAMPTZ;
  v_next_bill TIMESTAMPTZ;
  v_company public.companies%ROWTYPE;
  v_addr JSONB := '{}'::jsonb;
  v_existing UUID;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF v_name IS NULL OR v_name = '' OR v_email IS NULL OR v_email = '' OR v_plan IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  v_days := (p_payload->>'validity_days')::int;

  CASE v_kind
    WHEN 'paid_confirmed' THEN
      v_payment := 'paid';
      v_days := coalesce(v_days, 365);
    WHEN 'pending_payment' THEN
      v_payment := 'pending';
      v_days := coalesce(v_days, 90);
      v_status := 'inactive';
      v_gym_active := false;
    WHEN 'trial' THEN
      v_payment := 'trialing';
      v_days := coalesce(v_days, 14);
    WHEN 'pilot' THEN
      v_payment := 'active';
      v_days := coalesce(v_days, 60);
    WHEN 'courtesy' THEN
      v_payment := 'active';
      v_days := coalesce(v_days, 30);
    ELSE
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_commercial');
  END CASE;

  IF v_days IS NULL OR v_days < 1 OR v_days > 1095 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_validity_days');
  END IF;

  v_expires := NOW() + make_interval(days => v_days);
  v_next_bill := v_expires;

  SELECT c.id INTO v_existing
  FROM public.companies c
  WHERE lower(c.email) = v_email
  LIMIT 1;

  IF v_existing IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'duplicate_email');
  END IF;

  SELECT sp.display_name, (sp.limits->>'max_licenses')::int
  INTO v_plan_display, v_plan_max
  FROM public.subscription_plans sp
  WHERE sp.name = v_plan
  LIMIT 1;

  IF v_plan_display IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'plan_not_found');
  END IF;

  v_max := COALESCE((p_payload->>'max_licenses')::int, v_plan_max);
  IF v_max IS NULL OR v_max < 1 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_licenses');
  END IF;

  v_master := public.generate_master_code();
  v_join := public.allocate_unique_join_code_from_name(v_name);

  v_addr := jsonb_build_object(
    'platform_commercial_kind', v_kind,
    'provisioned_at', to_jsonb(NOW())
  );
  IF v_responsible IS NOT NULL THEN
    v_addr := v_addr || jsonb_build_object('responsible_name', left(v_responsible, 120));
  END IF;

  INSERT INTO public.companies (
    name, email, phone, cnpj, address,
    plan_type, plan_name, max_licenses, master_code,
    join_code, join_code_version,
    status, payment_status,
    monthly_amount, currency,
    started_at, expires_at, next_billing_date
  ) VALUES (
    left(v_name, 200),
    v_email,
    v_phone,
    v_cnpj,
    v_addr,
    v_plan,
    v_plan_display,
    v_max,
    v_master,
    v_join,
    1,
    v_status,
    v_payment,
    COALESCE((p_payload->>'monthly_amount')::numeric, 0),
    'BRL',
    NOW(),
    v_expires,
    v_next_bill
  )
  RETURNING * INTO v_company;

  BEGIN
    INSERT INTO public.gyms (id, name, email, is_active)
    VALUES (v_company.id::text, v_company.name, v_company.email, v_gym_active)
    ON CONFLICT (id) DO UPDATE
    SET is_active = EXCLUDED.is_active, name = EXCLUDED.name, email = EXCLUDED.email;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (v_company.id, uid, 'provision_master', 1);

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_company.id,
    'company_name', v_company.name,
    'join_code', v_company.join_code,
    'master_code', v_company.master_code,
    'plan_type', v_company.plan_type,
    'max_licenses', v_company.max_licenses,
    'email', v_company.email,
    'payment_status', v_company.payment_status,
    'status', v_company.status,
    'commercial_kind', v_kind,
    'expires_at', v_company.expires_at
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'provision_failed');
END;
$$;

COMMENT ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) IS
  'MASTER-03.3: pending_payment provisiona status inactive + gym inativo até release; demais kinds inalterados.';