-- FitCoach.IA — 041: garantir public.users antes do claim (Auth sem trigger / Add User manual)
-- Aplique após 040 se redeem_master_code retorna claim_failed.

CREATE OR REPLACE FUNCTION public.ensure_public_user_profile_from_auth(p_uid UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  au RECORD;
  user_nome TEXT;
  user_username TEXT;
BEGIN
  IF p_uid IS NULL THEN
    RETURN;
  END IF;

  IF EXISTS (SELECT 1 FROM public.users u WHERE u.id = p_uid) THEN
    RETURN;
  END IF;

  SELECT id, email, raw_user_meta_data
  INTO au
  FROM auth.users
  WHERE id = p_uid;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'ensure_public_user_profile_from_auth: auth user % not found', p_uid;
  END IF;

  user_nome := COALESCE(
    au.raw_user_meta_data->>'nome',
    au.raw_user_meta_data->>'name',
    SPLIT_PART(COALESCE(au.email, ''), '@', 1),
    'Usuario'
  );

  user_username := COALESCE(
    NULLIF(trim(au.raw_user_meta_data->>'username'), ''),
    LOWER(REGEXP_REPLACE(SPLIT_PART(COALESCE(au.email, ''), '@', 1), '[^a-zA-Z0-9_]', '_', 'g'))
  );

  IF user_username IS NULL OR user_username = '' THEN
    user_username := 'user_' || left(replace(p_uid::text, '-', ''), 12);
  END IF;

  WHILE EXISTS (SELECT 1 FROM public.users u WHERE u.username = user_username) LOOP
    user_username := user_username || '_' || FLOOR(RANDOM() * 10000)::TEXT;
  END LOOP;

  PERFORM set_config('app.trusted_billing_mutation', 'trusted_user_provision', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  INSERT INTO public.users (
    id, nome, username, email,
    plan_type, subscription_status,
    idade, genero, peso, altura, objetivo,
    points, discipline_score, completed_challenge_ids, is_anonymized,
    role,
    voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, text_msg_count_today,
    created_at, updated_at
  ) VALUES (
    p_uid, user_nome, user_username, au.email,
    'free', 'active',
    0, 'Masculino', 0, 0, 'perder peso',
    0, 0, ARRAY[]::TEXT[], false,
    'user',
    900, 0, 0, 0,
    NOW(), NOW()
  )
  ON CONFLICT (id) DO NOTHING;
END;
$$;

REVOKE ALL ON FUNCTION public.ensure_public_user_profile_from_auth(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.ensure_public_user_profile_from_auth(UUID) FROM anon, authenticated;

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
  PERFORM public.ensure_public_user_profile_from_auth(p_uid);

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

COMMENT ON FUNCTION public.ensure_public_user_profile_from_auth(UUID) IS
  '041: cria public.users a partir de auth.users (trusted_user_provision) se ausente — claim academia.';