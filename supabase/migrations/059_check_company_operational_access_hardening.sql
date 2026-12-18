-- FitCoach.IA — MASTER-03.5: autorização por tenant + retorno mínimo (RPC check)
-- Depende de: 017, 023 (licenças/memberships), 055–058.
-- LOCAL — não aplicar no Hosted sem autorização.
-- Substitui apenas public.check_company_operational_access(UUID).

-- ---------------------------------------------------------------------------
-- Quem pode invocar o check operacional (espelha vínculos usados no app)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._user_may_query_company_operational_access(
  p_uid UUID,
  p_company_id UUID
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF p_uid IS NULL OR p_company_id IS NULL THEN
    RETURN false;
  END IF;

  IF public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.companies c
    WHERE c.id = p_company_id AND c.owner_id = p_uid
  ) THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_licenses cl
    WHERE cl.company_id = p_company_id
      AND cl.user_id = p_uid
      AND cl.status = 'active'
      AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
  ) THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_memberships m
    WHERE m.company_id = p_company_id
      AND m.user_id = p_uid
      AND m.status = 'active'
      AND lower(trim(m.role)) IN (
        'owner', 'admin', 'instructor', 'personal_trainer',
        'trainer', 'receptionist', 'personal'
      )
  ) THEN
    RETURN true;
  END IF;

  RETURN false;
END;
$$;

REVOKE ALL ON FUNCTION public._user_may_query_company_operational_access(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._user_may_query_company_operational_access(UUID, UUID) FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- Gate operacional: autorização + política 057 + retorno mínimo
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_company_operational_access(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.companies%ROWTYPE;
  v_requires_master_release BOOLEAN;
  v_granted TIMESTAMPTZ;
  v_sub public.user_subscriptions%ROWTYPE;
  v_has_confirmed_pix BOOLEAN;
  v_is_super BOOLEAN;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'forbidden');
  END IF;

  IF p_company_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'forbidden');
  END IF;

  v_is_super := public.current_user_has_platform_role('platform_super_admin');

  IF NOT public._user_may_query_company_operational_access(uid, p_company_id) THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'forbidden');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id;
  IF NOT FOUND THEN
    IF v_is_super THEN
      RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'not_found');
    END IF;
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'forbidden');
  END IF;

  v_requires_master_release := public.company_requires_explicit_master_release(v_row);

  IF v_row.status IS DISTINCT FROM 'active' THEN
    RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'company_inactive');
  END IF;

  IF NOT public.is_company_payment_allowed(v_row.payment_status) THEN
    RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'payment_required');
  END IF;

  v_has_confirmed_pix := EXISTS (
    SELECT 1
    FROM public.company_payment_records r
    WHERE r.company_id = p_company_id
      AND r.status = 'recorded'
      AND r.confirmed_at IS NOT NULL
  );

  IF v_requires_master_release THEN
    IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'payment_not_confirmed');
    END IF;
    IF NOT v_has_confirmed_pix THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'manual_payment_not_confirmed');
    END IF;
    v_granted := public.company_effective_access_granted_at(v_row);
    IF v_granted IS NULL THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'access_not_released');
    END IF;
  END IF;

  IF v_row.started_at IS NOT NULL AND v_row.started_at > NOW() THEN
    RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'contract_not_started');
  END IF;

  IF v_row.expires_at IS NOT NULL AND v_row.expires_at <= NOW() THEN
    RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'contract_expired');
  END IF;

  IF v_row.subscription_id IS NOT NULL THEN
    SELECT * INTO v_sub
    FROM public.user_subscriptions us
    WHERE us.id = v_row.subscription_id;

    IF NOT FOUND THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'subscription_missing');
    END IF;

    IF v_sub.status IS DISTINCT FROM 'active' THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'subscription_inactive');
    END IF;

    IF v_sub.current_period_end IS NULL THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'subscription_period_unknown');
    END IF;

    IF v_sub.current_period_end <= NOW() THEN
      RETURN jsonb_build_object('ok', true, 'allowed', false, 'code', 'subscription_expired');
    END IF;
  END IF;

  RETURN jsonb_build_object('ok', true, 'allowed', true, 'code', 'operational_ok');
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'allowed', false, 'code', 'check_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.check_company_operational_access(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.check_company_operational_access(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.check_company_operational_access(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_company_operational_access(UUID) TO service_role;

COMMENT ON FUNCTION public.check_company_operational_access(UUID) IS
  'MASTER-03.5: gate operacional com auth.uid + vínculo tenant; retorno mínimo (allowed, code).';

-- Homologação (somente quando autorizado): aplicar após 058 no mesmo ambiente.
--   supabase db push   OU   executar este arquivo no SQL Editor de staging.
-- Não aplicado neste repositório durante MASTER-03.5.