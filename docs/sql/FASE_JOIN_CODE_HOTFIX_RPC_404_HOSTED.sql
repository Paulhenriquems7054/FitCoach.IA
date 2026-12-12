-- ============================================================================
-- Hotfix Hosted: 404 em /rpc/redeem_company_join_code e get_user_company_links
-- Execute TAMBÉM: FASE_JOIN_CODE_HOTFIX_RESOLVE_HOSTED.sql (resolve_company_for_join_code)
-- Sintoma no browser: Failed to load resource 404 (PostgREST não expõe a RPC)
-- Causas comuns: função ausente, sem GRANT EXECUTE para authenticated, cache API
-- Depende: public.company_licenses; public.company_memberships (redeem 026+)
-- Executar no SQL Editor. Idempotente.
-- ============================================================================

-- 0) Tabela usada por preview/redeem (rate limit + log) — se ausente, RPC quebra
CREATE TABLE IF NOT EXISTS public.join_code_attempts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id UUID,
  outcome TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_join_code_attempts_actor_time
  ON public.join_code_attempts(actor_user_id, created_at DESC);

REVOKE ALL ON TABLE public.join_code_attempts FROM PUBLIC;
REVOKE ALL ON TABLE public.join_code_attempts FROM anon, authenticated;

ALTER TABLE public.company_licenses
  ADD COLUMN IF NOT EXISTS seat_role TEXT DEFAULT 'student';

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

-- 1) get_user_company_links (migration 023) — se 404, função não existia no API
CREATE OR REPLACE FUNCTION public.get_user_company_links()
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  licenses JSONB;
  memberships JSONB;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', cl.company_id,
    'kind', 'student_license',
    'seat_role', cl.seat_role,
    'status', cl.status
  )), '[]'::jsonb)
  INTO licenses
  FROM public.company_licenses cl
  WHERE cl.user_id = uid AND cl.status = 'active';

  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', m.company_id,
    'kind', 'membership',
    'role', m.role,
    'consumes_seat', m.consumes_seat,
    'status', m.status
  )), '[]'::jsonb)
  INTO memberships
  FROM public.company_memberships m
  WHERE m.user_id = uid AND m.status = 'active';

  RETURN jsonb_build_object(
    'ok', true,
    'licenses', licenses,
    'memberships', memberships
  );
END;
$$;

-- 2) Grants das RPCs que o app chama logado (authenticated)
REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.preview_company_join_code(TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_company_join_code(TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.get_user_company_links() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_user_company_links() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_company_links() TO authenticated;

-- 3) Recarregar schema do PostgREST (Supabase API)
NOTIFY pgrst, 'reload schema';