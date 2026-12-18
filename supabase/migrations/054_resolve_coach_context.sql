-- ============================================================================
-- FitCoach.IA — 054: resolve_coach_context (Coach Virtual — IA-A.5.5 / R1 / R3 / R4)
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização e staging.
-- Depende de: 023 (licenses/memberships), 013–014 (legado opcional)
-- SECURITY DEFINER: leitura com auth.uid(); search_path fixo.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.resolve_coach_context(
  p_intent TEXT DEFAULT 'student_self',
  p_company_id_hint UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_intent TEXT := lower(trim(coalesce(p_intent, 'student_self')));
  v_license_count INT := 0;
  v_membership_count INT := 0;
  v_legacy_count INT := 0;
  v_company_id UUID;
  v_role TEXT;
  v_seat_role TEXT;
  v_legacy_link_id UUID;
  v_legacy_sub_id UUID;
  v_sub_status TEXT;
  v_has_cl BOOLEAN;
  v_has_cm BOOLEAN;
  v_has_legacy BOOLEAN;
  v_has_academy_sub BOOLEAN;
  v_actions JSONB := '[]'::jsonb;
  -- Papéis staff reconhecidos (company_memberships.role CHECK — migration 040)
  v_staff_roles TEXT[] := ARRAY['owner', 'admin', 'instructor', 'personal_trainer'];
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED', 'user_id', NULL);
  END IF;

  v_has_cl := to_regclass('public.company_licenses') IS NOT NULL;
  v_has_cm := to_regclass('public.company_memberships') IS NOT NULL;
  v_has_legacy := to_regclass('public.student_academy_links') IS NOT NULL;
  v_has_academy_sub := to_regclass('public.academy_subscriptions') IS NOT NULL;

  IF v_intent IN ('personal_client', 'student_personal_trainer') THEN
    RETURN jsonb_build_object(
      'ok', false,
      'code', 'PERSONAL_CLIENT_LINK_NOT_PROVEN',
      'user_id', uid,
      'message', 'Vínculo aluno-personal não modelado de forma verificável no banco.'
    );
  END IF;

  -- -------------------------------------------------------------------------
  -- staff_company
  -- -------------------------------------------------------------------------
  IF v_intent = 'staff_company' THEN
    IF NOT v_has_cm THEN
      RETURN jsonb_build_object('ok', false, 'code', 'MEMBERSHIP_TABLE_UNAVAILABLE', 'user_id', uid);
    END IF;

    SELECT COUNT(*)::int
    INTO v_membership_count
    FROM public.company_memberships m
    WHERE m.user_id = uid
      AND m.status = 'active'
      AND m.role = ANY (v_staff_roles);

    -- R3: distinguir ausência de vínculo vs. vínculo ativo com papel não-staff
    IF v_membership_count = 0 THEN
      IF p_company_id_hint IS NOT NULL THEN
        SELECT m.company_id, m.role
        INTO v_company_id, v_role
        FROM public.company_memberships m
        WHERE m.user_id = uid
          AND m.company_id = p_company_id_hint
          AND m.status = 'active'
        LIMIT 1;

        IF v_company_id IS NULL THEN
          RETURN jsonb_build_object(
            'ok', false,
            'code', 'MEMBERSHIP_NOT_FOUND',
            'user_id', uid,
            'company_id_hint', p_company_id_hint
          );
        END IF;

        RETURN jsonb_build_object(
          'ok', false,
          'code', 'STAFF_ROLE_NOT_ALLOWED',
          'user_id', uid,
          'membership_role', v_role
        );
      END IF;

      SELECT m.role
      INTO v_role
      FROM public.company_memberships m
      WHERE m.user_id = uid
        AND m.status = 'active'
      LIMIT 1;

      IF FOUND THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'STAFF_ROLE_NOT_ALLOWED',
          'user_id', uid,
          'membership_role', v_role
        );
      END IF;

      RETURN jsonb_build_object('ok', false, 'code', 'NO_ACTIVE_MEMBERSHIP', 'user_id', uid);
    END IF;

    IF p_company_id_hint IS NOT NULL THEN
      SELECT m.company_id, m.role
      INTO v_company_id, v_role
      FROM public.company_memberships m
      WHERE m.user_id = uid
        AND m.company_id = p_company_id_hint
        AND m.status = 'active'
      LIMIT 1;

      IF v_company_id IS NULL THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'MEMBERSHIP_NOT_FOUND',
          'user_id', uid,
          'company_id_hint', p_company_id_hint
        );
      END IF;
    ELSIF v_membership_count = 1 THEN
      SELECT m.company_id, m.role
      INTO v_company_id, v_role
      FROM public.company_memberships m
      WHERE m.user_id = uid
        AND m.status = 'active'
        AND m.role = ANY (v_staff_roles)
      LIMIT 1;
    ELSE
      RETURN jsonb_build_object(
        'ok', false,
        'code', 'AMBIGUOUS_COMPANY',
        'user_id', uid,
        'membership_count', v_membership_count
      );
    END IF;

    IF v_role IS NULL OR NOT (v_role = ANY (v_staff_roles)) THEN
      RETURN jsonb_build_object(
        'ok', false,
        'code', 'STAFF_ROLE_NOT_ALLOWED',
        'user_id', uid,
        'membership_role', v_role
      );
    END IF;

    v_actions := jsonb_build_array('coach.chat');
    IF v_role IN ('owner', 'admin') THEN
      v_actions := v_actions || jsonb_build_array('coach.view_company_students_meta');
    END IF;

    RETURN jsonb_build_object(
      'ok', true,
      'code', 'OK',
      'user_id', uid,
      'context_kind', 'staff_company',
      'company_id', v_company_id,
      'link_source', 'company_membership',
      'membership_role', v_role,
      'seat_role', NULL,
      'link_status', 'active',
      'legacy_academy_subscription_id', NULL,
      'permitted_actions', v_actions
    );
  END IF;

  -- -------------------------------------------------------------------------
  -- student_company — exige licença aluno (hint obrigatório se N licenças > 1)
  -- -------------------------------------------------------------------------
  IF v_intent = 'student_company' THEN
    IF NOT v_has_cl THEN
      RETURN jsonb_build_object('ok', false, 'code', 'LICENSE_TABLE_UNAVAILABLE', 'user_id', uid);
    END IF;

    SELECT COUNT(*)::int
    INTO v_license_count
    FROM public.company_licenses cl
    WHERE cl.user_id = uid
      AND cl.status = 'active'
      AND (cl.seat_role IS NULL OR cl.seat_role = 'student');

    IF v_license_count = 0 THEN
      RETURN jsonb_build_object('ok', false, 'code', 'NO_ACTIVE_STUDENT_LICENSE', 'user_id', uid);
    END IF;

    IF p_company_id_hint IS NOT NULL THEN
      SELECT cl.company_id, cl.seat_role
      INTO v_company_id, v_seat_role
      FROM public.company_licenses cl
      WHERE cl.user_id = uid
        AND cl.company_id = p_company_id_hint
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
      LIMIT 1;

      IF v_company_id IS NULL THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LICENSE_NOT_FOUND',
          'user_id', uid,
          'company_id_hint', p_company_id_hint
        );
      END IF;
    ELSIF v_license_count = 1 THEN
      SELECT cl.company_id, cl.seat_role
      INTO v_company_id, v_seat_role
      FROM public.company_licenses cl
      WHERE cl.user_id = uid
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
      LIMIT 1;
    ELSE
      RETURN jsonb_build_object(
        'ok', false,
        'code', 'AMBIGUOUS_COMPANY',
        'user_id', uid,
        'license_count', v_license_count
      );
    END IF;

    RETURN jsonb_build_object(
      'ok', true,
      'code', 'OK',
      'user_id', uid,
      'context_kind', 'student_company',
      'company_id', v_company_id,
      'link_source', 'company_license',
      'membership_role', NULL,
      'seat_role', coalesce(v_seat_role, 'student'),
      'link_status', 'active',
      'legacy_academy_subscription_id', NULL,
      'permitted_actions', jsonb_build_array('coach.chat')
    );
  END IF;

  IF v_intent <> 'student_self' THEN
    RETURN jsonb_build_object('ok', false, 'code', 'INVALID_INTENT', 'user_id', uid, 'intent', v_intent);
  END IF;

  -- -------------------------------------------------------------------------
  -- student_self — decisão R1:
  -- • Com hint: só licença MT válida ou erro LICENSE_NOT_FOUND (sem fallback legado/B2C).
  -- • Sem hint: 0 licenças → legado (com regras) → B2C; 1 licença → student_company; N>1 → AMBIGUOUS.
  -- -------------------------------------------------------------------------
  IF v_has_cl THEN
    SELECT COUNT(*)::int
    INTO v_license_count
    FROM public.company_licenses cl
    WHERE cl.user_id = uid
      AND cl.status = 'active'
      AND (cl.seat_role IS NULL OR cl.seat_role = 'student');

    IF p_company_id_hint IS NOT NULL THEN
      SELECT cl.company_id, cl.seat_role
      INTO v_company_id, v_seat_role
      FROM public.company_licenses cl
      WHERE cl.user_id = uid
        AND cl.company_id = p_company_id_hint
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
      LIMIT 1;

      IF v_company_id IS NULL THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LICENSE_NOT_FOUND',
          'user_id', uid,
          'company_id_hint', p_company_id_hint
        );
      END IF;

      RETURN jsonb_build_object(
        'ok', true,
        'code', 'OK',
        'user_id', uid,
        'context_kind', 'student_company',
        'company_id', v_company_id,
        'link_source', 'company_license',
        'membership_role', NULL,
        'seat_role', coalesce(v_seat_role, 'student'),
        'link_status', 'active',
        'legacy_academy_subscription_id', NULL,
        'permitted_actions', jsonb_build_array('coach.chat')
      );
    END IF;

    IF v_license_count > 1 THEN
      RETURN jsonb_build_object(
        'ok', false,
        'code', 'AMBIGUOUS_COMPANY',
        'user_id', uid,
        'license_count', v_license_count
      );
    END IF;

    IF v_license_count = 1 THEN
      SELECT cl.company_id, cl.seat_role
      INTO v_company_id, v_seat_role
      FROM public.company_licenses cl
      WHERE cl.user_id = uid
        AND cl.status = 'active'
        AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
      LIMIT 1;

      RETURN jsonb_build_object(
        'ok', true,
        'code', 'OK',
        'user_id', uid,
        'context_kind', 'student_company',
        'company_id', v_company_id,
        'link_source', 'company_license',
        'membership_role', NULL,
        'seat_role', coalesce(v_seat_role, 'student'),
        'link_status', 'active',
        'legacy_academy_subscription_id', NULL,
        'permitted_actions', jsonb_build_array('coach.chat')
      );
    END IF;
  ELSIF p_company_id_hint IS NOT NULL THEN
    RETURN jsonb_build_object(
      'ok', false,
      'code', 'LICENSE_TABLE_UNAVAILABLE',
      'user_id', uid,
      'company_id_hint', p_company_id_hint
    );
  END IF;

  -- Sem licença MT ativa: legado B2B
  IF v_has_legacy THEN
    SELECT COUNT(*)::int
    INTO v_legacy_count
    FROM public.student_academy_links l
    WHERE l.student_user_id = uid AND l.status = 'active';

    IF v_legacy_count > 1 THEN
      RETURN jsonb_build_object(
        'ok', false,
        'code', 'AMBIGUOUS_LEGACY_ACADEMY',
        'user_id', uid,
        'legacy_link_count', v_legacy_count
      );
    END IF;

    IF v_legacy_count = 1 THEN
      SELECT l.id, l.academy_subscription_id
      INTO v_legacy_link_id, v_legacy_sub_id
      FROM public.student_academy_links l
      WHERE l.student_user_id = uid AND l.status = 'active'
      LIMIT 1;

      -- R4: fail-closed — legacy_b2b_academy exige assinatura comprovada e active
      IF NOT v_has_academy_sub THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LEGACY_SUBSCRIPTION_INACTIVE',
          'user_id', uid,
          'reason', 'subscription_table_unavailable'
        );
      END IF;

      IF v_legacy_sub_id IS NULL THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LEGACY_SUBSCRIPTION_INACTIVE',
          'user_id', uid,
          'reason', 'subscription_id_missing'
        );
      END IF;

      SELECT s.status
      INTO v_sub_status
      FROM public.academy_subscriptions s
      WHERE s.id = v_legacy_sub_id;

      IF NOT FOUND THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LEGACY_SUBSCRIPTION_INACTIVE',
          'user_id', uid,
          'reason', 'subscription_missing'
        );
      END IF;

      IF v_sub_status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object(
          'ok', false,
          'code', 'LEGACY_SUBSCRIPTION_INACTIVE',
          'user_id', uid,
          'subscription_status', v_sub_status
        );
      END IF;

      RETURN jsonb_build_object(
        'ok', true,
        'code', 'OK',
        'user_id', uid,
        'context_kind', 'legacy_b2b_academy',
        'company_id', NULL,
        'link_source', 'legacy_student_academy_link',
        'membership_role', NULL,
        'seat_role', 'student',
        'link_status', 'active',
        'legacy_academy_subscription_id', v_legacy_sub_id,
        'permitted_actions', jsonb_build_array('coach.chat')
      );
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'ok', true,
    'code', 'OK',
    'user_id', uid,
    'context_kind', 'student_b2c',
    'company_id', NULL,
    'link_source', 'none',
    'membership_role', NULL,
    'seat_role', NULL,
    'link_status', NULL,
    'legacy_academy_subscription_id', NULL,
    'permitted_actions', jsonb_build_array('coach.chat')
  );
END;
$$;

COMMENT ON FUNCTION public.resolve_coach_context(TEXT, UUID) IS
  'IA-A.5.5-R4 — auth.uid(); legacy fail-closed em academy_subscriptions active.';

REVOKE ALL ON FUNCTION public.resolve_coach_context(TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.resolve_coach_context(TEXT, UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.resolve_coach_context(TEXT, UUID) TO authenticated;