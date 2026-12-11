-- ============================================================================
-- FASE IA-A.3.9 — Consultas complementares READ-ONLY — public.users
-- Project Ref: dbugchiwqwnrnnnsszel (confirmar no Dashboard)
-- Somente SELECT / catálogo. Sem DDL/DML. Sem EXECUTE de RPCs de negócio.
-- Não executar pelo agente; colar resultados sanitizados na fase de evidência.
-- ============================================================================

-- ========== A39-01 — RLS: relrowsecurity e relforcerowsecurity ==========
SELECT c.relname AS table_name,
       (c.oid IS NOT NULL) AS table_exists,
       COALESCE(c.relrowsecurity, false) AS rls_enabled,
       COALESCE(c.relforcerowsecurity, false) AS rls_forced
FROM pg_namespace n
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid
 AND c.relname = 'users'
 AND c.relkind IN ('r', 'p')
WHERE n.nspname = 'public';

-- ========== A39-02 — Policies em public.users (pg_policies) ==========
SELECT schemaname,
       tablename,
       policyname,
       permissive,
       roles,
       cmd,
       qual AS using_expression,
       with_check AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
ORDER BY policyname, cmd;

-- ========== A39-03 — Table privileges (anon / authenticated / service_role / PUBLIC) ==========
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY grantee, privilege_type;

-- ========== A39-04 — Column privileges (se houver GRANT por coluna) ==========
SELECT grantee,
       column_name,
       privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY column_name, grantee, privilege_type;

-- ========== A39-05 — Triggers em public.users (timing e estado) ==========
SELECT tg.tgname AS trigger_name,
       p.proname AS trigger_function,
       CASE tg.tgenabled
         WHEN 'O' THEN 'origin'
         WHEN 'D' THEN 'disabled'
         WHEN 'R' THEN 'replica'
         WHEN 'A' THEN 'always'
       END AS enabled,
       (tg.tgtype::int & 2) <> 0 AS is_before,
       (tg.tgtype::int & 4) <> 0 AS is_insert,
       (tg.tgtype::int & 8) <> 0 AS is_delete,
       (tg.tgtype::int & 16) <> 0 AS is_update
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = tg.tgfoid
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND c.relkind IN ('r', 'p')
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;

-- ========== A39-06 — protect_users_billing_columns (metadados + definição) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'protect_users_billing_columns'
ORDER BY args;

-- ========== A39-07 — assert_users_self_service_insert (existência + definição) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'assert_users_self_service_insert'
ORDER BY args;

-- ========== A39-08 — users_row_columns_changed (existência + definição) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'users_row_columns_changed'
ORDER BY args;

-- ========== A39-09 — update_own_profile (metadados + definição; cruzar A37-02) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'update_own_profile'
ORDER BY args;

-- ========== A39-10 — EXECUTE grants funções relacionadas a users ==========
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'update_own_profile',
    'protect_users_billing_columns',
    'assert_users_self_service_insert',
    'users_row_columns_changed',
    'update_updated_at_column',
    'handle_new_user'
  )
ORDER BY routine_name, grantee, privilege_type;

-- ========== A39-11 — update_updated_at_column (função do trigger updated_at) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'update_updated_at_column'
ORDER BY args;

-- ========== A39-12 — Colunas JSONB alvo (metadados; sem valores) ==========
SELECT column_name,
       data_type,
       is_nullable,
       column_default IS NOT NULL AS has_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN ('data_permissions', 'security_settings')
ORDER BY column_name;