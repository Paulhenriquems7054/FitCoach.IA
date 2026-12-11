-- 047 — espelha companies → gyms antes de users.academy_id (FK users_academy_id_fkey → gyms)

CREATE OR REPLACE FUNCTION public._ensure_gym_row_for_company(comp public.companies)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF to_regclass('public.gyms') IS NULL THEN
    RETURN;
  END IF;

  INSERT INTO public.gyms (id, name, email, is_active)
  VALUES (
    comp.id::text,
    left(comp.name, 500),
    comp.email,
    comp.status = 'active'
  )
  ON CONFLICT (id) DO UPDATE
  SET
    name = EXCLUDED.name,
    email = EXCLUDED.email,
    is_active = EXCLUDED.is_active,
    updated_at = NOW();
EXCEPTION
  WHEN undefined_column THEN
    INSERT INTO public.gyms (id, name, email, is_active)
    VALUES (comp.id::text, left(comp.name, 500), comp.email, true)
    ON CONFLICT (id) DO NOTHING;
END;
$$;

REVOKE ALL ON FUNCTION public._ensure_gym_row_for_company(public.companies) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._ensure_gym_row_for_company(public.companies) FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public._redeem_master_code_apply(p_uid UUID, comp public.companies)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_preserve_legacy BOOLEAN := false;
  v_has_academias_id BOOLEAN := false;
  v_has_cl BOOLEAN;
  v_has_cm BOOLEAN;
  v_cl_has_seat_role BOOLEAN := false;
  v_gym_udt TEXT;
  v_academy_udt TEXT;
  v_company_key TEXT := comp.id::text;
BEGIN
  PERFORM public.ensure_public_user_profile_from_auth(p_uid);
  PERFORM public._ensure_gym_row_for_company(comp);

  v_has_cl := to_regclass('public.company_licenses') IS NOT NULL;
  v_has_cm := to_regclass('public.company_memberships') IS NOT NULL;
  v_has_academias_id := public._users_has_column('academias_id');
  v_gym_udt := public._users_column_udt('gym_id');
  v_academy_udt := public._users_column_udt('academy_id');

  IF v_has_cl THEN
    SELECT EXISTS (
      SELECT 1 FROM information_schema.columns c
      WHERE c.table_schema = 'public' AND c.table_name = 'company_licenses' AND c.column_name = 'seat_role'
    ) INTO v_cl_has_seat_role;

    IF v_cl_has_seat_role THEN
      EXECUTE $q$
        SELECT EXISTS (
          SELECT 1 FROM public.company_licenses cl
          WHERE cl.user_id = $1 AND cl.status = 'active'
            AND cl.company_id IS DISTINCT FROM $2
            AND COALESCE(cl.seat_role, 'student') = 'student'
        )
      $q$ INTO v_preserve_legacy USING p_uid, comp.id;
    ELSE
      EXECUTE $q$
        SELECT EXISTS (
          SELECT 1 FROM public.company_licenses cl
          WHERE cl.user_id = $1 AND cl.status = 'active'
            AND cl.company_id IS DISTINCT FROM $2
        )
      $q$ INTO v_preserve_legacy USING p_uid, comp.id;
    END IF;
  END IF;

  IF v_has_cm THEN
    EXECUTE $q$
      SELECT $3 OR EXISTS (
        SELECT 1 FROM public.company_memberships m
        WHERE m.user_id = $1 AND m.company_id IS DISTINCT FROM $2
          AND m.status = 'active' AND m.role = 'student'
      )
    $q$ INTO v_preserve_legacy USING p_uid, comp.id, v_preserve_legacy;

    EXECUTE $q$
      SELECT $3 OR EXISTS (
        SELECT 1 FROM public.company_memberships m
        WHERE m.user_id = $1 AND m.company_id IS DISTINCT FROM $2
          AND m.status = 'active'
          AND m.role IN ('instructor', 'personal_trainer', 'admin')
      )
    $q$ INTO v_preserve_legacy USING p_uid, comp.id, v_preserve_legacy;
  END IF;

  IF public._users_has_column('tenant_role') THEN
    EXECUTE $q$
      SELECT $2 OR EXISTS (
        SELECT 1 FROM public.users u
        WHERE u.id = $1 AND u.tenant_role IN ('personal', 'personal_trainer')
      )
    $q$ INTO v_preserve_legacy USING p_uid, v_preserve_legacy;
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
  PERFORM set_config('app.billing_trusted_uid', p_uid::text, true);

  IF v_has_cm THEN
    INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
    VALUES (comp.id, p_uid, 'owner', 'active', false)
    ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
    SET role = 'owner', status = 'active', consumes_seat = false, updated_at = NOW();
  END IF;

  IF public._users_has_column('gym_id') THEN
    IF v_gym_udt = 'uuid' THEN
      UPDATE public.users u
      SET gym_id = CASE
        WHEN v_preserve_legacy AND u.gym_id IS NOT NULL AND u.gym_id IS DISTINCT FROM comp.id
          THEN u.gym_id ELSE comp.id END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    ELSE
      UPDATE public.users u
      SET gym_id = CASE
        WHEN v_preserve_legacy AND u.gym_id IS NOT NULL AND u.gym_id::text IS DISTINCT FROM v_company_key
          THEN u.gym_id ELSE v_company_key END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    END IF;
  END IF;

  IF public._users_has_column('academy_id') THEN
    IF v_academy_udt = 'uuid' THEN
      UPDATE public.users u
      SET academy_id = CASE
        WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id IS DISTINCT FROM comp.id
          THEN u.academy_id ELSE comp.id END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    ELSE
      UPDATE public.users u
      SET academy_id = CASE
        WHEN v_preserve_legacy AND u.academy_id IS NOT NULL AND u.academy_id::text IS DISTINCT FROM v_company_key
          THEN u.academy_id ELSE v_company_key END,
        updated_at = NOW()
      WHERE u.id = p_uid;
    END IF;
  END IF;

  IF public._users_has_column('gym_role')
     AND public._users_has_column('tenant_role')
     AND public._users_has_column('is_gym_managed')
     AND public._users_has_column('plan_type')
  THEN
    UPDATE public.users u
    SET
      gym_role = CASE WHEN v_preserve_legacy THEN COALESCE(u.gym_role, 'admin') ELSE 'admin' END,
      tenant_role = CASE WHEN v_preserve_legacy THEN u.tenant_role ELSE 'admin_academy' END,
      is_gym_managed = CASE WHEN v_preserve_legacy THEN u.is_gym_managed ELSE true END,
      plan_type = COALESCE(comp.plan_type, u.plan_type),
      updated_at = NOW()
    WHERE u.id = p_uid;
  END IF;

  IF v_has_academias_id THEN
    UPDATE public.users u
    SET academias_id = CASE
      WHEN v_preserve_legacy AND u.academias_id IS NOT NULL AND u.academias_id IS DISTINCT FROM comp.id
        THEN u.academias_id ELSE comp.id END,
      updated_at = NOW()
    WHERE u.id = p_uid;
  END IF;
END;
$$;

COMMENT ON FUNCTION public._redeem_master_code_apply(UUID, public.companies) IS
  '047: ensure gyms + academy_id compatível com FK gyms(id TEXT).';