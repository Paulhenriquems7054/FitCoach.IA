-- ============================================================================
-- FitCoach.IA — 023b: redeem_master_code só proprietário/admin (não aluno)
-- Depende de: 023_join_code_seat_role.sql
-- ============================================================================

CREATE OR REPLACE FUNCTION public.redeem_master_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  comp RECORD;
  v_is_admin BOOLEAN := false;
  v_email TEXT;
  comp_email TEXT;
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  SELECT id, name, email, owner_id, max_licenses, plan_type
  INTO comp
  FROM public.companies
  WHERE master_code = upper(trim(p_code)) AND status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'invalid_master_code';
  END IF;

  SELECT email INTO v_email FROM auth.users WHERE id = uid;
  comp_email := lower(trim(comp.email));

  IF comp.owner_id = uid THEN
    v_is_admin := true;
  ELSIF v_email IS NOT NULL AND comp_email IS NOT NULL AND lower(v_email) = comp_email THEN
    v_is_admin := true;
    IF comp.owner_id IS NULL THEN
      UPDATE public.companies SET owner_id = uid WHERE id = comp.id;
    END IF;
  ELSE
    RETURN jsonb_build_object(
      'ok', false,
      'error', 'use_join_code',
      'message', 'Alunos devem usar o código compartilhado da academia após o login.'
    );
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'redeem_master', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users
  SET
    gym_id = comp.id::text,
    academy_id = comp.id::text,
    academias_id = comp.id::text,
    gym_role = 'admin',
    tenant_role = 'admin_academy',
    is_gym_managed = true,
    plan_type = COALESCE(comp.plan_type, plan_type),
    updated_at = NOW()
  WHERE id = uid;

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (comp.id, uid, 'owner', 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET role = 'owner',
      status = 'active',
      consumes_seat = false,
      updated_at = NOW();

  RETURN jsonb_build_object('ok', true, 'companyId', comp.id, 'isAdmin', v_is_admin);
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_master_code(TEXT) TO authenticated;

COMMENT ON FUNCTION public.redeem_master_code(TEXT) IS
  '024.6.3 — apenas claim de owner/admin; alunos usam redeem_company_join_code';