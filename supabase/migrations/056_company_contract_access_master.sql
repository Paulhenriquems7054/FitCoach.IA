-- FitCoach.IA — MASTER-03: vigência contratual e liberação operacional (Super Admin)
-- Depende de: 017, 036, 037, 055 (company_payment_records, listagem enriquecida).
-- LOCAL — não aplicar no Hosted sem autorização.

-- Payload opcional em join_code_events (reutiliza auditoria existente)
ALTER TABLE public.join_code_events
  ADD COLUMN IF NOT EXISTS payload JSONB NOT NULL DEFAULT '{}'::jsonb;

-- ---------------------------------------------------------------------------
-- Helper: evento administrativo Master (SECURITY DEFINER interno)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._platform_master_insert_event(
  p_company_id UUID,
  p_actor UUID,
  p_event TEXT,
  p_payload JSONB DEFAULT '{}'::jsonb
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  INSERT INTO public.join_code_events (company_id, actor_user_id, event, payload)
  VALUES (p_company_id, p_actor, left(p_event, 80), coalesce(p_payload, '{}'::jsonb));
END;
$$;

REVOKE ALL ON FUNCTION public._platform_master_insert_event(UUID, UUID, TEXT, JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._platform_master_insert_event(UUID, UUID, TEXT, JSONB) FROM anon, authenticated;

-- ---------------------------------------------------------------------------
-- Validar intervalo contratual
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public._platform_master_validate_contract_dates(
  p_started TIMESTAMPTZ,
  p_expires TIMESTAMPTZ
)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT p_started IS NOT NULL
    AND p_expires IS NOT NULL
    AND p_expires > p_started;
$$;

-- ---------------------------------------------------------------------------
-- Atualizar vigência / plano (não altera status operacional nem payment_status)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_company_contract_platform_super_admin(p_payload JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := (p_payload->>'company_id')::uuid;
  v_started TIMESTAMPTZ;
  v_expires TIMESTAMPTZ;
  v_plan TEXT;
  v_max INT;
  v_plan_display TEXT;
  v_row public.companies%ROWTYPE;
  v_event TEXT := coalesce(nullif(trim(p_payload->>'event_kind'), ''), 'master_contract_updated');
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = cid;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  BEGIN
    v_started := (p_payload->>'started_at')::timestamptz;
    v_expires := (p_payload->>'expires_at')::timestamptz;
  EXCEPTION
    WHEN OTHERS THEN
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_dates');
  END;

  IF NOT public._platform_master_validate_contract_dates(v_started, v_expires) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_dates');
  END IF;

  IF v_event NOT IN ('master_contract_updated', 'master_contract_renewed') THEN
    v_event := 'master_contract_updated';
  END IF;

  IF p_payload ? 'plan_type' AND nullif(trim(p_payload->>'plan_type'), '') IS NOT NULL THEN
    v_plan := trim(p_payload->>'plan_type');
    SELECT sp.display_name INTO v_plan_display
    FROM public.subscription_plans sp WHERE sp.name = v_plan LIMIT 1;
    IF v_plan_display IS NULL THEN
      RETURN jsonb_build_object('ok', false, 'error', 'plan_not_found');
    END IF;
  ELSE
    v_plan := v_row.plan_type;
    v_plan_display := v_row.plan_name;
  END IF;

  IF p_payload ? 'max_licenses' THEN
    v_max := (p_payload->>'max_licenses')::int;
    IF v_max IS NULL OR v_max < 1 THEN
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_max_licenses');
    END IF;
  ELSE
    v_max := v_row.max_licenses;
  END IF;

  UPDATE public.companies c
  SET
    started_at = v_started,
    expires_at = v_expires,
    next_billing_date = v_expires,
    plan_type = v_plan,
    plan_name = coalesce(v_plan_display, c.plan_name),
    max_licenses = v_max,
    updated_at = NOW()
  WHERE c.id = cid
  RETURNING * INTO v_row;

  PERFORM public._platform_master_insert_event(
    cid, uid, v_event,
    jsonb_build_object(
      'started_at', v_started,
      'expires_at', v_expires,
      'plan_type', v_plan,
      'max_licenses', v_max
    )
  );

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_row.id,
    'started_at', v_row.started_at,
    'expires_at', v_row.expires_at,
    'plan_type', v_row.plan_type,
    'max_licenses', v_row.max_licenses,
    'status', v_row.status,
    'payment_status', v_row.payment_status
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'update_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.update_company_contract_platform_super_admin(JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.update_company_contract_platform_super_admin(JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.update_company_contract_platform_super_admin(JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_company_contract_platform_super_admin(JSONB) TO service_role;

-- ---------------------------------------------------------------------------
-- Liberar acesso operacional (exige payment_status = paid + vigência válida)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.release_company_access_platform_super_admin(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.companies%ROWTYPE;
  v_now TIMESTAMPTZ := NOW();
  v_addr JSONB;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_company_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
  END IF;

  IF v_row.started_at IS NULL OR v_row.expires_at IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'contract_incomplete');
  END IF;

  IF NOT public._platform_master_validate_contract_dates(v_row.started_at, v_row.expires_at) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_dates');
  END IF;

  IF v_row.expires_at <= v_now THEN
    RETURN jsonb_build_object('ok', false, 'error', 'contract_expired');
  END IF;

  IF v_row.started_at > v_now + interval '1 day' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'contract_not_started');
  END IF;

  v_addr := coalesce(v_row.address, '{}'::jsonb)
    || jsonb_build_object(
      'access_granted_at', to_jsonb(v_now),
      'access_granted_by', to_jsonb(uid)
    );

  UPDATE public.companies c
  SET status = 'active', address = v_addr, updated_at = v_now
  WHERE c.id = p_company_id
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g
    SET is_active = true WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  PERFORM public._platform_master_insert_event(
    p_company_id, uid, 'master_access_released',
    jsonb_build_object('payment_status', v_row.payment_status, 'expires_at', v_row.expires_at)
  );

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_row.id,
    'status', v_row.status,
    'access_granted_at', v_now
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'release_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.release_company_access_platform_super_admin(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.release_company_access_platform_super_admin(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.release_company_access_platform_super_admin(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.release_company_access_platform_super_admin(UUID) TO service_role;

-- ---------------------------------------------------------------------------
-- Suspender acesso
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.suspend_company_access_platform_super_admin(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.companies%ROWTYPE;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  UPDATE public.companies c
  SET status = 'suspended', updated_at = NOW()
  WHERE c.id = p_company_id
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g SET is_active = false WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  PERFORM public._platform_master_insert_event(
    p_company_id, uid, 'master_access_suspended', '{}'::jsonb
  );

  RETURN jsonb_build_object('ok', true, 'company_id', v_row.id, 'status', v_row.status);
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'suspend_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.suspend_company_access_platform_super_admin(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.suspend_company_access_platform_super_admin(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.suspend_company_access_platform_super_admin(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.suspend_company_access_platform_super_admin(UUID) TO service_role;

-- ---------------------------------------------------------------------------
-- Reativar (após suspensão; vigência não vencida; pagamento pago)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.reactivate_company_access_platform_super_admin(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.companies%ROWTYPE;
  v_now TIMESTAMPTZ := NOW();
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  IF v_row.status IS DISTINCT FROM 'suspended' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_suspended');
  END IF;

  IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
  END IF;

  IF v_row.expires_at IS NULL OR v_row.expires_at <= v_now THEN
    RETURN jsonb_build_object('ok', false, 'error', 'contract_expired');
  END IF;

  UPDATE public.companies c
  SET status = 'active', updated_at = v_now
  WHERE c.id = p_company_id
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g SET is_active = true WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  PERFORM public._platform_master_insert_event(
    p_company_id, uid, 'master_access_reactivated', '{}'::jsonb
  );

  RETURN jsonb_build_object('ok', true, 'company_id', v_row.id, 'status', v_row.status);
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'reactivate_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.reactivate_company_access_platform_super_admin(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.reactivate_company_access_platform_super_admin(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.reactivate_company_access_platform_super_admin(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reactivate_company_access_platform_super_admin(UUID) TO service_role;

-- ---------------------------------------------------------------------------
-- Listar eventos administrativos Master (join_code_events)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_company_master_admin_events_platform_super_admin(
  p_company_id UUID,
  p_limit INT DEFAULT 30
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_limit INT;
  rows JSONB;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  v_limit := least(greatest(coalesce(p_limit, 30), 1), 100);

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id', e.id,
    'event', e.event,
    'actor_user_id', e.actor_user_id,
    'created_at', e.created_at,
    'payload', coalesce(e.payload, '{}'::jsonb)
  ) ORDER BY e.created_at DESC), '[]'::jsonb)
  INTO rows
  FROM (
    SELECT je.*
    FROM public.join_code_events je
    WHERE je.company_id = p_company_id
      AND je.event LIKE 'master_%'
    ORDER BY je.created_at DESC
    LIMIT v_limit
  ) e;

  RETURN jsonb_build_object('ok', true, 'events', rows);
END;
$$;

REVOKE ALL ON FUNCTION public.list_company_master_admin_events_platform_super_admin(UUID, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_company_master_admin_events_platform_super_admin(UUID, INT) FROM anon;
GRANT EXECUTE ON FUNCTION public.list_company_master_admin_events_platform_super_admin(UUID, INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_company_master_admin_events_platform_super_admin(UUID, INT) TO service_role;

-- ---------------------------------------------------------------------------
-- Enriquecer listagem 036/055: started_at, licenças, access_granted_at
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_companies_for_platform_super_admin()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  rows JSONB;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', c.id,
        'name', c.name,
        'email', c.email,
        'plan_type', c.plan_type,
        'plan_name', c.plan_name,
        'max_licenses', c.max_licenses,
        'status', c.status,
        'payment_status', c.payment_status,
        'join_code', c.join_code,
        'master_code', c.master_code,
        'owner_id', c.owner_id,
        'expires_at', c.expires_at,
        'started_at', c.started_at,
        'created_at', c.created_at,
        'access_granted_at', c.address->>'access_granted_at',
        'licenses_used', public.count_company_student_licenses(c.id),
        'payments_count', coalesce(pay.payments_count, 0),
        'last_payment_amount', pay.last_payment_amount,
        'last_payment_received_at', pay.last_payment_received_at,
        'last_payment_method', pay.last_payment_method
      )
      ORDER BY c.created_at DESC
    ),
    '[]'::jsonb
  )
  INTO rows
  FROM public.companies c
  LEFT JOIN (
    SELECT
      r.company_id,
      COUNT(*)::int AS payments_count,
      (array_agg(r.amount ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_amount,
      (array_agg(r.received_at ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_received_at,
      (array_agg(r.payment_method ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_method
    FROM public.company_payment_records r
    WHERE r.status = 'recorded'
    GROUP BY r.company_id
  ) pay ON pay.company_id = c.id;

  RETURN jsonb_build_object('ok', true, 'companies', rows);
END;
$$;

REVOKE ALL ON FUNCTION public.list_companies_for_platform_super_admin() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_companies_for_platform_super_admin() FROM anon;
GRANT EXECUTE ON FUNCTION public.list_companies_for_platform_super_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_companies_for_platform_super_admin() TO service_role;

COMMENT ON FUNCTION public.list_companies_for_platform_super_admin() IS
  'Painel Master: companies + financeiro (055) + vigência/acesso (056).';