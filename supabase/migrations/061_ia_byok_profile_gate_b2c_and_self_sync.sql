-- ============================================================================
-- FitCoach.IA — 061: gate BYOK — B2C com role NULL, vínculos extras, auto-sync perfil
-- Depende de: 050, 051; recomendado após 060
-- ============================================================================

CREATE OR REPLACE FUNCTION public._student_ai_individual_profile_gate(p_user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_gym_role TEXT;
  v_tenant_role TEXT;
  v_access_blocked BOOLEAN;
  v_saas_role TEXT;
  v_gym_id TEXT;
  v_academy_id TEXT;
  v_academias_id TEXT;
  v_platform BOOLEAN;
BEGIN
  IF p_user_id IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'UNAUTHENTICATED');
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.platform_admin_roles par
    WHERE par.user_id = p_user_id
      AND par.status = 'active'
      AND par.revoked_at IS NULL
      AND par.role IN ('platform_developer', 'platform_super_admin')
  ) INTO v_platform;

  IF v_platform THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
  END IF;

  SELECT
    NULLIF(trim(u.gym_role), ''),
    NULLIF(trim(u.tenant_role), ''),
    COALESCE(u.access_blocked, false),
    NULLIF(trim(u.role), ''),
    NULLIF(trim(u.gym_id::text), ''),
    NULLIF(trim(u.academy_id::text), '')
  INTO
    v_gym_role,
    v_tenant_role,
    v_access_blocked,
    v_saas_role,
    v_gym_id,
    v_academy_id
  FROM public.users u
  WHERE u.id = p_user_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
  END IF;

  IF public._users_has_column('academias_id') THEN
    EXECUTE
      'SELECT NULLIF(trim(academias_id::text), '''') FROM public.users WHERE id = $1'
      INTO v_academias_id
      USING p_user_id;
  END IF;

  IF v_saas_role = 'developer' THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
  END IF;

  IF v_access_blocked IS TRUE THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'ACCOUNT_ACCESS_BLOCKED');
  END IF;

  IF v_gym_role IN ('admin', 'trainer', 'receptionist') THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
  END IF;

  IF v_tenant_role IN ('admin_academy', 'personal', 'personal_trainer') THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
  END IF;

  IF v_tenant_role = 'student' OR v_gym_role = 'student' THEN
    RETURN jsonb_build_object('allowed', true);
  END IF;

  -- B2C: role ausente ou user, sem papéis de academia
  IF (v_saas_role IS NULL OR v_saas_role = 'user')
     AND v_gym_role IS NULL
     AND v_tenant_role IS NULL THEN
    RETURN jsonb_build_object('allowed', true);
  END IF;

  IF (COALESCE(v_gym_id, '') <> ''
      OR COALESCE(v_academy_id, '') <> ''
      OR COALESCE(v_academias_id, '') <> '')
     AND COALESCE(v_tenant_role, '') <> 'admin_academy' THEN
    RETURN jsonb_build_object('allowed', true);
  END IF;

  IF to_regclass('public.company_licenses') IS NOT NULL THEN
    IF EXISTS (
      SELECT 1
      FROM public.company_licenses cl
      WHERE cl.user_id = p_user_id
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
    ) THEN
      RETURN jsonb_build_object('allowed', true);
    END IF;
  END IF;

  IF to_regclass('public.company_memberships') IS NOT NULL THEN
    IF EXISTS (
      SELECT 1
      FROM public.company_memberships m
      WHERE m.user_id = p_user_id
        AND m.status = 'active'
        AND m.role = 'student'
    ) THEN
      RETURN jsonb_build_object('allowed', true);
    END IF;
  END IF;

  IF to_regclass('public.student_academy_links') IS NOT NULL THEN
    IF EXISTS (
      SELECT 1
      FROM public.student_academy_links l
      WHERE l.student_user_id = p_user_id
        AND l.status = 'active'
    ) THEN
      RETURN jsonb_build_object('allowed', true);
    END IF;
  END IF;

  RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
END;
$$;

REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM anon;
REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM authenticated;

-- Sincroniza tenant_role/gym_role = student quando há vínculo de aluno mas users está desatualizado.
CREATE OR REPLACE FUNCTION public.prepare_student_ai_byok_profile()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_before JSONB;
  v_after JSONB;
  v_may_sync BOOLEAN := false;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'UNAUTHENTICATED', 'synced', false);
  END IF;

  v_before := public._student_ai_individual_profile_gate(uid);
  IF COALESCE((v_before->>'allowed')::boolean, false) THEN
    RETURN v_before || jsonb_build_object('synced', false);
  END IF;

  v_may_sync := false;

  IF to_regclass('public.company_licenses') IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.company_licenses cl
      WHERE cl.user_id = uid
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
    ) INTO v_may_sync;
  END IF;

  IF NOT v_may_sync AND to_regclass('public.company_memberships') IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.company_memberships m
      WHERE m.user_id = uid
        AND m.status = 'active'
        AND m.role = 'student'
    ) INTO v_may_sync;
  END IF;

  IF NOT v_may_sync AND to_regclass('public.student_academy_links') IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.student_academy_links l
      WHERE l.student_user_id = uid
        AND l.status = 'active'
    ) INTO v_may_sync;
  END IF;

  IF NOT v_may_sync THEN
    RETURN v_before || jsonb_build_object('synced', false);
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'prepare_student_ai_byok_profile', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users u
  SET
    tenant_role = CASE
      WHEN u.tenant_role IN ('personal', 'personal_trainer', 'admin_academy') THEN u.tenant_role
      ELSE 'student'
    END,
    gym_role = CASE
      WHEN u.gym_role IN ('admin', 'trainer', 'receptionist') THEN u.gym_role
      ELSE 'student'
    END,
    updated_at = NOW()
  WHERE u.id = uid
    AND u.gym_role IS DISTINCT FROM 'admin'
    AND u.gym_role IS DISTINCT FROM 'trainer'
    AND u.gym_role IS DISTINCT FROM 'receptionist'
    AND u.tenant_role IS DISTINCT FROM 'admin_academy';

  v_after := public._student_ai_individual_profile_gate(uid);
  RETURN v_after
    || jsonb_build_object(
      'synced', true,
      'sync_helped', COALESCE((v_after->>'allowed')::boolean, false)
        AND NOT COALESCE((v_before->>'allowed')::boolean, false)
    );
END;
$$;

REVOKE ALL ON FUNCTION public.prepare_student_ai_byok_profile() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.prepare_student_ai_byok_profile() FROM anon;
GRANT EXECUTE ON FUNCTION public.prepare_student_ai_byok_profile() TO authenticated;
GRANT EXECUTE ON FUNCTION public.prepare_student_ai_byok_profile() TO service_role;

COMMENT ON FUNCTION public.prepare_student_ai_byok_profile() IS
  '061 — tenta alinhar users.*_role para aluno antes de opt-in BYOK; não eleva staff/plataforma.';