-- ============================================================================
-- FitCoach.IA — 051 IA-A.2.6: correções A25-P1/P2 (BYOK rate, inflight, gates)
-- Depende de: 031 (rate), 050 (consent gates)
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização explícita.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- P2-02: reforço do gate de perfil (users.role developer + platform roles)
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
  v_saas_role TEXT;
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

  SELECT u.gym_role, u.tenant_role, COALESCE(u.access_blocked, false), u.role
    INTO v_gym_role, v_tenant_role, v_access_blocked, v_saas_role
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

  RETURN jsonb_build_object('allowed', false, 'code', 'STUDENT_PROFILE_REQUIRED');
END;
$$;

-- P2-01: RPC interna — sem EXECUTE para cliente
REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM anon;
REVOKE ALL ON FUNCTION public._student_ai_individual_profile_gate(UUID) FROM authenticated;

-- ---------------------------------------------------------------------------
-- P2-03: perfil elegível apenas (sem consentimento / BYOK)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.assert_student_ai_individual_profile_only()
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'UNAUTHENTICATED');
  END IF;
  RETURN public._student_ai_individual_profile_gate(uid);
END;
$$;

REVOKE ALL ON FUNCTION public.assert_student_ai_individual_profile_only() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.assert_student_ai_individual_profile_only() FROM anon;
GRANT EXECUTE ON FUNCTION public.assert_student_ai_individual_profile_only() TO authenticated;
GRANT EXECUTE ON FUNCTION public.assert_student_ai_individual_profile_only() TO service_role;

COMMENT ON FUNCTION public.assert_student_ai_individual_profile_only() IS
  '051 IA-A.2.6 — somente elegibilidade de perfil aluno; sem consent/BYOK (status UI).';

-- ---------------------------------------------------------------------------
-- P1-01 / P1-02: limites BYOK + consume sem inflight/__global__ para byok_*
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

REVOKE ALL ON FUNCTION public._ai_proxy_rate_limit_for_operation(TEXT) FROM PUBLIC;

CREATE OR REPLACE FUNCTION public.ai_proxy_rate_limit_consume(
  p_user_id UUID,
  p_operation TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_op TEXT;
  v_bucket TIMESTAMPTZ;
  v_limit_op INTEGER;
  v_limit_global INTEGER;
  v_count_op INTEGER;
  v_count_global INTEGER;
  v_max_inflight CONSTANT INTEGER := 3;
  v_stale INTERVAL := INTERVAL '5 minutes';
  v_inflight INTEGER;
  v_inflight_updated TIMESTAMPTZ;
  v_byok BOOLEAN;
BEGIN
  IF p_user_id IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'unauthorized');
  END IF;

  v_op := lower(trim(both from coalesce(p_operation, 'text')));
  IF v_op = '' THEN
    v_op := 'text';
  END IF;

  v_byok := v_op IN ('byok_upsert', 'byok_validate');

  IF NOT v_byok AND v_op NOT IN (
    'text', 'vision', 'moderate', 'grounded', 'maps', 'tts', 'video', 'image_edit', 'live'
  ) THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'operation_not_allowed');
  END IF;

  IF v_byok THEN
    v_bucket := date_trunc('minute', clock_timestamp());
    v_limit_op := public._ai_proxy_rate_limit_for_operation(v_op);

    INSERT INTO public.ai_proxy_rate_buckets (user_id, operation, bucket_start, request_count, updated_at)
    VALUES (p_user_id, v_op, v_bucket, 1, clock_timestamp())
    ON CONFLICT (user_id, operation, bucket_start)
    DO UPDATE SET
      request_count = public.ai_proxy_rate_buckets.request_count + 1,
      updated_at = clock_timestamp()
    RETURNING request_count INTO v_count_op;

    IF v_count_op > v_limit_op THEN
      RETURN jsonb_build_object(
        'allowed', false,
        'code', 'rate_limit_exceeded',
        'operation', v_op,
        'retry_after_seconds', 60
      );
    END IF;

    DELETE FROM public.ai_proxy_rate_buckets
    WHERE updated_at < clock_timestamp() - INTERVAL '3 hours';

    RETURN jsonb_build_object('allowed', true, 'operation', v_op);
  END IF;

  v_bucket := date_trunc('minute', clock_timestamp());

  INSERT INTO public.ai_proxy_inflight (user_id, active_count, updated_at)
  VALUES (p_user_id, 0, clock_timestamp())
  ON CONFLICT (user_id) DO NOTHING;

  SELECT active_count, updated_at
    INTO v_inflight, v_inflight_updated
  FROM public.ai_proxy_inflight
  WHERE user_id = p_user_id
  FOR UPDATE;

  IF v_inflight_updated < clock_timestamp() - v_stale AND v_inflight > 0 THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = 0, updated_at = clock_timestamp()
    WHERE user_id = p_user_id
    RETURNING active_count INTO v_inflight;
  END IF;

  IF v_inflight >= v_max_inflight THEN
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'concurrent_limit_exceeded',
      'retry_after_seconds', 30
    );
  END IF;

  UPDATE public.ai_proxy_inflight
  SET active_count = active_count + 1, updated_at = clock_timestamp()
  WHERE user_id = p_user_id;

  v_limit_op := public._ai_proxy_rate_limit_for_operation(v_op);
  v_limit_global := public._ai_proxy_rate_limit_for_operation('__global__');

  INSERT INTO public.ai_proxy_rate_buckets (user_id, operation, bucket_start, request_count, updated_at)
  VALUES (p_user_id, v_op, v_bucket, 1, clock_timestamp())
  ON CONFLICT (user_id, operation, bucket_start)
  DO UPDATE SET
    request_count = public.ai_proxy_rate_buckets.request_count + 1,
    updated_at = clock_timestamp()
  RETURNING request_count INTO v_count_op;

  IF v_count_op > v_limit_op THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = GREATEST(active_count - 1, 0), updated_at = clock_timestamp()
    WHERE user_id = p_user_id;
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'rate_limit_exceeded',
      'operation', v_op,
      'retry_after_seconds', 60
    );
  END IF;

  INSERT INTO public.ai_proxy_rate_buckets (user_id, operation, bucket_start, request_count, updated_at)
  VALUES (p_user_id, '__global__', v_bucket, 1, clock_timestamp())
  ON CONFLICT (user_id, operation, bucket_start)
  DO UPDATE SET
    request_count = public.ai_proxy_rate_buckets.request_count + 1,
    updated_at = clock_timestamp()
  RETURNING request_count INTO v_count_global;

  IF v_count_global > v_limit_global THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = GREATEST(active_count - 1, 0), updated_at = clock_timestamp()
    WHERE user_id = p_user_id;
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'rate_limit_exceeded',
      'operation', '__global__',
      'retry_after_seconds', 60
    );
  END IF;

  DELETE FROM public.ai_proxy_rate_buckets
  WHERE updated_at < clock_timestamp() - INTERVAL '3 hours';

  RETURN jsonb_build_object('allowed', true, 'operation', v_op);
END;
$$;

COMMENT ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) IS
  '051 — Gemini: inflight+global; BYOK: só bucket por operação (sem inflight).';