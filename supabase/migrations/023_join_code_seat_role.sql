-- ============================================================================
-- FitCoach.IA — 023: seat_role, contagem de vagas aluno, links multi-academia
-- Depende de: 022, 022b
-- Backfill de seat_role legado: PENDENTE evidência Hosted (Apêndice C.02).
-- Default ''student'' mantém contagem conservadora (não libera vagas indevidas).
-- ============================================================================

ALTER TABLE public.company_licenses
  ADD COLUMN IF NOT EXISTS seat_role TEXT;

UPDATE public.company_licenses
SET seat_role = 'student'
WHERE seat_role IS NULL;

ALTER TABLE public.company_licenses
  ALTER COLUMN seat_role SET DEFAULT 'student';

ALTER TABLE public.company_licenses
  ALTER COLUMN seat_role SET NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'company_licenses_seat_role_check'
  ) THEN
    ALTER TABLE public.company_licenses
      ADD CONSTRAINT company_licenses_seat_role_check
      CHECK (seat_role IN ('student', 'staff', 'admin'));
  END IF;
END $$;

COMMENT ON COLUMN public.company_licenses.seat_role IS
  'student consome vaga; staff/admin não. Backfill manual pós-C.02 no Hosted.';

CREATE OR REPLACE FUNCTION public.get_active_licenses_count(company_uuid UUID)
RETURNS INTEGER
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT COUNT(*)::INTEGER
  FROM public.company_licenses cl
  WHERE cl.company_id = company_uuid
    AND cl.status = 'active'
    AND cl.seat_role = 'student';
$$;

CREATE OR REPLACE FUNCTION public.count_company_student_licenses(p_company_id UUID)
RETURNS INTEGER
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT COUNT(*)::INTEGER
  FROM public.company_licenses cl
  WHERE cl.company_id = p_company_id
    AND cl.status = 'active'
    AND cl.seat_role = 'student';
$$;

-- Cliente não insere/atualiza licenças (adesão só via RPC)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'company_licenses'
  ) THEN
    REVOKE INSERT, UPDATE, DELETE ON TABLE public.company_licenses FROM PUBLIC;
    REVOKE INSERT, UPDATE, DELETE ON TABLE public.company_licenses FROM anon, authenticated;
    GRANT SELECT ON TABLE public.company_licenses TO authenticated;
  END IF;
END $$;

-- Resgate join: licença sempre seat_role=student; vínculos multi-academia permitidos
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
  IF norm IS NULL OR length(norm) < 8 THEN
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
      ELSE GREATEST(comp.max_licenses - used, 0)
    END
  );
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_company_join_code(TEXT) TO authenticated;

-- Lista vínculos efetivos (autorização multi-tenant)
CREATE OR REPLACE FUNCTION public.get_user_company_links()
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  licenses JSONB;
  memberships JSONB;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', cl.company_id,
    'kind', 'student_license',
    'seat_role', cl.seat_role,
    'status', cl.status
  )), '[]'::jsonb)
  INTO licenses
  FROM public.company_licenses cl
  WHERE cl.user_id = uid AND cl.status = 'active';

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', m.company_id,
    'kind', 'membership',
    'role', m.role,
    'consumes_seat', m.consumes_seat,
    'status', m.status
  )), '[]'::jsonb)
  INTO memberships
  FROM public.company_memberships m
  WHERE m.user_id = uid AND m.status = 'active';

  RETURN jsonb_build_object(
    'ok', true,
    'licenses', licenses,
    'memberships', memberships
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_user_company_links() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_user_company_links() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_company_links() TO authenticated;