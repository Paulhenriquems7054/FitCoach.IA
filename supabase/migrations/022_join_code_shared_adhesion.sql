-- ============================================================================
-- FitCoach.IA — Fase 024.6: código compartilhado de adesão (join_code)
-- NÃO aplicar automaticamente no Supabase Hosted.
-- Pré-requisitos: public.companies, public.company_licenses, pgcrypto (extensions)
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) Extensão e colunas em companies
-- ---------------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS join_code TEXT,
  ADD COLUMN IF NOT EXISTS join_code_version INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS join_code_rotated_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS join_code_revoked_at TIMESTAMPTZ;

CREATE UNIQUE INDEX IF NOT EXISTS idx_companies_join_code_upper
  ON public.companies (upper(trim(join_code)))
  WHERE join_code IS NOT NULL;

COMMENT ON COLUMN public.companies.join_code IS 'Código compartilhado de adesão de alunos (alta entropia); não expor via SELECT cliente';

-- ---------------------------------------------------------------------------
-- 2) company_memberships (staff sem vaga)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.company_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'instructor', 'personal_trainer', 'student')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked', 'expired')),
  consumes_seat BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT unique_company_membership_user UNIQUE (company_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_company_memberships_company ON public.company_memberships(company_id);
CREATE INDEX IF NOT EXISTS idx_company_memberships_user ON public.company_memberships(user_id);

ALTER TABLE public.company_memberships ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.company_memberships FROM PUBLIC;
REVOKE ALL ON TABLE public.company_memberships FROM anon;
GRANT SELECT ON TABLE public.company_memberships TO authenticated;

-- ---------------------------------------------------------------------------
-- 3) Auditoria e rate limit
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.join_code_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE SET NULL,
  actor_user_id UUID,
  event TEXT NOT NULL,
  error_code TEXT,
  code_version INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.join_code_attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id UUID,
  outcome TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_join_code_attempts_actor_time
  ON public.join_code_attempts(actor_user_id, created_at DESC);

REVOKE ALL ON TABLE public.join_code_events FROM PUBLIC;
REVOKE ALL ON TABLE public.join_code_events FROM anon, authenticated;

REVOKE ALL ON TABLE public.join_code_attempts FROM PUBLIC;
REVOKE ALL ON TABLE public.join_code_attempts FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4) Geração segura do join_code (~80 bits)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.generate_company_join_code()
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_code TEXT;
  v_try INT := 0;
BEGIN
  IF auth.role() IS DISTINCT FROM 'service_role'
     AND current_setting('app.trusted_billing_mutation', true) IS DISTINCT FROM 'webhook'
  THEN
    RAISE EXCEPTION 'forbidden';
  END IF;

  LOOP
    v_try := v_try + 1;
    v_code := 'FC-' || upper(encode(extensions.gen_random_bytes(10), 'hex'));
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.companies c WHERE upper(trim(c.join_code)) = v_code
    );
    IF v_try > 20 THEN
      RAISE EXCEPTION 'join_code_generation_failed';
    END IF;
  END LOOP;

  RETURN v_code;
END;
$$;

REVOKE ALL ON FUNCTION public.generate_company_join_code() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.generate_company_join_code() TO service_role;

-- ---------------------------------------------------------------------------
-- 5) Helpers internos
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.normalize_join_code(p_code TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT upper(trim(p_code));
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
    AND cl.status = 'active';
$$;

CREATE OR REPLACE FUNCTION public.is_company_payment_allowed(p_status TEXT)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT p_status IS NULL
    OR lower(trim(p_status)) IN ('paid', 'active', 'trialing');
$$;

CREATE OR REPLACE FUNCTION public.company_join_rate_limited(p_uid UUID, p_max INT, p_window_minutes INT)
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
  FROM public.join_code_attempts a
  WHERE a.actor_user_id = p_uid
    AND a.created_at > NOW() - make_interval(mins => p_window_minutes);
  RETURN cnt >= p_max;
END;
$$;

CREATE OR REPLACE FUNCTION public.log_join_code_attempt(p_uid UUID, p_outcome TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  INSERT INTO public.join_code_attempts(actor_user_id, outcome)
  VALUES (p_uid, p_outcome);
END;
$$;

CREATE OR REPLACE FUNCTION public.resolve_company_for_join_code(p_norm TEXT)
RETURNS public.companies
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  comp public.companies%ROWTYPE;
BEGIN
  SELECT * INTO comp
  FROM public.companies c
  WHERE c.join_code IS NOT NULL
    AND upper(trim(c.join_code)) = p_norm
  LIMIT 1;

  IF FOUND THEN
    RETURN comp;
  END IF;

  RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION public.assert_company_join_owner_or_admin(p_company_id UUID, p_uid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  ok BOOLEAN := false;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;

  SELECT true INTO ok
  FROM public.companies c
  WHERE c.id = p_company_id AND c.owner_id = p_uid
  LIMIT 1;

  IF ok THEN
    RETURN true;
  END IF;

  SELECT true INTO ok
  FROM public.company_memberships m
  WHERE m.company_id = p_company_id
    AND m.user_id = p_uid
    AND m.status = 'active'
    AND m.role IN ('owner', 'admin')
  LIMIT 1;

  RETURN COALESCE(ok, false);
END;
$$;

-- ---------------------------------------------------------------------------
-- 6) preview_company_join_code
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
  IF norm IS NULL OR length(norm) < 8 THEN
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

REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.preview_company_join_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- 7) redeem_company_join_code
-- ---------------------------------------------------------------------------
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

  INSERT INTO public.company_licenses (company_id, user_id, status, activated_at)
  VALUES (comp.id, uid, 'active', NOW())
  ON CONFLICT ON CONSTRAINT unique_user_company DO UPDATE
  SET status = 'active',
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

-- ---------------------------------------------------------------------------
-- 8) get_owner_join_code / rotate_company_join_code
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_owner_join_code(p_company_id UUID DEFAULT NULL)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := p_company_id;
  comp public.companies%ROWTYPE;
  masked TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL THEN
    SELECT c.id INTO cid
    FROM public.companies c
    WHERE c.owner_id = uid
    ORDER BY c.created_at DESC
    LIMIT 1;
  END IF;

  IF cid IS NULL OR NOT public.assert_company_join_owner_or_admin(cid, uid) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT * INTO comp FROM public.companies WHERE id = cid;

  IF comp.join_code IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'join_code_not_configured');
  END IF;

  masked := regexp_replace(comp.join_code, '^(.{2}).*(.{4})$', '\1****\2');

  RETURN jsonb_build_object(
    'ok', true,
    'join_code', comp.join_code,
    'join_code_masked', masked,
    'join_code_version', comp.join_code_version,
    'join_code_rotated_at', comp.join_code_rotated_at,
    'join_code_revoked_at', comp.join_code_revoked_at
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_owner_join_code(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_owner_join_code(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_owner_join_code(UUID) TO authenticated;

CREATE OR REPLACE FUNCTION public.rotate_company_join_code(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  new_code TEXT;
  comp public.companies%ROWTYPE;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF NOT public.assert_company_join_owner_or_admin(p_company_id, uid) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT * INTO comp FROM public.companies WHERE id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_code');
  END IF;

  LOOP
    new_code := 'FC-' || upper(encode(extensions.gen_random_bytes(10), 'hex'));
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.companies c WHERE upper(trim(c.join_code)) = new_code
    );
  END LOOP;

  UPDATE public.companies
  SET join_code = new_code,
      join_code_version = join_code_version + 1,
      join_code_rotated_at = NOW(),
      join_code_revoked_at = NULL,
      updated_at = NOW()
  WHERE id = p_company_id;

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (p_company_id, uid, 'rotate', (SELECT join_code_version FROM public.companies WHERE id = p_company_id));

  RETURN jsonb_build_object(
    'ok', true,
    'join_code', new_code,
    'join_code_version', (SELECT join_code_version FROM public.companies WHERE id = p_company_id),
    'join_code_rotated_at', NOW()
  );
END;
$$;

REVOKE ALL ON FUNCTION public.rotate_company_join_code(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.rotate_company_join_code(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.rotate_company_join_code(UUID) TO authenticated;

-- ---------------------------------------------------------------------------
-- 9) Proteger coluna join_code em companies (reforço)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'companies') THEN
    REVOKE SELECT (join_code) ON public.companies FROM PUBLIC, anon, authenticated;
  END IF;
EXCEPTION
  WHEN undefined_column THEN
    NULL;
END $$;

-- ---------------------------------------------------------------------------
-- 10) Trusted kind redeem_join (após migration 019 — reaplica função completa + kind)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
    trusted_kind TEXT := current_setting('app.trusted_billing_mutation', true);
    trusted_uid TEXT := current_setting('app.billing_trusted_uid', true);
    billing_changed BOOLEAN := FALSE;
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF trusted_kind = 'trusted_user_provision'
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            RETURN NEW;
        END IF;

        IF trusted_kind = 'auth_profile_provision'
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        IF auth.uid() IS NOT NULL AND NEW.id = auth.uid() THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        RAISE EXCEPTION 'INSERT em public.users não autorizado';
    END IF;

    IF trusted_kind IN (
        'redeem_master', 'redeem_join', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server',
        'usage_consume', 'profile_update'
    )
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        IF trusted_kind = 'profile_update' THEN
            billing_changed := (
                NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
                OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
                OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
                OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
                OR NEW.role IS DISTINCT FROM OLD.role
                OR NEW.voice_daily_limit_seconds IS DISTINCT FROM OLD.voice_daily_limit_seconds
                OR NEW.voice_used_today_seconds IS DISTINCT FROM OLD.voice_used_today_seconds
                OR NEW.voice_balance_upsell IS DISTINCT FROM OLD.voice_balance_upsell
            );
            IF billing_changed THEN
                RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
            END IF;
            RETURN NEW;
        END IF;
        IF trusted_kind = 'redeem_join' THEN
            IF NEW.gym_id IS DISTINCT FROM OLD.gym_id
                OR NEW.academy_id IS DISTINCT FROM OLD.academy_id
                OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
                OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
            THEN
                RAISE EXCEPTION 'Alteração de privilégio não permitida via redeem_join';
            END IF;
            RETURN NEW;
        END IF;
        RETURN NEW;
    END IF;

    IF NEW.username IS DISTINCT FROM OLD.username THEN
        RAISE EXCEPTION 'Alteração de username não permitida diretamente; use update_own_profile';
    END IF;

    billing_changed := (
        NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
        OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
        OR NEW.expiry_date IS DISTINCT FROM OLD.expiry_date
        OR NEW.gym_id IS DISTINCT FROM OLD.gym_id
        OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
        OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
        OR NEW.academy_id IS DISTINCT FROM OLD.academy_id
        OR NEW.is_gym_managed IS DISTINCT FROM OLD.is_gym_managed
        OR NEW.ai_subscription_status IS DISTINCT FROM OLD.ai_subscription_status
        OR NEW.ai_plan_type IS DISTINCT FROM OLD.ai_plan_type
        OR NEW.ai_trial_start_at IS DISTINCT FROM OLD.ai_trial_start_at
        OR NEW.ai_trial_end_at IS DISTINCT FROM OLD.ai_trial_end_at
        OR NEW.subscription_active IS DISTINCT FROM OLD.subscription_active
        OR NEW.trial_active IS DISTINCT FROM OLD.trial_active
        OR NEW.trial_expires_at IS DISTINCT FROM OLD.trial_expires_at
        OR NEW.role IS DISTINCT FROM OLD.role
        OR NEW.voice_daily_limit_seconds IS DISTINCT FROM OLD.voice_daily_limit_seconds
        OR NEW.voice_used_today_seconds IS DISTINCT FROM OLD.voice_used_today_seconds
        OR NEW.voice_balance_upsell IS DISTINCT FROM OLD.voice_balance_upsell
        OR NEW.boost_minutes_balance IS DISTINCT FROM OLD.boost_minutes_balance
        OR NEW.boost_expires_at IS DISTINCT FROM OLD.boost_expires_at
        OR NEW.saldo_voz_extra IS DISTINCT FROM OLD.saldo_voz_extra
        OR NEW.text_msg_count_today IS DISTINCT FROM OLD.text_msg_count_today
        OR NEW.last_usage_date IS DISTINCT FROM OLD.last_usage_date
        OR NEW.last_msg_date IS DISTINCT FROM OLD.last_msg_date
        OR NEW.trial_voice_total_seconds IS DISTINCT FROM OLD.trial_voice_total_seconds
        OR NEW.uso_texto IS DISTINCT FROM OLD.uso_texto
        OR NEW.uso_imagem IS DISTINCT FROM OLD.uso_imagem
        OR NEW.uso_voz_minutos IS DISTINCT FROM OLD.uso_voz_minutos
        OR NEW.periodo_uso_mes IS DISTINCT FROM OLD.periodo_uso_mes
        OR NEW.interacoes_demo_usadas IS DISTINCT FROM OLD.interacoes_demo_usadas
        OR NEW.modo_demo IS DISTINCT FROM OLD.modo_demo
    );

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

-- ---------------------------------------------------------------------------
-- 11) REVOKE validate_master_code para anon (hardening local; divergência Hosted)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'validate_master_code'
  ) THEN
    REVOKE ALL ON FUNCTION public.validate_master_code(TEXT) FROM anon;
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 12) Backfill join_code para empresas existentes (idempotente por linha)
-- ---------------------------------------------------------------------------
DO $$
DECLARE
  r RECORD;
  v_code TEXT;
BEGIN
  FOR r IN
    SELECT id FROM public.companies WHERE join_code IS NULL
  LOOP
    LOOP
      v_code := 'FC-' || upper(encode(extensions.gen_random_bytes(10), 'hex'));
      EXIT WHEN NOT EXISTS (
        SELECT 1 FROM public.companies c WHERE upper(trim(c.join_code)) = v_code
      );
    END LOOP;
    UPDATE public.companies SET join_code = v_code WHERE id = r.id AND join_code IS NULL;
  END LOOP;
EXCEPTION
  WHEN undefined_table THEN
    NULL;
  WHEN OTHERS THEN
    RAISE NOTICE 'join_code backfill skipped: %', SQLERRM;
END $$;