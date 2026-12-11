-- ============================================================================
-- Listagem de academias para Super Admin (bypass RLS via RPC segura)
-- Depende de: 017 (platform_super_admin). LOCAL — aplicar no SQL Editor.
-- ============================================================================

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
        'created_at', c.created_at
      )
      ORDER BY c.created_at DESC
    ),
    '[]'::jsonb
  )
  INTO rows
  FROM public.companies c;

  RETURN jsonb_build_object('ok', true, 'companies', rows);
END;
$$;

REVOKE ALL ON FUNCTION public.list_companies_for_platform_super_admin() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_companies_for_platform_super_admin() FROM anon;
GRANT EXECUTE ON FUNCTION public.list_companies_for_platform_super_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.list_companies_for_platform_super_admin() TO service_role;

COMMENT ON FUNCTION public.list_companies_for_platform_super_admin() IS
  'Painel Master: lista companies para platform_super_admin (inclui join_code e master_code).';