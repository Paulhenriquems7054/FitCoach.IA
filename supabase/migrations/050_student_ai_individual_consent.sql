-- ============================================================================
-- FitCoach.IA — 050: consentimento persistente IA individual (BYOK aluno)
-- Depende de: auth.users, 030_user_ai_credentials_byok (BYOK), 017 (platform_admin_roles)
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização explícita.
-- ============================================================================

-- Estado vigente do consentimento (uma linha por usuário)
CREATE TABLE IF NOT EXISTS public.student_ai_individual_consent (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  opted_in BOOLEAN NOT NULL DEFAULT false,
  terms_version TEXT,
  opted_in_at TIMESTAMPTZ,
  opted_out_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.student_ai_individual_consent IS
  '050 — consentimento explícito IA BYOK individual; autoridade no backend (não sessionStorage).';

COMMENT ON COLUMN public.student_ai_individual_consent.terms_version IS
  'Identificador versionado dos termos aceitos na última adesão (conteúdo jurídico fora do DB).';

-- Histórico append-only (nunca sobrescrever eventos passados)
CREATE TABLE IF NOT EXISTS public.student_ai_individual_consent_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL,
  terms_version TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT student_ai_consent_events_type_chk CHECK (event_type IN ('opt_in', 'opt_out'))
);

CREATE INDEX IF NOT EXISTS idx_student_ai_consent_events_user_created
  ON public.student_ai_individual_consent_events (user_id, created_at DESC);

COMMENT ON TABLE public.student_ai_individual_consent_events IS
  '050 — histórico de adesão/revogação IA individual.';

ALTER TABLE public.student_ai_individual_consent ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_ai_individual_consent_events ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.student_ai_individual_consent FROM PUBLIC;
REVOKE ALL ON TABLE public.student_ai_individual_consent FROM anon;
REVOKE ALL ON TABLE public.student_ai_individual_consent FROM authenticated;

REVOKE ALL ON TABLE public.student_ai_individual_consent_events FROM PUBLIC;
REVOKE ALL ON TABLE public.student_ai_individual_consent_events FROM anon;
REVOKE ALL ON TABLE public.student_ai_individual_consent_events FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.student_ai_individual_consent TO service_role;
GRANT SELECT, INSERT ON TABLE public.student_ai_individual_consent_events TO service_role;

-- ---------------------------------------------------------------------------
-- Perfil elegível (espelha services/studentAiProfile.ts + negação plataforma)
-- ---------------------------------------------------------------------------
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

  SELECT u.gym_role, u.tenant_role, COALESCE(u.access_blocked, false)
    INTO v_gym_role, v_tenant_role, v_access_blocked
  FROM public.users u
  WHERE u.id = p_user_id;

  IF NOT FOUND THEN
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

  RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
END;
$$;

REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM PUBLIC;

-- ---------------------------------------------------------------------------
-- Consulta do consentimento do titular
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_student_ai_individual_consent_status()
RETURNS JSONB
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT COALESCE(
    (
      SELECT jsonb_build_object(
        'opted_in', c.opted_in,
        'terms_version', c.terms_version,
        'opted_in_at', c.opted_in_at,
        'opted_out_at', c.opted_out_at,
        'updated_at', c.updated_at
      )
      FROM public.student_ai_individual_consent c
      WHERE c.user_id = auth.uid()
    ),
    jsonb_build_object('opted_in', false)
  );
$$;

REVOKE ALL ON FUNCTION public.get_student_ai_individual_consent_status() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_student_ai_individual_consent_status() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_student_ai_individual_consent_status() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_student_ai_individual_consent_status() TO service_role;

-- ---------------------------------------------------------------------------
-- Registrar adesão ou revogação
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_student_ai_individual_consent(
  p_opted_in BOOLEAN,
  p_terms_version TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_now TIMESTAMPTZ := clock_timestamp();
  v_profile JSONB;
  v_terms TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'code', 'UNAUTHENTICATED');
  END IF;

  v_profile := public._student_ai_individual_profile_gate(uid);
  IF COALESCE((v_profile->>'allowed')::boolean, false) IS NOT TRUE THEN
    RETURN jsonb_build_object(
      'success', false,
      'code', COALESCE(v_profile->>'code', 'STUDENT_PROFILE_REQUIRED')
    );
  END IF;

  IF p_opted_in IS TRUE THEN
    v_terms := NULLIF(trim(both FROM coalesce(p_terms_version, '')), '');
    IF v_terms IS NULL THEN
      RETURN jsonb_build_object('success', false, 'code', 'TERMS_VERSION_REQUIRED');
    END IF;

    INSERT INTO public.student_ai_individual_consent (
      user_id, opted_in, terms_version, opted_in_at, opted_out_at, updated_at
    )
    VALUES (uid, true, v_terms, v_now, NULL, v_now)
    ON CONFLICT (user_id) DO UPDATE SET
      opted_in = true,
      terms_version = EXCLUDED.terms_version,
      opted_in_at = v_now,
      opted_out_at = NULL,
      updated_at = v_now;

    INSERT INTO public.student_ai_individual_consent_events (user_id, event_type, terms_version)
    VALUES (uid, 'opt_in', v_terms);

    RETURN jsonb_build_object('success', true, 'opted_in', true, 'terms_version', v_terms);
  END IF;

  -- Revogação / opt-out (idempotente)
  INSERT INTO public.student_ai_individual_consent (user_id, opted_in, updated_at)
  VALUES (uid, false, v_now)
  ON CONFLICT (user_id) DO UPDATE SET
    opted_in = false,
    opted_out_at = v_now,
    updated_at = v_now;

  INSERT INTO public.student_ai_individual_consent_events (user_id, event_type, terms_version)
  VALUES (uid, 'opt_out', NULL);

  RETURN jsonb_build_object('success', true, 'opted_in', false);
END;
$$;

REVOKE ALL ON FUNCTION public.set_student_ai_individual_consent(BOOLEAN, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.set_student_ai_individual_consent(BOOLEAN, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.set_student_ai_individual_consent(BOOLEAN, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_student_ai_individual_consent(BOOLEAN, TEXT) TO service_role;

-- ---------------------------------------------------------------------------
-- Gate central de autorização (auth.uid — cliente JWT, não service_role)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.assert_student_ai_individual_access(p_require_byok BOOLEAN DEFAULT true)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_profile JSONB;
  v_opted_in BOOLEAN;
  v_has_cred BOOLEAN;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'UNAUTHENTICATED');
  END IF;

  v_profile := public._student_ai_individual_profile_gate(uid);
  IF COALESCE((v_profile->>'allowed')::boolean, false) IS NOT TRUE THEN
    RETURN jsonb_build_object(
      'allowed', false,
      'code', COALESCE(v_profile->>'code', 'STUDENT_PROFILE_REQUIRED')
    );
  END IF;

  SELECT c.opted_in
    INTO v_opted_in
  FROM public.student_ai_individual_consent c
  WHERE c.user_id = uid;

  IF COALESCE(v_opted_in, false) IS NOT TRUE THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'AI_OPT_IN_REQUIRED');
  END IF;

  IF p_require_byok IS TRUE THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.user_ai_credentials cred
      WHERE cred.user_id = uid
        AND cred.revoked_at IS NULL
    ) INTO v_has_cred;

    IF NOT COALESCE(v_has_cred, false) THEN
      RETURN jsonb_build_object('allowed', false, 'code', 'BYOK_NOT_CONFIGURED');
    END IF;
  END IF;

  RETURN jsonb_build_object('allowed', true);
END;
$$;

REVOKE ALL ON FUNCTION public.assert_student_ai_individual_access(BOOLEAN) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.assert_student_ai_individual_access(BOOLEAN) FROM anon;
GRANT EXECUTE ON FUNCTION public.assert_student_ai_individual_access(BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.assert_student_ai_individual_access(BOOLEAN) TO service_role;

COMMENT ON FUNCTION public.assert_student_ai_individual_access(BOOLEAN) IS
  '050 IA-A.2.4 — fail-closed: perfil aluno + consentimento + BYOK opcional; identidade somente auth.uid().';

-- ---------------------------------------------------------------------------
-- Estender rate limit 031 para operações de credencial BYOK
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._ai_proxy_rate_limit_for_operation(p_operation TEXT)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_operation IN ('vision', 'image_edit') THEN 20
    WHEN p_operation IN ('grounded', 'maps') THEN 15
    WHEN p_operation = 'tts' THEN 10
    WHEN p_operation = 'moderate' THEN 40
    WHEN p_operation = 'video' THEN 3
    WHEN p_operation = 'byok_upsert' THEN 5
    WHEN p_operation = 'byok_validate' THEN 15
    WHEN p_operation = '__global__' THEN 120
    ELSE 60
  END;
$$;