-- FitCoach.IA — 039: claim master tolerante (join_code_events ausente, academias_id opcional)
-- Aplique após 029 se redeem_master_code devolve invalid_code mas e-mail/código parecem corretos.

CREATE TABLE IF NOT EXISTS public.join_code_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE SET NULL,
  actor_user_id UUID,
  event TEXT NOT NULL,
  error_code TEXT,
  code_version INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

REVOKE ALL ON TABLE public.join_code_events FROM PUBLIC;
REVOKE ALL ON TABLE public.join_code_events FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public._redeem_master_code_apply(p_uid UUID, comp public.companies)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_preserve_legacy BOOLEAN := false;
  v_has_academias_id BOOLEAN := false;
BEGIN
  SELECT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = 'users'
      AND c.column_name = 'academias_id'
  )
  INTO v_has_academias_id;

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

  IF v_has_academias_id THEN
    UPDATE public.users u
    SET academias_id = CASE
      WHEN v_preserve_legacy
           AND u.academias_id IS NOT NULL
           AND u.academias_id IS DISTINCT FROM comp.id
        THEN u.academias_id
      ELSE comp.id
    END,
    updated_at = NOW()
    WHERE u.id = p_uid;
  END IF;
END;
$$;

-- Patch apenas o trecho de evento + reutiliza corpo 029 (copiar redeem com insert seguro)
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

  BEGIN
    INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
    VALUES (comp.id, uid, 'master_owner_claim', COALESCE(comp.join_code_version, 1));
  EXCEPTION
    WHEN undefined_table THEN
      NULL;
  END;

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
      UPDATE public.master_claim_attempts
      SET outcome = 'master_claim_failed'
      WHERE id = v_attempt_id;
    END IF;
    RETURN jsonb_build_object('ok', false, 'error', 'claim_failed');
END;
$$;

COMMENT ON FUNCTION public.redeem_master_code(TEXT) IS
  '039: claim owner; apply schema-safe; join_code_events opcional; falha técnica retorna claim_failed.';

REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_master_code(TEXT) TO authenticated;