-- FitCoach.IA — FASE 045: provisionamento Painel Master + join_code mnemônico
-- Pré-requisitos: 022 (join_code), 017 (platform_super_admin), companies, subscription_plans
-- NÃO aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- 1) Regras de comprimento (substitui validação fixa length < 8 em preview/redeem)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.join_code_input_valid(p_norm TEXT)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT p_norm IS NOT NULL
    AND char_length(p_norm) >= 6
    AND char_length(p_norm) <= 32;
$$;

COMMENT ON FUNCTION public.join_code_input_valid(TEXT) IS
  'FASE 045: códigos mnemônicos (ex. SAOLUCAS=7) e legado FC-HEX; mín. 6, máx. 32.';

-- ---------------------------------------------------------------------------
-- 2) Slug determinístico a partir do nome
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.normalize_company_name_join_base(p_name TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  s TEXT;
BEGIN
  IF p_name IS NULL OR trim(p_name) = '' THEN
    RETURN NULL;
  END IF;

  s := translate(
    p_name,
    'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ',
    'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN'
  );
  s := upper(regexp_replace(s, '[^A-Z0-9]', '', 'g'));

  IF s IS NULL OR s = '' THEN
    RETURN NULL;
  END IF;

  IF char_length(s) > 32 THEN
    s := left(s, 32);
  END IF;

  RETURN s;
END;
$$;

COMMENT ON FUNCTION public.normalize_company_name_join_base(TEXT) IS
  'FASE 045: base do join_code (sem sufixo de colisão).';

-- ---------------------------------------------------------------------------
-- 3) Alocação única com sufixo numérico + lock transacional
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.allocate_unique_join_code_from_name(p_name TEXT)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_base TEXT;
  v_candidate TEXT;
  v_n INT := 2;
  v_try INT := 0;
BEGIN
  v_base := public.normalize_company_name_join_base(p_name);
  IF v_base IS NULL OR char_length(v_base) < 1 THEN
    RAISE EXCEPTION 'join_name_normalization_failed';
  END IF;

  WHILE char_length(v_base) < 6 LOOP
    IF char_length(v_base) >= 32 THEN
      EXIT;
    END IF;
    v_base := v_base || '0';
  END LOOP;

  PERFORM pg_advisory_xact_lock(hashtext('join_slug:' || v_base));

  v_candidate := v_base;
  LOOP
  v_try := v_try + 1;
    IF public.join_code_input_valid(v_candidate)
       AND NOT EXISTS (
         SELECT 1 FROM public.companies c
         WHERE c.join_code IS NOT NULL AND upper(trim(c.join_code)) = v_candidate
       )
    THEN
      RETURN v_candidate;
    END IF;

    IF char_length(v_base || v_n::text) > 32 THEN
      v_candidate := left(v_base, 32 - char_length(v_n::text)) || v_n::text;
    ELSE
      v_candidate := v_base || v_n::text;
    END IF;
    v_n := v_n + 1;

    IF v_try > 500 THEN
      RAISE EXCEPTION 'join_code_allocation_exhausted';
    END IF;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.allocate_unique_join_code_from_name(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.allocate_unique_join_code_from_name(TEXT) FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION public.allocate_unique_join_code_from_name(TEXT) TO service_role;

-- ---------------------------------------------------------------------------
-- 4) Preview / redeem — validação de comprimento alinhada (idempotente)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.preview_company_join_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  norm TEXT;
  comp public.companies%ROWTYPE;
  used INT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF public.company_join_rate_limited(uid, 30, 15) THEN
    PERFORM public.log_join_code_attempt(uid, 'rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  norm := public.normalize_join_code(p_code);
  IF NOT public.join_code_input_valid(norm) THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  comp := public.resolve_company_for_join_code(norm);
  IF comp.id IS NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.join_code_revoked_at IS NOT NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.status IS DISTINCT FROM 'active' THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF NOT public.is_company_payment_allowed(comp.payment_status) THEN
    PERFORM public.log_join_code_attempt(uid, 'payment_required');
    RETURN jsonb_build_object('ok', false, 'error', 'payment_required');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'subscription_expired');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_expired');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_licenses cl
    WHERE cl.company_id = comp.id AND cl.user_id = uid AND cl.status = 'active'
  ) THEN
    RETURN jsonb_build_object(
      'ok', true,
      'already_linked', true,
      'error', 'already_linked',
      'company_display_name', left(comp.name, 80)
    );
  END IF;

  used := public.count_company_student_licenses(comp.id);
  IF comp.max_licenses IS NOT NULL AND used >= comp.max_licenses THEN
    PERFORM public.log_join_code_attempt(uid, 'no_available_seats');
    RETURN jsonb_build_object('ok', false, 'error', 'no_available_seats');
  END IF;

  PERFORM public.log_join_code_attempt(uid, 'preview_ok');

  RETURN jsonb_build_object(
    'ok', true,
    'company_display_name', left(comp.name, 80),
    'seats_available', CASE
      WHEN comp.max_licenses IS NULL THEN NULL
      ELSE comp.max_licenses - used
    END
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.redeem_company_join_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  norm TEXT;
  comp public.companies%ROWTYPE;
  used INT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF public.company_join_rate_limited(uid, 10, 15) THEN
    PERFORM public.log_join_code_attempt(uid, 'rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  norm := public.normalize_join_code(p_code);
  IF NOT public.join_code_input_valid(norm) THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.join_code IS NOT NULL
    AND upper(trim(c.join_code)) = norm
  FOR UPDATE;

  IF NOT FOUND THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.join_code_revoked_at IS NOT NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'invalid_code');
    RETURN generic;
  END IF;

  IF comp.status IS DISTINCT FROM 'active' THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF NOT public.is_company_payment_allowed(comp.payment_status) THEN
    PERFORM public.log_join_code_attempt(uid, 'payment_required');
    RETURN jsonb_build_object('ok', false, 'error', 'payment_required');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'subscription_expired');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_expired');
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_licenses cl
    WHERE cl.company_id = comp.id AND cl.user_id = uid AND cl.status = 'active'
  ) THEN
    PERFORM public.log_join_code_attempt(uid, 'already_linked');
    RETURN jsonb_build_object(
      'ok', true,
      'error', 'already_linked',
      'company_id', comp.id
    );
  END IF;

  used := public.count_company_student_licenses(comp.id);
  IF comp.max_licenses IS NOT NULL AND used >= comp.max_licenses THEN
    PERFORM public.log_join_code_attempt(uid, 'no_available_seats');
    RETURN jsonb_build_object('ok', false, 'error', 'no_available_seats');
  END IF;

  INSERT INTO public.company_licenses (company_id, user_id, status, seat_role, activated_at)
  VALUES (comp.id, uid, 'active', 'student', NOW())
  ON CONFLICT ON CONSTRAINT unique_user_company DO UPDATE
  SET status = 'active',
      seat_role = 'student',
      activated_at = COALESCE(public.company_licenses.activated_at, NOW()),
      updated_at = NOW()
  WHERE public.company_licenses.status IS DISTINCT FROM 'active';

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (comp.id, uid, 'student', 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET status = 'active',
      role = 'student',
      updated_at = NOW();

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_join', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users u
  SET
    academias_id = comp.id::text,
    gym_id = COALESCE(u.gym_id, comp.id::text),
    academy_id = COALESCE(u.academy_id, comp.id::text),
    tenant_role = CASE
      WHEN u.tenant_role IN ('personal', 'personal_trainer') THEN u.tenant_role
      ELSE COALESCE(u.tenant_role, 'student')
    END,
    updated_at = NOW()
  WHERE u.id = uid;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'redeem_ok', comp.join_code_version);

  PERFORM public.log_join_code_attempt(uid, 'redeem_ok');

  used := public.count_company_student_licenses(comp.id);

  RETURN jsonb_build_object(
    'ok', true,
    'error', 'success',
    'company_id', comp.id,
    'seats_remaining', CASE
      WHEN comp.max_licenses IS NULL THEN NULL
      ELSE comp.max_licenses - used
    END
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- 5) Provisionamento Super Admin (transacional)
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
  v_max INT;
  v_plan_max INT;
  v_plan_display TEXT;
  v_master TEXT;
  v_join TEXT;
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

  SELECT c.id INTO v_existing
  FROM public.companies c
  WHERE lower(c.email) = v_email
  LIMIT 1;

  IF v_existing IS NOT NULL THEN
    RETURN jsonb_build_object(
      'ok', false,
      'error', 'duplicate_email',
      'company_id', v_existing
    );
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

  IF v_responsible IS NOT NULL THEN
    v_addr := jsonb_build_object('responsible_name', left(v_responsible, 120));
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
    CASE WHEN v_addr = '{}'::jsonb THEN NULL ELSE v_addr END,
    v_plan,
    v_plan_display,
    v_max,
    v_master,
    v_join,
    1,
    'active',
    COALESCE(nullif(p_payload->>'payment_status', ''), 'paid'),
    COALESCE((p_payload->>'monthly_amount')::numeric, 0),
    'BRL',
    NOW(),
    NOW() + interval '30 days',
    NOW() + interval '30 days'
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
    'email', v_company.email
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'provision_failed', 'detail', SQLERRM);
END;
$$;

REVOKE ALL ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) TO authenticated;

-- service_role pode alocar slug em webhooks futuros opcionais
GRANT EXECUTE ON FUNCTION public.allocate_unique_join_code_from_name(TEXT) TO service_role;

COMMENT ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) IS
  'FASE 045: cria companies + join_code mnemônico; exige platform_super_admin.';

-- ---------------------------------------------------------------------------
-- 6) Troca explícita de código (somente Super Admin)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.rotate_company_join_code_platform_super_admin(
  p_company_id UUID,
  p_confirm BOOLEAN DEFAULT false
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
  v_new TEXT;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_confirm IS DISTINCT FROM true THEN
    RETURN jsonb_build_object('ok', false, 'error', 'confirmation_required');
  END IF;

  SELECT * INTO comp FROM public.companies WHERE id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  v_new := public.allocate_unique_join_code_from_name(comp.name);

  UPDATE public.companies
  SET join_code = v_new,
      join_code_version = join_code_version + 1,
      join_code_rotated_at = NOW(),
      join_code_revoked_at = NULL,
      updated_at = NOW()
  WHERE id = p_company_id;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (p_company_id, uid, 'platform_super_rotate', (SELECT join_code_version FROM public.companies WHERE id = p_company_id));

  RETURN jsonb_build_object(
    'ok', true,
    'join_code', v_new,
    'join_code_version', (SELECT join_code_version FROM public.companies WHERE id = p_company_id),
    'message', 'Vínculos já ativos permanecem; o código anterior deixa de funcionar para novas adesões.'
  );
END;
$$;

REVOKE ALL ON FUNCTION public.rotate_company_join_code_platform_super_admin(UUID, BOOLEAN) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.rotate_company_join_code_platform_super_admin(UUID, BOOLEAN) FROM anon;
GRANT EXECUTE ON FUNCTION public.rotate_company_join_code_platform_super_admin(UUID, BOOLEAN) TO authenticated;

COMMENT ON FUNCTION public.rotate_company_join_code_platform_super_admin(UUID, BOOLEAN) IS
  'FASE 045: troca join_code derivado do nome atual; não remove licenças existentes.';