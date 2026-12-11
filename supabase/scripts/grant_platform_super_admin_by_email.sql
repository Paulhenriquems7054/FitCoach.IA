-- Concede platform_super_admin a um e-mail (ex.: admin@fitcoach.ia criado no Auth).
-- Ajuste o e-mail abaixo e execute no SQL Editor (migration 017 + platform_admin_roles).

DO $$
DECLARE
  target_email TEXT := 'admin@fitcoach.ia'; -- altere se necessário
  uid UUID;
BEGIN
  SELECT id INTO uid FROM auth.users WHERE lower(email) = lower(target_email) LIMIT 1;
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Usuário não encontrado em auth.users: %', target_email;
  END IF;

  UPDATE public.platform_admin_roles
  SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
  WHERE user_id = uid AND role = 'platform_super_admin' AND status = 'active';

  INSERT INTO public.platform_admin_roles (user_id, role, status)
  VALUES (uid, 'platform_super_admin', 'active');

  RAISE NOTICE 'OK platform_super_admin para %', target_email;
END $$;

SELECT u.email, par.role, par.status
FROM public.platform_admin_roles par
JOIN auth.users u ON u.id = par.user_id
WHERE lower(u.email) = lower('admin@fitcoach.ia')
  AND par.status = 'active';