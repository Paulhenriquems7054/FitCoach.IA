-- Testa _redeem_master_code_apply no SQL Editor (mostra erro real, se houver).
-- Ajuste o e-mail antes de executar.

DO $$
DECLARE
  v_email TEXT := 'paulhenriquems7054@gmail.com';
  v_user_id UUID;
  comp public.companies%ROWTYPE;
BEGIN
  SELECT id INTO v_user_id
  FROM auth.users
  WHERE lower(trim(email)) = lower(trim(v_email))
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Sem auth.users para %', v_email;
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE lower(trim(c.email)) = lower(trim(v_email))
  ORDER BY c.created_at DESC
  LIMIT 1;

  IF comp.id IS NULL THEN
    RAISE EXCEPTION 'Sem companies para e-mail %', v_email;
  END IF;

  IF to_regprocedure('public._ensure_gym_row_for_company(public.companies)') IS NOT NULL THEN
    PERFORM public._ensure_gym_row_for_company(comp);
  END IF;

  RAISE NOTICE 'user_id=% company_id=% master_code=%', v_user_id, comp.id, comp.master_code;

  IF to_regprocedure('public.ensure_public_user_profile_from_auth(uuid)') IS NOT NULL THEN
    PERFORM public.ensure_public_user_profile_from_auth(v_user_id);
  END IF;

  UPDATE public.companies
  SET owner_id = v_user_id, updated_at = NOW()
  WHERE id = comp.id;

  SELECT * INTO comp FROM public.companies WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(v_user_id, comp);

  RAISE NOTICE 'OK: apply concluído para %', v_email;
EXCEPTION
  WHEN OTHERS THEN
    RAISE EXCEPTION 'redeem_apply falhou: % (SQLSTATE %)', SQLERRM, SQLSTATE;
END $$;

SELECT u.gym_role, u.tenant_role, u.gym_id, c.name, c.owner_id
FROM public.users u
LEFT JOIN public.companies c ON c.id::text = u.gym_id OR c.owner_id = u.id
WHERE u.id = (SELECT id FROM auth.users WHERE lower(trim(email)) = lower('paulhenriquems7054@gmail.com') LIMIT 1);