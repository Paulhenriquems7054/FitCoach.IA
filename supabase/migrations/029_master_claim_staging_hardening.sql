-- FitCoach.IA — FASE 046.4: staging hardening (após 028)
-- TOCTOU rate limit, retenção, anti-enumeração, papéis profissionais, provision sem SQLERRM (idempotente)
-- NÃO aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- 0) Provision: respostas controladas (reforço se 027 aplicada sem patch local)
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
  'FASE 046.4: provisionamento comercial; erros sem SQLERRM ao caller.';

-- ---------------------------------------------------------------------------
-- 1) Retenção (índice + purge só service_role)
-- ---------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_master_claim_attempts_created_at
  ON public.master_claim_attempts(created_at);

COMMENT ON TABLE public.master_claim_attempts IS
  'Tentativas claim master (sem código). Limites: 15/15min user, 8/15min user+company. Purge: purge_master_claim_attempts().';

CREATE OR REPLACE FUNCTION public.purge_master_claim_attempts(
  p_older_than_days INT DEFAULT 90,
  p_safety_margin_minutes INT DEFAULT 20
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_deleted BIGINT;
  v_cutoff TIMESTAMPTZ;
  v_active_floor TIMESTAMPTZ;
BEGIN
  IF p_older_than_days IS NULL OR p_older_than_days < 1 THEN
    RAISE EXCEPTION 'invalid_retention_days';
  END IF;
  IF p_safety_margin_minutes IS NULL OR p_safety_margin_minutes < 15 THEN
    RAISE EXCEPTION 'invalid_safety_margin';
  END IF;

  v_cutoff := NOW() - make_interval(days => p_older_than_days);
  v_active_floor := NOW() - make_interval(mins => p_safety_margin_minutes);

  DELETE FROM public.master_claim_attempts a
  WHERE a.created_at < v_cutoff
    AND a.created_at < v_active_floor;

  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM anon;
REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.purge_master_claim_attempts(INT, INT) TO service_role;

COMMENT ON FUNCTION public.purge_master_claim_attempts(INT, INT) IS
  'FASE 046.4: remove tentativas antigas; nunca apaga janela ativa de rate limit. Executar via service_role/cron futuro.';

-- ---------------------------------------------------------------------------
-- 2) Reserve slot atômico (advisory xact lock por usuário)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._master_claim_reserve_attempt(
  p_uid UUID,
  p_company_id UUID DEFAULT NULL,
  p_exclude_attempt_id UUID DEFAULT NULL
)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  c_global_max CONSTANT INT := 15;
  c_company_max CONSTANT INT := 8;
  c_window_mins CONSTANT INT := 15;
  v_global INT;
  v_company INT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN 'rate_limited';
  END IF;

  PERFORM pg_advisory_xact_lock(424601, hashtext(p_uid::text));

  SELECT COUNT(*)::INT INTO v_global
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => c_window_mins)
    AND (p_exclude_attempt_id IS NULL OR a.id IS DISTINCT FROM p_exclude_attempt_id);

  IF v_global >= c_global_max THEN
    RETURN 'rate_limited';
  END IF;

  IF p_company_id IS NOT NULL THEN
    SELECT COUNT(*)::INT INTO v_company
    FROM public.master_claim_attempts a
    WHERE a.actor_user_id = p_uid
      AND a.company_id = p_company_id
      AND a.created_at > NOW() - make_interval(mins => c_window_mins)
      AND (p_exclude_attempt_id IS NULL OR a.id IS DISTINCT FROM p_exclude_attempt_id);

    IF v_company >= c_company_max THEN
      RETURN 'rate_limited';
    END IF;
  END IF;

  RETURN 'ok';
END;
$$;

REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM anon;
REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM authenticated;

-- ---------------------------------------------------------------------------
-- 3) Apply — preserva aluno + vínculos profissionais / tenant PT
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._redeem_master_code_apply(p_uid UUID, comp public.companies)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_preserve_legacy BOOLEAN := false;
BEGIN
  SELECT
    EXISTS (
      SELECT 1
      FROM public.company_licenses cl
      WHERE cl.user_id = p_uid
        AND cl.status = 'active'
        AND cl.company_id IS DISTINCT FROM comp.id
        AND COALESCE(cl.seat_role, 'student') = 'student'
    )
    OR EXISTS (
      SELECT 1
      FROM public.company_memberships m
      WHERE m.user_id = p_uid
        AND m.company_id IS DISTINCT FROM comp.id
        AND m.status = 'active'
        AND m.role = 'student'
    )
    OR EXISTS (
      SELECT 1
      FROM public.company_memberships m
      WHERE m.user_id = p_uid
        AND m.company_id IS DISTINCT FROM comp.id
        AND m.status = 'active'
        AND m.role IN ('instructor', 'personal_trainer', 'admin')
    )
    OR EXISTS (
      SELECT 1
      FROM public.users u
      WHERE u.id = p_uid
        AND u.tenant_role IN ('personal', 'personal_trainer')
    )
  INTO v_preserve_legacy;

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (comp.id, p_uid, 'owner', 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET role = 'owner',
      status = 'active',
      consumes_seat = false,
      updated_at = NOW();

  UPDATE public.users u
  SET
    gym_id = CASE
      WHEN v_preserve_legacy
           AND u.gym_id IS NOT NULL
           AND u.gym_id IS DISTINCT FROM comp.id::text
        THEN u.gym_id
      ELSE comp.id::text
    END,
    academy_id = CASE
      WHEN v_preserve_legacy
           AND u.academy_id IS NOT NULL
           AND u.academy_id IS DISTINCT FROM comp.id::text
        THEN u.academy_id
      ELSE comp.id::text
    END,
    academias_id = CASE
      WHEN v_preserve_legacy
           AND u.academias_id IS NOT NULL
           AND u.academias_id IS DISTINCT FROM comp.id::text
        THEN u.academias_id
      ELSE comp.id::text
    END,
    gym_role = CASE
      WHEN v_preserve_legacy THEN COALESCE(u.gym_role, 'admin')
      ELSE 'admin'
    END,
    tenant_role = CASE
      WHEN v_preserve_legacy THEN u.tenant_role
      ELSE 'admin_academy'
    END,
    is_gym_managed = CASE
      WHEN v_preserve_legacy THEN u.is_gym_managed
      ELSE true
    END,
    plan_type = COALESCE(comp.plan_type, u.plan_type),
    updated_at = NOW()
  WHERE u.id = p_uid;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4) redeem_master_code — anti-enumeração + rate limit transacional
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
  v_confirmed TIMESTAMPTZ;
  comp_email TEXT;
  v_norm TEXT;
  v_attempt_id UUID;
  v_reserve TEXT;
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  PERFORM pg_advisory_xact_lock(424601, hashtext(uid::text));

  v_reserve := public._master_claim_reserve_attempt(uid, NULL, NULL);
  IF v_reserve = 'rate_limited' THEN
    INSERT INTO public.master_claim_attempts(actor_user_id, outcome)
    VALUES (uid, 'master_rate_limited');
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  INSERT INTO public.master_claim_attempts(actor_user_id, outcome)
  VALUES (uid, 'master_pending')
  RETURNING id INTO v_attempt_id;

  v_norm := upper(trim(p_code));
  IF v_norm IS NULL OR char_length(v_norm) < 4 THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_invalid_code' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  SELECT u.email, u.email_confirmed_at
  INTO v_email, v_confirmed
  FROM auth.users u
  WHERE u.id = uid;

  IF v_confirmed IS NULL THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_email_unconfirmed' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.master_code = v_norm AND c.status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_invalid_code' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  v_reserve := public._master_claim_reserve_attempt(uid, comp.id, v_attempt_id);
  IF v_reserve = 'rate_limited' THEN
    UPDATE public.master_claim_attempts
    SET outcome = 'master_rate_limited', company_id = comp.id
    WHERE id = v_attempt_id;
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  UPDATE public.master_claim_attempts SET company_id = comp.id WHERE id = v_attempt_id;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_unavailable' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id = uid THEN
    PERFORM public._redeem_master_code_apply(uid, comp);
    UPDATE public.master_claim_attempts SET outcome = 'master_already_owner' WHERE id = v_attempt_id;
    RETURN jsonb_build_object(
      'ok', true,
      'error', 'already_owner',
      'company_id', comp.id,
      'company_name', left(comp.name, 80)
    );
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM uid THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_owner_taken' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  comp_email := lower(trim(comp.email));

  IF v_email IS NULL OR comp_email IS NULL OR lower(trim(v_email)) <> comp_email THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_email_mismatch' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.companies c
    WHERE c.owner_id = uid
      AND c.id IS DISTINCT FROM comp.id
      AND c.status = 'active'
  ) THEN
    UPDATE public.master_claim_attempts SET outcome = 'master_owns_other_company' WHERE id = v_attempt_id;
    RETURN generic;
  END IF;

  UPDATE public.companies
  SET owner_id = uid, updated_at = NOW()
  WHERE id = comp.id;

  SELECT * INTO comp FROM public.companies WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(uid, comp);

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'master_owner_claim', COALESCE(comp.join_code_version, 1));

  UPDATE public.master_claim_attempts SET outcome = 'master_claim_ok' WHERE id = v_attempt_id;

  RETURN jsonb_build_object(
    'ok', true,
    'error', 'success',
    'company_id', comp.id,
    'company_name', left(comp.name, 80)
  );
EXCEPTION
  WHEN OTHERS THEN
    IF v_attempt_id IS NOT NULL THEN
      UPDATE public.master_claim_attempts SET outcome = 'master_claim_failed' WHERE id = v_attempt_id;
    END IF;
    RETURN generic;
END;
$$;

COMMENT ON FUNCTION public.redeem_master_code(TEXT) IS
  'FASE 046.4: claim owner; rate limit transacional; respostas anti-enumeração; diagnóstico em master_claim_attempts.outcome.';

-- Funções legadas de contagem separada (substituídas por reserve); revoke explícito
REVOKE ALL ON FUNCTION public.master_claim_rate_limited(UUID, INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.master_claim_rate_limited(UUID, INT, INT) FROM anon;
REVOKE ALL ON FUNCTION public.master_claim_rate_limited(UUID, INT, INT) FROM authenticated;
REVOKE ALL ON FUNCTION public.master_claim_company_rate_limited(UUID, UUID, INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.master_claim_company_rate_limited(UUID, UUID, INT, INT) FROM anon;
REVOKE ALL ON FUNCTION public.master_claim_company_rate_limited(UUID, UUID, INT, INT) FROM authenticated;

-- ---------------------------------------------------------------------------
-- FASE 046.6: reforço idempotente de ACL (lógica inalterada)
-- ---------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM anon;
REVOKE ALL ON FUNCTION public.purge_master_claim_attempts(INT, INT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.purge_master_claim_attempts(INT, INT) TO service_role;

REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM anon;
REVOKE ALL ON FUNCTION public._master_claim_reserve_attempt(UUID, UUID, UUID) FROM authenticated;

REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM anon;
REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM authenticated;

REVOKE ALL ON FUNCTION public.log_master_claim_attempt(UUID, TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.log_master_claim_attempt(UUID, TEXT, UUID) FROM anon;
REVOKE ALL ON FUNCTION public.log_master_claim_attempt(UUID, TEXT, UUID) FROM authenticated;

REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_master_code(TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.provision_company_for_platform_super_admin(JSONB) TO authenticated;

REVOKE ALL ON TABLE public.master_claim_attempts FROM PUBLIC;
REVOKE ALL ON TABLE public.master_claim_attempts FROM anon;
REVOKE ALL ON TABLE public.master_claim_attempts FROM authenticated;