-- Corrige papéis bootstrap: admin123 = Super Admin plataforma; dev123 = Developer plataforma.
-- Execute no SQL Editor do Supabase (requer migration 017 + tabela platform_admin_roles).
--
-- Se UPDATE em users falhar com 42703 (subscription_active): aplique antes
--   supabase/migrations/032_users_billing_trigger_schema_safe.sql
--
-- O trigger protect_users_billing_columns bloqueia ALTER em gym_role/role pelo cliente;
-- no seed operacional desabilitamos só durante este script (SQL Editor / postgres).

ALTER TABLE public.users DISABLE TRIGGER trg_protect_users_billing_columns;

DO $$
DECLARE
    dev_user_id UUID;
    admin_user_id UUID;
BEGIN
    SELECT id INTO dev_user_id FROM auth.users WHERE email = 'dev123@fitcoach.ia' LIMIT 1;
    SELECT id INTO admin_user_id FROM auth.users WHERE email = 'admin123@fitcoach.ia' LIMIT 1;

    IF dev_user_id IS NOT NULL THEN
        UPDATE public.users
        SET role = 'developer', gym_role = 'student', updated_at = NOW()
        WHERE id = dev_user_id;

        UPDATE public.platform_admin_roles
        SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
        WHERE user_id = dev_user_id AND role = 'platform_developer' AND status = 'active';

        INSERT INTO public.platform_admin_roles (user_id, role, status)
        VALUES (dev_user_id, 'platform_developer', 'active');

        RAISE NOTICE 'OK dev123 → platform_developer (gym_role=student)';
    ELSE
        RAISE WARNING 'dev123@fitcoach.ia não encontrado em auth.users';
    END IF;

    IF admin_user_id IS NOT NULL THEN
        UPDATE public.users
        SET role = 'user', gym_role = 'student', updated_at = NOW()
        WHERE id = admin_user_id;

        UPDATE public.platform_admin_roles
        SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
        WHERE user_id = admin_user_id AND role = 'platform_super_admin' AND status = 'active';

        INSERT INTO public.platform_admin_roles (user_id, role, status)
        VALUES (admin_user_id, 'platform_super_admin', 'active');

        RAISE NOTICE 'OK admin123 → platform_super_admin (gym_role=student)';
    ELSE
        RAISE WARNING 'admin123@fitcoach.ia não encontrado em auth.users';
    END IF;
END $$;

ALTER TABLE public.users ENABLE TRIGGER trg_protect_users_billing_columns;

-- Conferência (papéis ativos; sem expor secrets)
SELECT u.email, par.role, par.status
FROM public.platform_admin_roles par
JOIN auth.users u ON u.id = par.user_id
WHERE u.email IN ('admin123@fitcoach.ia', 'dev123@fitcoach.ia')
  AND par.status = 'active'
ORDER BY u.email, par.role;