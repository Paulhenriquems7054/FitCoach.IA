-- ============================================================================
-- FASE IA-A.3.7 — Consultas complementares READ-ONLY
-- Project Ref: dbugchiwqwnrnnnsszel (confirmar no Dashboard)
-- Somente SELECT / catálogo. Sem DDL/DML. Sem EXECUTE de RPCs de negócio.
-- ============================================================================

-- ========== A37-01 — Definição completa current_user_has_platform_role ==========
-- Se houver sobrecarga, retorna várias linhas — conferir TODAS as assinaturas (coluna args).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'current_user_has_platform_role'
ORDER BY args;

-- ========== A37-02 — Definição completa update_own_profile ==========
-- Se houver sobrecarga, retorna várias linhas — conferir TODAS as assinaturas (coluna args).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'update_own_profile'
ORDER BY args;

-- ========== A37-03 — create_auth_user (definição + grants) ==========
SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef, pg_get_userbyid(p.proowner) AS owner, p.proconfig
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'create_auth_user';

SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public' AND routine_name = 'create_auth_user'
ORDER BY grantee;

-- ========== A37-04 — companies_summary: existência, metadados, definição, grants ==========
-- Parte 1: existência + metadados
SELECT c.relname,
       c.relkind,
       pg_get_userbyid(c.relowner) AS owner,
       c.reloptions,
       true AS view_exists
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'companies_summary'
  AND c.relkind = 'v';

-- Parte 2: definição — executar SOMENTE se a Parte 1 retornou uma linha (view_exists)
SELECT pg_get_viewdef('public.companies_summary'::regclass, true) AS view_def;

SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'companies_summary'
  AND grantee IN ('anon', 'authenticated', 'PUBLIC', 'service_role')
ORDER BY grantee, privilege_type;

-- ========== A37-05 — RLS e grants das 9 tabelas (reconciliação A2/A3/A4) ==========
-- Parte 1: existência + RLS (schema public explícito; evita homônimos em outros schemas)
WITH t9(table_name) AS (
  VALUES
    ('academies'::text),
    ('ai_monthly_usage'::text),
    ('ai_usage'::text),
    ('ai_usage_logs'::text),
    ('cakto_webhooks'::text),
    ('coupons'::text),
    ('students'::text),
    ('subscriptions'::text),
    ('user_coupon_links'::text)
)
SELECT
  t.table_name,
  c.oid IS NOT NULL AS table_exists,
  COALESCE(c.relrowsecurity, false) AS rls_enabled,
  COALESCE(c.relforcerowsecurity, false) AS rls_forced,
  (
    SELECT count(*)
    FROM pg_policies p
    WHERE p.schemaname = 'public'
      AND p.tablename = t.table_name
  ) AS policy_count
FROM t9 t
LEFT JOIN pg_namespace n
  ON n.nspname = 'public'
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid
 AND c.relname = t.table_name
 AND c.relkind IN ('r', 'p')
ORDER BY t.table_name;

-- Parte 2: privilégios TABLE (information_schema já filtra table_schema = 'public')
WITH t9(table_name) AS (
  VALUES
    ('academies'::text), ('ai_monthly_usage'::text), ('ai_usage'::text), ('ai_usage_logs'::text),
    ('cakto_webhooks'::text), ('coupons'::text), ('students'::text), ('subscriptions'::text),
    ('user_coupon_links'::text)
)
SELECT tp.table_name, tp.grantee, tp.privilege_type
FROM information_schema.table_privileges tp
JOIN t9 ON t9.table_name = tp.table_name
WHERE tp.table_schema = 'public'
  AND tp.grantee IN ('anon', 'authenticated', 'PUBLIC', 'service_role')
ORDER BY tp.table_name, tp.grantee, tp.privilege_type;

-- ========== A37-06 — EXECUTE grants funções prioritárias (complemento B2) ==========
-- Não inclui definição do corpo — cruzar com A37-01/02/03/08 e evidências B1/B2 do Hosted.
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'get_platform_authorization_context',
    'current_user_has_platform_role',
    'grant_platform_role_service',
    'revoke_platform_role_service',
    'provision_company_for_platform_super_admin',
    'update_company_for_platform_super_admin',
    'redeem_company_join_code',
    'redeem_master_code',
    'validate_and_apply_coupon',
    'update_own_profile',
    'create_auth_user'
  )
ORDER BY routine_name, grantee;

-- ========== A37-07 — Triggers sensíveis (inventário; sem avaliar segurança por trecho cortado) ==========
-- Parte 1: lista de triggers (metadados)
SELECT tg.tgname AS trigger_name,
       c.relname AS table_name,
       p.proname AS trigger_function,
       p.oid AS trigger_function_oid
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = tg.tgfoid
WHERE n.nspname = 'public'
  AND NOT tg.tgisinternal
  AND (
    p.proname ILIKE '%gym_id%'
    OR p.proname = 'protect_users_billing_columns'
    OR tg.tgname ILIKE '%coupon%'
    OR tg.tgname ILIKE '%updated_at%'
  )
ORDER BY c.relname, tg.tgname;

-- Parte 2: definição COMPLETA das funções de trigger distintas (uma linha por oid)
SELECT DISTINCT ON (p.oid)
       p.proname AS trigger_function,
       pg_get_function_identity_arguments(p.oid) AS args,
       pg_get_functiondef(p.oid) AS definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = tg.tgfoid
WHERE n.nspname = 'public'
  AND NOT tg.tgisinternal
  AND (
    p.proname ILIKE '%gym_id%'
    OR p.proname = 'protect_users_billing_columns'
    OR tg.tgname ILIKE '%coupon%'
    OR tg.tgname ILIKE '%updated_at%'
  )
ORDER BY p.oid, p.proname;

-- ========== A37-08 — Definição protect_users_billing_columns (integridade) ==========
SELECT pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'protect_users_billing_columns';

-- ========== A37-09 — BYOK: inventário de existência (030–052; não prova apply nem segurança) ==========
-- object_exists = false não distingue assinatura/grants — cruzar com A34 H6/H7 quando aplicável.
WITH expected(obj_kind, obj_name) AS (
  VALUES
    ('table', 'user_ai_credentials'),
    ('table', 'student_ai_individual_consent'),
    ('table', 'student_ai_individual_consent_events'),
    ('table', 'ai_proxy_inflight'),
    ('table', 'ai_proxy_rate_buckets'),
    ('function', '_ai_proxy_rate_limit_for_operation'),
    ('function', '_student_ai_individual_profile_gate'),
    ('function', 'ai_proxy_rate_limit_consume'),
    ('function', 'ai_proxy_rate_limit_release'),
    ('function', 'assert_student_ai_individual_access'),
    ('function', 'assert_student_ai_individual_profile_only'),
    ('function', 'get_ai_credential_status'),
    ('function', 'get_student_ai_individual_consent_status'),
    ('function', 'set_student_ai_individual_consent')
)
SELECT
  e.obj_kind,
  e.obj_name,
  CASE
    WHEN e.obj_kind = 'table' THEN EXISTS (
      SELECT 1
      FROM information_schema.tables
      WHERE table_schema = 'public'
        AND table_name = e.obj_name
    )
    ELSE EXISTS (
      SELECT 1
      FROM pg_proc p
      WHERE p.pronamespace = 'public'::regnamespace
        AND p.proname = e.obj_name
    )
  END AS object_exists
FROM expected e
ORDER BY e.obj_kind, e.obj_name;