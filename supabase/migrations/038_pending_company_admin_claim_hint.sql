-- Hint: usuário logado com e-mail = companies.email e owner_id NULL precisa claim (master_code).
-- Não expõe master_code — só nome/id para UX. Depende de 017+.

CREATE OR REPLACE FUNCTION public.get_pending_company_admin_claim_hint()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  auth_email TEXT;
  cid UUID;
  cname TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  SELECT lower(trim(u.email)) INTO auth_email
  FROM auth.users u
  WHERE u.id = uid;

  IF auth_email IS NULL OR auth_email = '' THEN
    RETURN jsonb_build_object('ok', true, 'needs_claim', false);
  END IF;

  SELECT c.id, c.name
  INTO cid, cname
  FROM public.companies c
  WHERE lower(trim(c.email)) = auth_email
    AND c.owner_id IS NULL
    AND c.status = 'active'
  ORDER BY c.created_at DESC
  LIMIT 1;

  IF cid IS NOT NULL THEN
    RETURN jsonb_build_object(
      'ok', true,
      'needs_claim', true,
      'company_id', cid,
      'company_name', cname
    );
  END IF;

  RETURN jsonb_build_object('ok', true, 'needs_claim', false);
END;
$$;

REVOKE ALL ON FUNCTION public.get_pending_company_admin_claim_hint() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_pending_company_admin_claim_hint() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_pending_company_admin_claim_hint() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_pending_company_admin_claim_hint() TO service_role;