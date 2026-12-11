-- ============================================================================
-- FASE A41.1 — Consultas complementares READ-ONLY (cadastro / public.users)
-- Project Ref: dbugchiwqwnrnnnsszel
--
-- Complementa: docs/sql/FASE_A41_CONSULTAS_READONLY_CADASTRO.sql
-- Relatório:  docs/audits/FASE_A41_1_COMPLEMENTACAO_EVIDENCIAS.md
--
-- REGRAS: somente SELECT / catálogo. Um bloco por vez no SQL Editor.
-- Sanitizar definições de função antes de colar (sem PII, senhas, segredos).
-- O agente NÃO executa no Hosted.
-- ============================================================================

-- ========== A41.1-A1 — Metadados de sessão ==========
SELECT current_database() AS database_name,
       current_user AS db_user,
       now() AS executed_at;


-- ========== A41.1-A — Policies completas em public.users + flags RLS ==========
SELECT schemaname,
       tablename,
       policyname,
       permissive,
       roles,
       cmd,
       qual,
       with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
ORDER BY cmd, policyname;

SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND c.relkind IN ('r', 'p');


-- ========== A41.1-B1 — RPCs vínculo/provisionamento: metadados (sem corpo) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'preview_company_join_code',
      'redeem_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'redeem_master_code',
      'assert_users_self_service_insert'
  )
ORDER BY p.proname, arguments;


-- ========== A41.1-B2 — Definições completas (sanitizar antes de compartilhar) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'preview_company_join_code',
      'redeem_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'redeem_master_code',
      'assert_users_self_service_insert'
  )
ORDER BY p.proname, arguments;


-- ========== A41.1-B3 — ACL EXECUTE (aclexplode) das funções da Etapa B ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       CASE
           WHEN acl.grantee = 0 THEN 'PUBLIC'
           ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
CROSS JOIN LATERAL aclexplode(
    COALESCE(p.proacl, acldefault('f', p.proowner))
) acl
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'preview_company_join_code',
      'redeem_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'redeem_master_code',
      'assert_users_self_service_insert'
  )
ORDER BY p.proname, arguments, grantee, acl.privilege_type;

-- Complemento information_schema (pode divergir de proacl em edge cases)
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
      'preview_company_join_code',
      'redeem_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'redeem_master_code',
      'assert_users_self_service_insert'
  )
ORDER BY routine_name, grantee, privilege_type;


-- ========== A41.1-C1 — Grants de TABELA public.users ==========
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
ORDER BY grantee, privilege_type;


-- ========== A41.1-C2 — Grants de COLUNA (colunas prioritárias) ==========
SELECT grantee,
       column_name,
       privilege_type,
       is_grantable
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
  AND column_name IN (
      'id',
      'email',
      'role',
      'tenant_role',
      'gym_role',
      'gym_id',
      'academy_id',
      'academias_id',
      'plan_type',
      'subscription_status',
      'access_blocked',
      'username',
      'security_settings',
      'data_permissions'
  )
ORDER BY column_name, grantee, privilege_type;


-- ========== A41.1-C3 — Existência das colunas prioritárias no catálogo ==========
-- (coluna inexistente não aparece em column_privileges — distingue ausência de grant)
SELECT column_name,
       data_type,
       is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
      'id',
      'email',
      'role',
      'tenant_role',
      'gym_role',
      'gym_id',
      'academy_id',
      'academias_id',
      'plan_type',
      'subscription_status',
      'access_blocked',
      'username',
      'security_settings',
      'data_permissions'
  )
ORDER BY column_name;


-- ========== A41.1-D-SQL — Dependências em catálogo (referência offline) ==========
-- assert_users_self_service_insert: chamada por trigger, não por cliente direto
SELECT p.proname AS caller_function,
       pg_get_function_identity_arguments(p.oid) AS caller_args
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND pg_get_functiondef(p.oid) ILIKE '%assert_users_self_service_insert%'
  AND p.proname <> 'assert_users_self_service_insert'
ORDER BY p.proname;