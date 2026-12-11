-- FitCoach.IA — FASE 046: claim do proprietário + provisionamento comercial
-- Depende de: 022, 023b, 026 (recomendado)
-- NÃO aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- 1) redeem_master_code — JSONB, anti-apropriação, idempotente para o owner
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.redeem_master_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
  v_email TEXT;
  comp_email TEXT;
  v_norm TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  v_norm := upper(trim(p_code));
  IF v_norm IS NULL OR char_length(v_norm) < 4 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_code');
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.master_code = v_norm AND c.status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_code');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id = uid THEN
    PERFORM public._redeem_master_code_apply(uid, comp);
    RETURN jsonb_build_object(
      'ok', true,
      'error', 'already_owner',
      'company_id', comp.id,
      'company_name', left(comp.name, 80)
    );
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM uid THEN
    RETURN jsonb_build_object('ok', false, 'error', 'owner_already_claimed');
  END IF;

  SELECT u.email INTO v_email FROM auth.users u WHERE u.id = uid;
  comp_email := lower(trim(comp.email));

  IF v_email IS NULL OR comp_email IS NULL OR lower(trim(v_email)) <> comp_email THEN
    RETURN jsonb_build_object('ok', false, 'error', 'email_mismatch');
  END IF;

  UPDATE public.companies
  SET owner_id = uid, updated_at = NOW()
  WHERE id = comp.id;

  SELECT * INTO comp FROM public.companies WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(uid, comp);

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'master_owner_claim', COALESCE(comp.join_code_version, 1));

  RETURN jsonb_build_object(
    'ok', true,
    'error', 'success',
    'company_id', comp.id,
    'company_name', left(comp.name, 80)
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'claim_failed');
END;
$$;

-- Helper interno (sem GRANT ao cliente)
CREATE OR REPLACE FUNCTION public._redeem_master_code_apply(p_uid UUID, comp public.companies)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  UPDATE public.users u
  SET
    gym_id = comp.id::text,
    academy_id = comp.id::text,
    academias_id = comp.id::text,
    gym_role = 'admin',
    tenant_role = 'admin_academy',
    is_gym_managed = true,
    plan_type = COALESCE(comp.plan_type, u.plan_type),
    updated_at = NOW()
  WHERE u.id = p_uid;

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (comp.id, p_uid, 'owner', 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET role = 'owner',
      status = 'active',
      consumes_seat = false,
      updated_at = NOW();
END;
$$;

REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM anon, authenticated;

COMMENT ON FUNCTION public.redeem_master_code(TEXT) IS
  'FASE 046: claim de proprietário; e-mail auth = companies.email; master_code permanece reutilizável pelo owner.';

-- ---------------------------------------------------------------------------
-- 2) provision_company — situação comercial explícita (sem paid automático)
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
    'active',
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
    VALUES (v_company.id::text, v_company.name, v_company.email, true)
    ON CONFLICT (id) DO NOTHING;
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
  'FASE 046: provisionamento com commercial_kind e validity_days; pending_payment é o default lógico.';