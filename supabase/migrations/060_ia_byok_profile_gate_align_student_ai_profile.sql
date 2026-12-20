-- ============================================================================
-- FitCoach.IA — 060: alinhar gate BYOK com services/studentAiProfile.ts
-- Depende de: 050, 051 (gate base); opcional 023/040 (company_licenses), 012b (legacy links)
-- Corrige STUDENT_PROFILE_REQUIRED para B2C e alunos com vínculo/licença sem gym_role preenchido.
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
  v_platform BOOLEAN;
  v_saas_role TEXT;
  v_gym_id TEXT;
  v_academy_id TEXT;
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
    u.gym_role,
    u.tenant_role,
    COALESCE(u.access_blocked, false),
    u.role,
    u.gym_id,
    u.academy_id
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

  -- B2C: role user sem papéis de academia (espelha studentAiProfile.ts)
  IF v_saas_role = 'user' AND v_gym_role IS NULL AND v_tenant_role IS NULL THEN
    RETURN jsonb_build_object('allowed', true);
  END IF;

  -- Vínculo em users sem admin_academy (academia / gym no perfil)
  IF (COALESCE(v_gym_id, '') <> '' OR COALESCE(v_academy_id, '') <> '')
     AND COALESCE(v_tenant_role, '') <> 'admin_academy' THEN
    RETURN jsonb_build_object('allowed', true);
  END IF;

  -- Licença aluno ativa (join code) mesmo sem tenant_role/gym_role em users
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

  -- Legado B2B academia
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

-- Backfill perfil aluno (licença ativa; não sobrescreve staff)
DO $$
BEGIN
  IF to_regclass('public.company_licenses') IS NULL THEN
    RETURN;
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'ia_byok_gate_align_060', true);

  UPDATE public.users u
  SET
    tenant_role = CASE
      WHEN u.tenant_role IN ('personal', 'personal_trainer', 'admin_academy') THEN u.tenant_role
      ELSE COALESCE(u.tenant_role, 'student')
    END,
    gym_role = CASE
      WHEN u.gym_role IN ('admin', 'trainer', 'receptionist') THEN u.gym_role
      ELSE COALESCE(u.gym_role, 'student')
    END,
    updated_at = NOW()
  WHERE u.id IN (
    SELECT DISTINCT cl.user_id
    FROM public.company_licenses cl
    WHERE cl.status = 'active'
      AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
  )
  AND (
    u.tenant_role IS NULL
    OR u.gym_role IS NULL
    OR (u.tenant_role IS DISTINCT FROM 'student' AND u.tenant_role NOT IN ('personal', 'personal_trainer', 'admin_academy'))
  );
END;
$$;

COMMENT ON FUNCTION public._student_ai_individual_profile_gate(UUID) IS
  '060 — perfil elegível IA BYOK; alinhado a services/studentAiProfile.ts + licença/link ativo.';