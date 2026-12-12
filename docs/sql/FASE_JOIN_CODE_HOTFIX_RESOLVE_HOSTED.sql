-- ============================================================================
-- Hotfix Hosted: preview_company_join_code chama resolve_company_for_join_code
-- Sintoma: app mostra "Código inválido" com join_code correto em companies.
-- Evidência: proname IN (...) retorna preview/redeem/join_code_input_valid
--             mas NÃO resolve_company_for_join_code.
-- Executar no SQL Editor (Hosted). Idempotente (CREATE OR REPLACE).
-- Depende: public.companies, public.company_licenses (opcional count)
-- ============================================================================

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

COMMENT ON FUNCTION public.resolve_company_for_join_code(TEXT) IS
  'Hotfix: lookup interno para preview_company_join_code (migration 022).';