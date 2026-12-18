-- FitCoach.IA — MASTER-02 / MASTER-02.2: registros financeiros manuais por academia (Super Admin)
-- Depende de: 017 (platform_super_admin), 036 (listagem base), companies.
-- LOCAL — não aplicar no Hosted sem autorização.
-- Não altera companies.payment_status nem libera acesso automaticamente.

-- ---------------------------------------------------------------------------
-- 1) Tabela de pagamentos B2B por academia (distinta de public.payments B2C)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.company_payment_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  amount NUMERIC(12, 2) NOT NULL,
  currency TEXT NOT NULL DEFAULT 'BRL',
  received_at TIMESTAMPTZ NOT NULL,
  payment_method TEXT NOT NULL,
  payment_source TEXT NOT NULL DEFAULT 'manual',
  external_reference TEXT,
  admin_notes TEXT,
  status TEXT NOT NULL DEFAULT 'recorded',
  recorded_by_user_id UUID NOT NULL REFERENCES auth.users(id),
  recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  provider_payment_id TEXT,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT company_payment_records_amount_positive CHECK (amount > 0 AND amount <= 9999999.99),
  CONSTRAINT company_payment_records_currency_len CHECK (char_length(currency) = 3),
  CONSTRAINT company_payment_records_status_check CHECK (
    status IN ('recorded', 'voided', 'pending', 'succeeded', 'failed', 'refunded')
  ),
  CONSTRAINT company_payment_records_source_check CHECK (
    payment_source IN ('manual', 'cakto', 'stripe', 'other')
  )
);

COMMENT ON TABLE public.company_payment_records IS
  'Histórico financeiro B2B por academia; escrita somente via RPC Super Admin (manual) ou integrações futuras.';

COMMENT ON COLUMN public.company_payment_records.status IS
  'recorded=ativo no histórico; voided=anulado (índice de ref única ignora voided; sem RPC void nesta fase).';

CREATE INDEX IF NOT EXISTS idx_company_payment_records_company_received
  ON public.company_payment_records (company_id, received_at DESC, id DESC);

CREATE UNIQUE INDEX IF NOT EXISTS idx_company_payment_records_idempotent_ref
  ON public.company_payment_records (company_id, lower(trim(external_reference)))
  WHERE external_reference IS NOT NULL
    AND trim(external_reference) <> ''
    AND status = 'recorded';

ALTER TABLE public.company_payment_records ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.company_payment_records FROM PUBLIC;
REVOKE ALL ON TABLE public.company_payment_records FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.company_payment_records TO service_role;

-- Trigger updated_at (MASTER-02.2)
CREATE OR REPLACE FUNCTION public.company_payment_records_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := NOW();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_company_payment_records_updated_at ON public.company_payment_records;
CREATE TRIGGER trg_company_payment_records_updated_at
  BEFORE UPDATE ON public.company_payment_records
  FOR EACH ROW
  EXECUTE FUNCTION public.company_payment_records_set_updated_at();

-- ---------------------------------------------------------------------------
-- 2) Registrar pagamento manual (PIX)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.register_company_manual_payment_platform_super_admin(p_payload JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  cid UUID := (p_payload->>'company_id')::uuid;
  v_amount_text TEXT;
  v_amount NUMERIC(12, 2);
  v_received TIMESTAMPTZ;
  v_method TEXT := lower(trim(coalesce(p_payload->>'payment_method', 'manual_pix')));
  v_ref TEXT := nullif(trim(p_payload->>'external_reference'), '');
  v_notes TEXT := nullif(trim(p_payload->>'admin_notes'), '');
  v_currency TEXT := upper(trim(coalesce(nullif(p_payload->>'currency', ''), 'BRL')));
  v_ack_no_ref BOOLEAN := COALESCE((p_payload->>'ack_no_reference')::boolean, false);
  v_row public.company_payment_records%ROWTYPE;
  v_existing UUID;
  v_now TIMESTAMPTZ := NOW();
  v_max_future INTERVAL := interval '1 day';
  v_meta JSONB;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF cid IS NULL OR NOT EXISTS (SELECT 1 FROM public.companies c WHERE c.id = cid) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  IF v_method IS NULL OR v_method <> 'manual_pix' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_payment_method');
  END IF;

  v_amount_text := trim(coalesce(p_payload->>'amount', ''));
  IF v_amount_text = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_amount');
  END IF;
  v_amount_text := replace(v_amount_text, ',', '.');
  IF v_amount_text !~ '^[0-9]+(\.[0-9]{1,2})?$' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_amount');
  END IF;
  v_amount := v_amount_text::numeric(12, 2);
  IF v_amount <= 0 OR v_amount > 9999999.99 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_amount');
  END IF;

  IF v_currency IS DISTINCT FROM 'BRL' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_currency');
  END IF;

  BEGIN
    v_received := (p_payload->>'received_at')::timestamptz;
  EXCEPTION
    WHEN OTHERS THEN
      RETURN jsonb_build_object('ok', false, 'error', 'invalid_received_at');
  END;

  IF v_received IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_received_at');
  END IF;

  IF v_received > v_now + v_max_future THEN
    RETURN jsonb_build_object('ok', false, 'error', 'received_at_in_future');
  END IF;

  IF v_received < TIMESTAMPTZ '2000-01-01' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_received_at');
  END IF;

  IF v_ref IS NOT NULL AND char_length(v_ref) < 3 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_reference');
  END IF;

  IF v_ref IS NOT NULL AND char_length(v_ref) > 200 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_reference');
  END IF;

  IF v_ref IS NULL AND NOT v_ack_no_ref THEN
    RETURN jsonb_build_object('ok', false, 'error', 'reference_required_or_ack');
  END IF;

  IF v_notes IS NOT NULL AND char_length(v_notes) > 2000 THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_notes');
  END IF;

  IF v_ref IS NOT NULL THEN
    SELECT r.id INTO v_existing
    FROM public.company_payment_records r
    WHERE r.company_id = cid
      AND r.status = 'recorded'
      AND lower(trim(r.external_reference)) = lower(trim(v_ref))
    LIMIT 1;

    IF v_existing IS NOT NULL THEN
      RETURN jsonb_build_object(
        'ok', false,
        'error', 'duplicate_reference',
        'existing_payment_id', v_existing
      );
    END IF;
  END IF;

  v_meta := jsonb_build_object('registered_via', 'platform_master_manual');
  IF v_ref IS NULL AND v_ack_no_ref THEN
    v_meta := v_meta || jsonb_build_object('no_reference_ack', true);
  END IF;

  INSERT INTO public.company_payment_records (
    company_id,
    amount,
    currency,
    received_at,
    payment_method,
    payment_source,
    external_reference,
    admin_notes,
    status,
    recorded_by_user_id,
    recorded_at,
    metadata
  ) VALUES (
    cid,
    v_amount,
    v_currency,
    v_received,
    v_method,
    'manual',
    v_ref,
    CASE WHEN v_notes IS NOT NULL THEN left(v_notes, 2000) ELSE NULL END,
    'recorded',
    uid,
    v_now,
    v_meta
  )
  RETURNING * INTO v_row;

  RETURN jsonb_build_object(
    'ok', true,
    'payment', jsonb_build_object(
      'id', v_row.id,
      'company_id', v_row.company_id,
      'amount', v_row.amount,
      'currency', v_row.currency,
      'received_at', v_row.received_at,
      'payment_method', v_row.payment_method,
      'payment_source', v_row.payment_source,
      'external_reference', v_row.external_reference,
      'admin_notes', v_row.admin_notes,
      'status', v_row.status,
      'recorded_by_user_id', v_row.recorded_by_user_id,
      'recorded_at', v_row.recorded_at
    )
  );
EXCEPTION
  WHEN unique_violation THEN
    v_existing := NULL;
    IF v_ref IS NOT NULL THEN
      SELECT r.id INTO v_existing
      FROM public.company_payment_records r
      WHERE r.company_id = cid
        AND r.status = 'recorded'
        AND lower(trim(r.external_reference)) = lower(trim(v_ref))
      LIMIT 1;
    END IF;
    RETURN jsonb_build_object(
      'ok', false,
      'error', 'duplicate_reference',
      'existing_payment_id', v_existing
    );
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'register_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.register_company_manual_payment_platform_super_admin(JSONB) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.register_company_manual_payment_platform_super_admin(JSONB) FROM anon;
GRANT EXECUTE ON FUNCTION public.register_company_manual_payment_platform_super_admin(JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.register_company_manual_payment_platform_super_admin(JSONB) TO service_role;

COMMENT ON FUNCTION public.register_company_manual_payment_platform_super_admin(JSONB) IS
  'MASTER-02.2: PIX manual BRL; amount string decimal; ack_no_reference se sem ref; não altera companies.';

-- ---------------------------------------------------------------------------
-- 3) Listar histórico financeiro (paginação opcional — defaults preservam chamadas antigas)
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.list_company_payment_records_platform_super_admin(UUID);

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

REVOKE ALL ON FUNCTION public.list_company_payment_records_platform_super_admin(UUID, INT, INT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_company_payment_records_platform_super_admin(UUID, INT, INT) FROM anon;
GRANT EXECUTE ON FUNCTION public.list_company_payment_records_platform_super_admin(UUID, INT, INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_company_payment_records_platform_super_admin(UUID, INT, INT) TO service_role;

COMMENT ON FUNCTION public.list_company_payment_records_platform_super_admin(UUID, INT, INT) IS
  'MASTER-02.2: histórico paginado; e-mail do registrador apenas para Super Admin.';

-- ---------------------------------------------------------------------------
-- 4) Enriquecer listagem Master (agregação única — MASTER-02.2 desempenho)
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
        'created_at', c.created_at,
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
  'Painel Master: lista companies para platform_super_admin (join/master codes + indicadores financeiros MASTER-02.2).';