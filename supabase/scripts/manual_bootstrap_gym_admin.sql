-- Vincula um usuário JÁ existente em auth.users como admin/owner da academia.
-- Use quando o Painel Master criou a academia mas a Edge Function do admin falhou.
--
-- PASSO 1: Supabase → Authentication → Users → Add user
--   - E-mail = mesmo "E-mail administrativo" do cadastro da academia
--   - Senha = a que você quiser entregar ao cliente
--   - Auto Confirm User: ligado
--
-- PASSO 2: OBRIGATÓRIO — troque COLOQUE_O_EMAIL... pelo e-mail real antes de Run.
--          Se aparecer erro "Usuário não encontrado em auth.users para e-mail COLOQUE...",
--          você esqueceu de substituir o placeholder.

DO $$
DECLARE
  v_admin_email TEXT := 'paulhenriquems7054@gmail.com'; -- substitua se for outro admin
  v_company_email TEXT := v_admin_email; -- em geral igual ao e-mail da companies
  v_user_id UUID;
  comp public.companies%ROWTYPE;
BEGIN
  SELECT id INTO v_user_id
  FROM auth.users
  WHERE lower(email) = lower(v_admin_email)
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Usuário não encontrado em auth.users para e-mail %', v_admin_email;
  END IF;

  SELECT * INTO comp
  FROM public.companies c
  WHERE lower(c.email) = lower(v_company_email)
  LIMIT 1;

  IF comp.id IS NULL THEN
    RAISE EXCEPTION 'Academia não encontrada com e-mail %', v_company_email;
  END IF;

  IF to_regprocedure('public.ensure_public_user_profile_from_auth(uuid)') IS NOT NULL THEN
    PERFORM public.ensure_public_user_profile_from_auth(v_user_id);
  END IF;

  UPDATE public.companies
  SET owner_id = v_user_id, updated_at = NOW()
  WHERE id = comp.id;

  PERFORM public._redeem_master_code_apply(v_user_id, comp);

  RAISE NOTICE 'OK: % vinculado à academia % (%)', v_admin_email, comp.name, comp.id;
END $$;

-- Conferência (gym_role do admin)
SELECT u.email, u.nome, u.username, u.gym_role, u.gym_id, c.name AS academia
FROM public.users u
JOIN public.companies c ON c.id::text = u.gym_id OR c.id::text = u.academy_id
WHERE lower(u.email) = lower('paulhenriquems7054@gmail.com');