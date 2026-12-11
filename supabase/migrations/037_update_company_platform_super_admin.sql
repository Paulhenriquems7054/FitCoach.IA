-- FitCoach.IA — Edição de academias pelo Super Admin (Painel Master)
-- Depende de: 017 (platform_super_admin), 036 (listagem). LOCAL — SQL Editor.

CREATE OR REPLACE FUNCTION public.update_company_for_platform_super_admin(p_payload JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := (p_payload->>'company_id')::uuid;
  v_name TEXT;
  v_email TEXT;
  v_phone TEXT;
  v_cnpj TEXT;
  v_plan TEXT;
  v_max INT;
  v_status TEXT;
  v_payment TEXT;
  v_days INT;
  v_plan_display TEXT;
  v_plan_max INT;
  v_row public.companies%ROWTYPE;
  v_other UUID;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = cid;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  v_name := coalesce(nullif(trim(p_payload->>'name'), ''), v_row.name);
  v_email := lower(coalesce(nullif(trim(p_payload->>'email'), ''), v_row.email));
  v_phone := CASE WHEN p_payload ? 'phone' THEN nullif(trim(p_payload->>'phone'), '') ELSE v_row.phone END;
  v_cnpj := CASE WHEN p_payload ? 'cnpj' THEN nullif(trim(p_payload->>'cnpj'), '') ELSE v_row.cnpj END;
  v_status := coalesce(nullif(trim(p_payload->>'status'), ''), v_row.status);
  v_payment := coalesce(nullif(trim(p_payload->>'payment_status'), ''), v_row.payment_status);

  IF v_name IS NULL OR v_name = '' OR v_email IS NULL OR v_email = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  IF v_status NOT IN ('active', 'cancelled', 'suspended', 'inactive') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_status');
  END IF;

  IF v_payment NOT IN (
    'paid', 'pending', 'trialing', 'active', 'overdue', 'cancelled', 'failed'
  ) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payment_status');
  END IF;

  SELECT c.id INTO v_other
  FROM public.companies c
  WHERE lower(c.email) = v_email AND c.id <> cid
  LIMIT 1;
  IF v_other IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'duplicate_email');
  END IF;

  IF p_payload ? 'plan_type' AND nullif(trim(p_payload->>'plan_type'), '') IS NOT NULL THEN
    v_plan := trim(p_payload->>'plan_type');
    SELECT sp.display_name, (sp.limits->>'max_licenses')::int
    INTO v_plan_display, v_plan_max
    FROM public.subscription_plans sp
    WHERE sp.name = v_plan
    LIMIT 1;
    IF v_plan_display IS NULL THEN
      RETURN jsonb_build_object('ok', false, 'error', 'plan_not_found');
    END IF;
  ELSE
    v_plan := v_row.plan_type;
    v_plan_display := v_row.plan_name;
    v_plan_max := v_row.max_licenses;
  END IF;

  IF p_payload ? 'max_licenses' THEN
    v_max := (p_payload->>'max_licenses')::int;
    IF v_max IS NULL OR v_max < 1 THEN
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_licenses');
    END IF;
  ELSE
    v_max := v_row.max_licenses;
  END IF;

  v_days := (p_payload->>'validity_days')::int;

  UPDATE public.companies c
  SET
    name = left(v_name, 200),
    email = v_email,
    phone = v_phone,
    cnpj = v_cnpj,
    plan_type = v_plan,
    plan_name = coalesce(v_plan_display, c.plan_name),
    max_licenses = v_max,
    status = v_status,
    payment_status = v_payment,
    expires_at = CASE
      WHEN v_days IS NOT NULL AND v_days >= 1 AND v_days <= 1095
        THEN NOW() + make_interval(days => v_days)
      ELSE c.expires_at
    END,
    next_billing_date = CASE
      WHEN v_days IS NOT NULL AND v_days >= 1 AND v_days <= 1095
        THEN NOW() + make_interval(days => v_days)
      ELSE c.next_billing_date
    END,
    updated_at = NOW()
  WHERE c.id = cid
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g
    SET name = v_row.name, email = v_row.email, is_active = (v_row.status = 'active')
    WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_row.id,
    'name', v_row.name,
    'email', v_row.email,
    'plan_type', v_row.plan_type,
    'plan_name', v_row.plan_name,
    'max_licenses', v_row.max_licenses,
    'status', v_row.status,
    'payment_status', v_row.payment_status,
    'expires_at', v_row.expires_at,
    'join_code', v_row.join_code,
    'master_code', v_row.master_code,
    'owner_id', v_row.owner_id
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'update_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.update_company_for_platform_super_admin(JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_company_for_platform_super_admin(JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.update_company_for_platform_super_admin(JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_company_for_platform_super_admin(JSONB) TO service_role;

COMMENT ON FUNCTION public.update_company_for_platform_super_admin(JSONB) IS
  'Painel Master: atualiza companies (Super Admin). Não altera join_code/master_code.';