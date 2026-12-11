-- FitCoach.IA — FASE 046.2: P1 claim proprietário
-- Depende de: 027 (ou 026+023b mínimo com join_code_attempts da 022)
-- Limites (documentados): 15 tentativas / 15 min por usuário; 8 / 15 min por usuário+academia
-- NÃO aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- 1) Auditoria de tentativas master (separada do join)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.master_claim_attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id UUID NOT NULL,
  company_id UUID REFERENCES public.companies(id) ON DELETE SET NULL,
  outcome TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_master_claim_attempts_actor_time
  ON public.master_claim_attempts(actor_user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_master_claim_attempts_actor_company_time
  ON public.master_claim_attempts(actor_user_id, company_id, created_at DESC)
  WHERE company_id IS NOT NULL;

REVOKE ALL ON TABLE public.master_claim_attempts FROM PUBLIC;
REVOKE ALL ON TABLE public.master_claim_attempts FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.log_master_claim_attempt(
  p_uid UUID,
  p_outcome TEXT,
  p_company_id UUID DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF p_uid IS NULL THEN
    RETURN;
  END IF;
  INSERT INTO public.master_claim_attempts(actor_user_id, company_id, outcome)
  VALUES (p_uid, p_company_id, left(p_outcome, 64));
END;
$$;

REVOKE ALL ON FUNCTION public.log_master_claim_attempt(UUID, TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.log_master_claim_attempt(UUID, TEXT, UUID) FROM anon, authenticated;

-- Limite global por usuário (p_company_id ignorado)
CREATE OR REPLACE FUNCTION public.master_claim_rate_limited(
  p_uid UUID,
  p_max INT,
  p_window_minutes INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  cnt INT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);

  RETURN cnt >= p_max;
END;
$$;

REVOKE ALL ON FUNCTION public.master_claim_rate_limited(UUID, INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.master_claim_rate_limited(UUID, INT, INT) FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.master_claim_company_rate_limited(
  p_uid UUID,
  p_company_id UUID,
  p_max INT,
  p_window_minutes INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  cnt INT;
BEGIN
  IF p_uid IS NULL OR p_company_id IS NULL THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM public.master_claim_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.company_id = p_company_id
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);

  RETURN cnt >= p_max;
END;
$$;

REVOKE ALL ON FUNCTION public.master_claim_company_rate_limited(UUID, UUID, INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.master_claim_company_rate_limited(UUID, UUID, INT, INT) FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2) Helper apply — preserva vínculo aluno em outra academia (memberships fonte)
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
  SELECT EXISTS (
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

REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- 3) redeem_master_code — e-mail confirmado + rate limit + 027 behavior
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
  generic JSONB := jsonb_build_object('ok', false, 'error', 'invalid_code');
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  IF public.master_claim_rate_limited(uid, 15, 15) THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_rate_limited', NULL);
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  v_norm := upper(trim(p_code));
  IF v_norm IS NULL OR char_length(v_norm) < 4 THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_invalid_code', NULL);
    RETURN generic;
  END IF;

  SELECT u.email, u.email_confirmed_at
  INTO v_email, v_confirmed
  FROM auth.users u
  WHERE u.id = uid;

  IF v_confirmed IS NULL THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_email_unconfirmed', NULL);
    RETURN jsonb_build_object('ok', false, 'error', 'email_not_confirmed');
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.master_code = v_norm AND c.status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_invalid_code', NULL);
    RETURN generic;
  END IF;

  IF public.master_claim_company_rate_limited(uid, comp.id, 8, 15) THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_rate_limited', comp.id);
    RETURN jsonb_build_object('ok', false, 'error', 'rate_limited');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_unavailable', comp.id);
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id = uid THEN
    PERFORM public._redeem_master_code_apply(uid, comp);
    PERFORM public.log_master_claim_attempt(uid, 'master_already_owner', comp.id);
    RETURN jsonb_build_object(
      'ok', true,
      'error', 'already_owner',
      'company_id', comp.id,
      'company_name', left(comp.name, 80)
    );
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM uid THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_owner_taken', comp.id);
    RETURN jsonb_build_object('ok', false, 'error', 'owner_already_claimed');
  END IF;

  comp_email := lower(trim(comp.email));

  IF v_email IS NULL OR comp_email IS NULL OR lower(trim(v_email)) <> comp_email THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_email_mismatch', comp.id);
    RETURN jsonb_build_object('ok', false, 'error', 'email_mismatch');
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.company_memberships m
    WHERE m.user_id = uid
      AND m.company_id IS DISTINCT FROM comp.id
      AND m.status = 'active'
      AND m.role IN ('owner', 'admin')
  ) THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_multi_owner_conflict', comp.id);
    RETURN jsonb_build_object('ok', false, 'error', 'owner_already_claimed');
  END IF;

  UPDATE public.companies
  SET owner_id = uid, updated_at = NOW()
  WHERE id = comp.id;

  SELECT * INTO comp FROM public.companies WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(uid, comp);

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'master_owner_claim', COALESCE(comp.join_code_version, 1));

  PERFORM public.log_master_claim_attempt(uid, 'master_claim_ok', comp.id);

  RETURN jsonb_build_object(
    'ok', true,
    'error', 'success',
    'company_id', comp.id,
    'company_name', left(comp.name, 80)
  );
EXCEPTION
  WHEN OTHERS THEN
    PERFORM public.log_master_claim_attempt(uid, 'master_claim_failed', NULL);
    RETURN jsonb_build_object('ok', false, 'error', 'claim_failed');
END;
$$;

COMMENT ON FUNCTION public.redeem_master_code(TEXT) IS
  'FASE 046.2: claim owner; email confirmado; rate limit; preserva aluno em outra academia.';

COMMENT ON TABLE public.master_claim_attempts IS
  'FASE 046.2: tentativas de claim master (sem armazenar código). Limites: 15/15min user, 8/15min user+company.';