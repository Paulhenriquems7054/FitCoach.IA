-- ============================================================================
-- FitCoach.IA — Fase 021-A.2 — Validação PostgreSQL (017)
-- PRÉ-REQUISITO: Supabase local (Docker) com migrations 010–017 aplicadas.
-- EXECUÇÃO: psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f supabase/tests/017_platform_authorization_checks.sql
-- NÃO executar no Hosted. Usuários abaixo são somente de teste.
-- ============================================================================

\echo '=== 0. Objetos e grants (estático no catálogo) ==='

SELECT to_regclass('public.platform_admin_roles') IS NOT NULL AS has_platform_admin_roles;

SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
ORDER BY grantee, privilege_type;

SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
      'get_platform_authorization_context',
      'current_user_has_platform_role',
      'grant_platform_role_service',
      'revoke_platform_role_service',
      'update_own_profile'
  )
ORDER BY routine_name, grantee;

SELECT relrowsecurity AS rls_enabled
FROM pg_class
WHERE oid = 'public.platform_admin_roles'::regclass;

SELECT policyname FROM pg_policies WHERE schemaname = 'public' AND tablename = 'platform_admin_roles';

SELECT tgname, tgenabled
FROM pg_trigger
WHERE tgrelid = 'public.users'::regclass AND NOT tgisinternal;

\echo '=== 1. Fixtures de teste (service_role) ==='

-- IDs fixos (apenas teste local)
\set test_user_a '11111111-1111-4111-8111-111111111111'
\set test_user_b '22222222-2222-4222-8222-222222222222'

-- Requer extensões/auth schema do Supabase. Ajuste se necessário.
INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
VALUES
    (:'test_user_a'::uuid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     '021a2-user-a@test.local', crypt('test-pass-a', gen_salt('bf')), now(), now(), now()),
    (:'test_user_b'::uuid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     '021a2-user-b@test.local', crypt('test-pass-b', gen_salt('bf')), now(), now(), now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.users (id, nome, username, email, gym_role, tenant_role, subscription_status, plan_type)
VALUES
    (:'test_user_a'::uuid, 'Test A', 'test_a', '021a2-user-a@test.local', 'admin', 'student', 'active', 'free'),
    (:'test_user_b'::uuid, 'Test B', 'test_b', '021a2-user-b@test.local', 'student', 'student', 'active', 'free')
ON CONFLICT (id) DO UPDATE SET
    gym_role = EXCLUDED.gym_role,
    tenant_role = EXCLUDED.tenant_role,
    username = EXCLUDED.username;

\echo '=== 2. Privilégios diretos na tabela (esperado: sem SELECT para anon/authenticated) ==='

SET ROLE anon;
SELECT count(*) AS anon_select_should_fail FROM public.platform_admin_roles;
RESET ROLE;

SET ROLE authenticated;
SELECT count(*) AS auth_select_should_fail FROM public.platform_admin_roles;
RESET ROLE;

\echo '=== 3. RPC: contexto e autopromoção (JWT simulado Supabase) ==='

SELECT set_config('role', 'authenticated', true);
SELECT set_config('request.jwt.claim.role', 'authenticated', true);
SELECT set_config('request.jwt.claim.sub', :'test_user_a', true);

SELECT public.get_platform_authorization_context() AS ctx_a_no_roles;

-- Autopromoção deve falhar
SELECT public.grant_platform_role_service(:'test_user_a'::uuid, 'platform_super_admin', NULL);
SELECT public.revoke_platform_role_service(:'test_user_a'::uuid, 'platform_super_admin');

SELECT set_config('request.jwt.claim.sub', :'test_user_b', true);
SELECT public.get_platform_authorization_context() AS ctx_b_no_roles;

\echo '=== 4. service_role: grant / revoke / contexto ==='

RESET ROLE;
SET ROLE service_role;

SELECT public.grant_platform_role_service(:'test_user_a'::uuid, 'platform_developer', NULL);

SELECT set_config('request.jwt.claim.role', 'authenticated', true);
SELECT set_config('request.jwt.claim.sub', :'test_user_a', true);
SELECT public.get_platform_authorization_context() AS ctx_a_developer;

SELECT public.current_user_has_platform_role('platform_developer') AS has_developer,
       public.current_user_has_platform_role('platform_super_admin') AS has_super;

SELECT public.revoke_platform_role_service(:'test_user_a'::uuid, 'platform_developer');
SELECT public.get_platform_authorization_context() AS ctx_a_after_revoke;

\echo '=== 5. Separação gym admin vs platform super admin ==='

SELECT (public.get_platform_authorization_context()->>'gym_role') AS gym_role,
       (public.get_platform_authorization_context()->>'is_platform_super_admin')::boolean AS is_super
WHERE false; -- placeholder: validar manualmente após grant apenas developer

\echo '=== 6. update_own_profile e trigger username ==='

SELECT set_config('request.jwt.claim.sub', :'test_user_a', true);
SELECT set_config('request.jwt.claim.role', 'authenticated', true);
SET ROLE authenticated;

SELECT public.update_own_profile('{"nome": "Test A Updated"}'::jsonb);
SELECT nome, username FROM public.users WHERE id = :'test_user_a'::uuid;

-- UPDATE direto de username deve falhar
UPDATE public.users SET username = 'hacker_a' WHERE id = :'test_user_a'::uuid;

-- UPDATE direto gym_role deve falhar
UPDATE public.users SET gym_role = 'admin' WHERE id = :'test_user_b'::uuid;

-- UPDATE em outro usuário deve falhar (RLS/trigger conforme políticas existentes)
UPDATE public.users SET nome = 'owned' WHERE id = :'test_user_b'::uuid;

RESET ROLE;

\echo '=== 7. Limpeza ==='

SET ROLE service_role;
DELETE FROM public.platform_admin_roles WHERE user_id IN (:'test_user_a'::uuid, :'test_user_b'::uuid);
DELETE FROM public.users WHERE id IN (:'test_user_a'::uuid, :'test_user_b'::uuid);
DELETE FROM auth.users WHERE id IN (:'test_user_a'::uuid, :'test_user_b'::uuid);
RESET ROLE;

\echo '=== Fim 017 checks — revise mensagens de ERRO acima (esperadas em testes negativos) ==='