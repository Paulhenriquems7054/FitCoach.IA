-- ============================================================================
-- FitCoach.IA — 022b: hardening de privilégios (join_code helpers)
-- Depende de: 022_join_code_shared_adhesion.sql
-- NÃO aplicar automaticamente no Supabase Hosted.
-- ============================================================================

DO $$
DECLARE
  fn RECORD;
BEGIN
  FOR fn IN
    SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        'normalize_join_code',
        'count_company_student_licenses',
        'is_company_payment_allowed',
        'company_join_rate_limited',
        'log_join_code_attempt',
        'resolve_company_for_join_code',
        'assert_company_join_owner_or_admin'
      )
  LOOP
  EXECUTE format(
    'REVOKE ALL ON FUNCTION public.%I(%s) FROM PUBLIC',
    fn.proname,
    fn.args
  );
  EXECUTE format(
    'REVOKE ALL ON FUNCTION public.%I(%s) FROM anon, authenticated',
    fn.proname,
    fn.args
  );
  END LOOP;
END $$;

-- Mantém grants das RPCs públicas (idempotente)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'preview_company_join_code'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.preview_company_join_code(TEXT) FROM anon';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.preview_company_join_code(TEXT) TO authenticated';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'redeem_company_join_code'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.redeem_company_join_code(TEXT) FROM anon';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.redeem_company_join_code(TEXT) TO authenticated';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'get_owner_join_code'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.get_owner_join_code(UUID) FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.get_owner_join_code(UUID) FROM anon';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.get_owner_join_code(UUID) TO authenticated';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'rotate_company_join_code'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.rotate_company_join_code(UUID) FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.rotate_company_join_code(UUID) FROM anon';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.rotate_company_join_code(UUID) TO authenticated';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'generate_company_join_code'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.generate_company_join_code() FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.generate_company_join_code() FROM anon, authenticated';
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.generate_company_join_code() TO service_role';
  END IF;
END $$;

-- get_active_licenses_count não é API de cliente (contagem interna)
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'get_active_licenses_count'
  ) THEN
    EXECUTE 'REVOKE ALL ON FUNCTION public.get_active_licenses_count(UUID) FROM PUBLIC';
    EXECUTE 'REVOKE ALL ON FUNCTION public.get_active_licenses_count(UUID) FROM anon, authenticated';
  END IF;
END $$;

COMMENT ON SCHEMA public IS '022b: helpers join_code sem EXECUTE para anon/authenticated';