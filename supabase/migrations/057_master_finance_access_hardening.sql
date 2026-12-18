-- FitCoach.IA — MASTER-03.1: endurecimento financeiro/contrato/operação (Painel Master)
-- Depende de: 037, 055, 056.
-- LOCAL — não aplicar no Hosted sem autorização.

-- ---------------------------------------------------------------------------
-- Colunas: confirmação financeira explícita + metadados de liberação
-- ---------------------------------------------------------------------------
ALTER TABLE public.company_payment_records
  ADD COLUMN IF NOT EXISTS confirmed_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS confirmed_by_user_id UUID REFERENCES auth.users(id);

COMMENT ON COLUMN public.company_payment_records.confirmed_at IS
  'MASTER-03.1: confirmação administrativa explícita; recorded sem confirmed_at ≠ pagamento confirmado.';

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS access_granted_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS access_granted_by UUID REFERENCES auth.users(id);

COMMENT ON COLUMN public.companies.access_granted_at IS
  'MASTER-03.1: concessão operacional explícita (complementa join_code_events).';

-- ---------------------------------------------------------------------------
-- Política: academias cadastradas com PIX manual (pending_payment)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.company_requires_explicit_master_release(p_row public.companies)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
  SELECT lower(trim(coalesce(p_row.address->>'platform_commercial_kind', ''))) = 'pending_payment';
$$;

CREATE OR REPLACE FUNCTION public.company_effective_access_granted_at(p_row public.companies)
RETURNS TIMESTAMPTZ
LANGUAGE sql
STABLE
AS $$
  SELECT coalesce(
    p_row.access_granted_at,
    NULLIF(trim(coalesce(p_row.address->>'access_granted_at', '')), '')::timestamptz
  );
$$;

-- ---------------------------------------------------------------------------
-- 037 endurecida — somente dados cadastrais (sem status/pagamento/vigência)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_company_for_platform_super_admin(p_payload JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := (p_payload->>'company_id')::uuid;
  v_name TEXT;
  v_email TEXT;
  v_phone TEXT;
  v_cnpj TEXT;
  v_row public.companies%ROWTYPE;
  v_other UUID;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  IF p_payload ? 'status' OR p_payload ? 'payment_status' OR p_payload ? 'validity_days'
     OR p_payload ? 'started_at' OR p_payload ? 'expires_at' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'restricted_field');
  END IF;

  SELECT * INTO v_row FROM public.companies c WHERE c.id = cid;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  v_name := coalesce(nullif(trim(p_payload->>'name'), ''), v_row.name);
  v_email := lower(coalesce(nullif(trim(p_payload->>'email'), ''), v_row.email));
  v_phone := CASE WHEN p_payload ? 'phone' THEN nullif(trim(p_payload->>'phone'), '') ELSE v_row.phone END;
  v_cnpj := CASE WHEN p_payload ? 'cnpj' THEN nullif(trim(p_payload->>'cnpj'), '') ELSE v_row.cnpj END;

  IF v_name IS NULL OR v_name = '' OR v_email IS NULL OR v_email = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT c.id INTO v_other
  FROM public.companies c
  WHERE lower(c.email) = v_email AND c.id <> cid
  LIMIT 1;
  IF v_other IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'duplicate_email');
  END IF;

  UPDATE public.companies c
  SET
    name = left(v_name, 200),
    email = v_email,
    phone = v_phone,
    cnpj = v_cnpj,
    updated_at = NOW()
  WHERE c.id = cid
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g
    SET name = v_row.name, email = v_row.email
    WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', v_row.id,
    'name', v_row.name,
    'email', v_row.email,
    'plan_type', v_row.plan_type,
    'status', v_row.status,
    'payment_status', v_row.payment_status,
    'expires_at', v_row.expires_at
  );
EXCEPTION
  WHEN unique_violation THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unique_violation');
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'update_failed');
END;
$$;

COMMENT ON FUNCTION public.update_company_for_platform_super_admin(JSONB) IS
  'MASTER-03.1: edita nome/e-mail/contato. Status, pagamento e vigência usam RPCs 056/057.';

-- ---------------------------------------------------------------------------
-- Confirmar pagamento manual (PIX) — única via autorizada para payment_status=paid (pending_payment)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.confirm_company_manual_payment_platform_super_admin(p_payment_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  pay public.company_payment_records%ROWTYPE;
  comp public.companies%ROWTYPE;
  v_now TIMESTAMPTZ := NOW();
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_payment_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payload');
  END IF;

  SELECT * INTO pay FROM public.company_payment_records r WHERE r.id = p_payment_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'payment_not_found');
  END IF;

  IF pay.status IS DISTINCT FROM 'recorded' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payment_status');
  END IF;

  IF pay.confirmed_at IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'already_confirmed', 'payment_id', pay.id);
  END IF;

  SELECT * INTO comp FROM public.companies c WHERE c.id = pay.company_id FOR UPDATE;

  UPDATE public.company_payment_records r
  SET
    confirmed_at = v_now,
    confirmed_by_user_id = uid,
    updated_at = v_now
  WHERE r.id = pay.id
  RETURNING * INTO pay;

  IF public.company_requires_explicit_master_release(comp) THEN
    UPDATE public.companies c
    SET payment_status = 'paid', updated_at = v_now
  WHERE c.id = comp.id;
  ELSIF NOT public.is_company_payment_allowed(comp.payment_status) THEN
    UPDATE public.companies c
    SET payment_status = 'paid', updated_at = v_now
    WHERE c.id = comp.id;
  END IF;

  PERFORM public._platform_master_insert_event(
    comp.id, uid, 'master_payment_confirmed',
    jsonb_build_object(
      'payment_id', pay.id,
      'amount', pay.amount,
      'received_at', pay.received_at,
      'external_reference', pay.external_reference
    )
  );

  RETURN jsonb_build_object(
    'ok', true,
    'payment_id', pay.id,
    'company_id', pay.company_id,
    'confirmed_at', pay.confirmed_at
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'confirm_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.confirm_company_manual_payment_platform_super_admin(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.confirm_company_manual_payment_platform_super_admin(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.confirm_company_manual_payment_platform_super_admin(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_company_manual_payment_platform_super_admin(UUID) TO service_role;

-- ---------------------------------------------------------------------------
-- Anular registro não confirmado
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.void_company_manual_payment_platform_super_admin(p_payment_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  pay public.company_payment_records%ROWTYPE;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT * INTO pay FROM public.company_payment_records r WHERE r.id = p_payment_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'payment_not_found');
  END IF;

  IF pay.confirmed_at IS NOT NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'cannot_void_confirmed');
  END IF;

  IF pay.status IS DISTINCT FROM 'recorded' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payment_status');
  END IF;

  UPDATE public.company_payment_records r
  SET status = 'voided', updated_at = NOW()
  WHERE r.id = pay.id;

  PERFORM public._platform_master_insert_event(
    pay.company_id, uid, 'master_payment_voided',
    jsonb_build_object('payment_id', pay.id)
  );

  RETURN jsonb_build_object('ok', true, 'payment_id', pay.id);
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'void_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.void_company_manual_payment_platform_super_admin(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.void_company_manual_payment_platform_super_admin(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.void_company_manual_payment_platform_super_admin(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.void_company_manual_payment_platform_super_admin(UUID) TO service_role;

-- ---------------------------------------------------------------------------
-- Liberar acesso — exige confirmação financeira no fluxo pending_payment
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

  SELECT * INTO v_row FROM public.companies c WHERE c.id = p_company_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_found');
  END IF;

  IF public.company_requires_explicit_master_release(v_row) THEN
    IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
      RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.company_payment_records r
      WHERE r.company_id = p_company_id
        AND r.status = 'recorded'
        AND r.confirmed_at IS NOT NULL
    ) THEN
      RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
    END IF;
  ELSIF NOT public.is_company_payment_allowed(v_row.payment_status) THEN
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
  SET
    status = 'active',
    access_granted_at = v_now,
    access_granted_by = uid,
    address = v_addr,
    updated_at = v_now
  WHERE c.id = p_company_id
  RETURNING * INTO v_row;

  BEGIN
    UPDATE public.gyms g SET is_active = true WHERE g.id = v_row.id::text;
  EXCEPTION
    WHEN undefined_table THEN NULL;
  END;

  PERFORM public._platform_master_insert_event(
    p_company_id, uid, 'master_access_released',
    jsonb_build_object('payment_status', v_row.payment_status, 'expires_at', v_row.expires_at)
  );

  RETURN jsonb_build_object('ok', true, 'company_id', v_row.id, 'access_granted_at', v_now);
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'release_failed');
END;
$$;

-- ---------------------------------------------------------------------------
-- Resgate join code — vigência, liberação explícita (pending_payment); base 026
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
  IF NOT public.join_code_input_valid(norm) THEN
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

  IF comp.started_at IS NOT NULL AND comp.started_at > NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_not_started');
  END IF;

  IF comp.expires_at IS NOT NULL AND comp.expires_at <= NOW() THEN
    PERFORM public.log_join_code_attempt(uid, 'subscription_expired');
    RETURN jsonb_build_object('ok', false, 'error', 'subscription_expired');
  END IF;

  IF public.company_requires_explicit_master_release(comp)
     AND public.company_effective_access_granted_at(comp) IS NULL THEN
    PERFORM public.log_join_code_attempt(uid, 'academy_unavailable');
    RETURN jsonb_build_object('ok', false, 'error', 'academy_unavailable');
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

  INSERT INTO public.company_licenses (company_id, user_id, status, seat_role, activated_at)
  VALUES (comp.id, uid, 'active', 'student', NOW())
  ON CONFLICT ON CONSTRAINT unique_user_company DO UPDATE
  SET status = 'active',
      seat_role = 'student',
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
    gym_id = COALESCE(u.gym_id, comp.id::text),
    academy_id = COALESCE(u.academy_id, comp.id::text),
    tenant_role = CASE
      WHEN u.tenant_role IN ('personal', 'personal_trainer') THEN u.tenant_role
      ELSE COALESCE(u.tenant_role, 'student')
    END,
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

-- ---------------------------------------------------------------------------
-- Listagens enriquecidas
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_company_payment_records_platform_super_admin(
  p_company_id UUID,
  p_limit INT DEFAULT 50,
  p_offset INT DEFAULT 0
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  rows JSONB;
  v_limit INT;
  v_offset INT;
  v_total INT;
  v_has_more BOOLEAN;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_company_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.companies c WHERE c.id = p_company_id
  ) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  v_limit := coalesce(p_limit, 50);
  v_offset := coalesce(p_offset, 0);
  IF v_limit < 1 OR v_limit > 200 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_limit');
  END IF;
  IF v_offset < 0 OR v_offset > 100000 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_offset');
  END IF;

  SELECT COUNT(*)::int INTO v_total
  FROM public.company_payment_records r
  WHERE r.company_id = p_company_id;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', sub.id,
        'company_id', sub.company_id,
        'amount', sub.amount,
        'currency', sub.currency,
        'received_at', sub.received_at,
        'payment_method', sub.payment_method,
        'payment_source', sub.payment_source,
        'external_reference', sub.external_reference,
        'admin_notes', sub.admin_notes,
        'status', sub.status,
        'recorded_by_user_id', sub.recorded_by_user_id,
        'recorded_at', sub.recorded_at,
        'confirmed_at', sub.confirmed_at,
        'confirmed_by_user_id', sub.confirmed_by_user_id,
        'provider_payment_id', sub.provider_payment_id,
        'recorded_by_email', (
          SELECT u.email FROM auth.users u WHERE u.id = sub.recorded_by_user_id
        )
      )
    ),
    '[]'::jsonb
  )
  INTO rows
  FROM (
    SELECT r.*
    FROM public.company_payment_records r
    WHERE r.company_id = p_company_id
    ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC
    LIMIT v_limit
    OFFSET v_offset
  ) sub;

  v_has_more := (v_offset + v_limit) < v_total;

  RETURN jsonb_build_object(
    'ok', true,
    'payments', rows,
    'limit', v_limit,
    'offset', v_offset,
    'total_count', v_total,
    'has_more', v_has_more
  );
END;
$$;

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
        'access_granted_at', coalesce(
          c.access_granted_at::text,
          c.address->>'access_granted_at'
        ),
        'licenses_used', public.count_company_student_licenses(c.id),
        'payments_count', coalesce(pay.payments_count, 0),
        'confirmed_payments_count', coalesce(pay.confirmed_count, 0),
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
      COUNT(*) FILTER (WHERE r.status = 'recorded')::int AS payments_count,
      COUNT(*) FILTER (WHERE r.status = 'recorded' AND r.confirmed_at IS NOT NULL)::int AS confirmed_count,
      (array_agg(r.amount ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_amount,
      (array_agg(r.received_at ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_received_at,
      (array_agg(r.payment_method ORDER BY r.received_at DESC, r.recorded_at DESC, r.id DESC)
        FILTER (WHERE r.status = 'recorded'))[1] AS last_payment_method
    FROM public.company_payment_records r
    GROUP BY r.company_id
  ) pay ON pay.company_id = c.id;

  RETURN jsonb_build_object('ok', true, 'companies', rows);
END;
$$;

COMMENT ON FUNCTION public.list_companies_for_platform_super_admin() IS
  'MASTER-03.1: companies + financeiro confirmado + vigência/acesso.';

-- Reativar — mesmas regras financeiras que liberar (pending_payment)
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

  IF public.company_requires_explicit_master_release(v_row) THEN
    IF v_row.payment_status IS DISTINCT FROM 'paid' THEN
      RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.company_payment_records r
      WHERE r.company_id = p_company_id
        AND r.status = 'recorded'
        AND r.confirmed_at IS NOT NULL
    ) THEN
      RETURN jsonb_build_object('ok', false, 'error', 'payment_not_confirmed');
    END IF;
  ELSIF NOT public.is_company_payment_allowed(v_row.payment_status) THEN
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

COMMENT ON TABLE public.join_code_events IS
  'Auditoria join/master; master_% somente via RPC Super Admin; sem SELECT para authenticated (035/039).';