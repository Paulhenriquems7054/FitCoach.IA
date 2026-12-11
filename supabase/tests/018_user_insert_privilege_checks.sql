-- FitCoach.IA — Fase 021-A.3 — Validação INSERT public.users
-- PRÉ-REQUISITO: Supabase local com migrations 010–018.
-- psql "$SUPABASE_DB_URL" -f supabase/tests/018_user_insert_privilege_checks.sql

\echo '=== Grants INSERT em users ==='
SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'users' AND privilege_type = 'INSERT'
ORDER BY grantee;

\echo '=== Policies INSERT ==='
SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users' AND cmd = 'INSERT';

\echo '=== Trigger INSERT+UPDATE ==='
SELECT tgname, pg_get_triggerdef(oid)
FROM pg_trigger
WHERE tgrelid = 'public.users'::regclass AND tgname = 'trg_protect_users_billing_columns';

\set u1 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'

-- Testes negativos (esperam ERROR) — executar manualmente por bloco:

-- 1) INSERT como authenticated com gym_role admin
-- SET ROLE authenticated;
-- SELECT set_config('request.jwt.claim.sub', :'u1', true);
-- INSERT INTO public.users (id, nome, username, gym_role, plan_type, subscription_status, role)
-- VALUES (:'u1'::uuid, 'Evil', 'evil', 'admin', 'free', 'active', 'user');

-- 2) plan_type developer bloqueado
-- INSERT ... plan_type 'developer' ...

-- 3) voice limit inflado bloqueado
-- INSERT ... voice_daily_limit_seconds 999999999 ...

COMMENT ON TABLE public.users IS 'Ver comentários em 018 — testes negativos esperam exceção do trigger';