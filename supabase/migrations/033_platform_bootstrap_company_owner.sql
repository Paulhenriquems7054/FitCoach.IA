-- ============================================================================
-- FitCoach.IA — Bootstrap do proprietário/admin da academia após provisionamento
-- Somente platform_super_admin; usado pela Edge Function platform-provision-gym-admin.
-- Depende de: 027 (_redeem_master_code_apply), 029 (provision RPC).
-- LOCAL — aplicar no SQL Editor se ainda não estiver no Hosted.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.platform_bootstrap_company_owner(
  p_company_id UUID,
  p_owner_user_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  comp public.companies%ROWTYPE;
BEGIN
  IF uid IS NULL OR NOT public.current_user_has_platform_role('platform_super_admin') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF p_company_id IS NULL OR p_owner_user_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_arguments');
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE c.id = p_company_id AND c.status = 'active'
  LIMIT 1;

  IF comp.id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'company_not_found');
  END IF;

  IF comp.owner_id IS NOT NULL AND comp.owner_id IS DISTINCT FROM p_owner_user_id THEN
    RETURN jsonb_build_object('ok', false, 'error', 'owner_already_claimed');
  END IF;

  UPDATE public.companies
  SET owner_id = p_owner_user_id, updated_at = NOW()
  WHERE id = comp.id AND (owner_id IS NULL OR owner_id = p_owner_user_id);

  PERFORM public._redeem_master_code_apply(p_owner_user_id, comp);

  INSERT INTO public.join_code_events (company_id, actor_user_id, event, code_version)
  VALUES (comp.id, uid, 'platform_owner_bootstrap', COALESCE(comp.join_code_version, 1));

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', comp.id,
    'company_name', comp.name,
    'owner_user_id', p_owner_user_id,
    'join_code', comp.join_code
  );
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'error', 'bootstrap_failed');
END;
$$;

REVOKE ALL ON FUNCTION public.platform_bootstrap_company_owner(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.platform_bootstrap_company_owner(UUID, UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.platform_bootstrap_company_owner(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.platform_bootstrap_company_owner(UUID, UUID) TO service_role;

COMMENT ON FUNCTION public.platform_bootstrap_company_owner(UUID, UUID) IS
  'Super Admin: vincula user Auth como owner/admin da company recém-provisionada (sem fluxo claim manual).';