-- ============================================================================
-- FASE 039 — Consultas READ-ONLY para Supabase Hosted (SQL Editor)
-- FitCoach.IA — NÃO executar DDL/DML. Somente SELECT / catálogo.
-- Executar por bloco (H-039-01 … H-039-12) e guardar resultados para o relatório.
-- Data de preparação: 2025-12-02
-- ============================================================================

-- ---------------------------------------------------------------------------
-- H-039-01 — Inventário das RPCs relevantes (existência, assinatura, segurança)
-- ---------------------------------------------------------------------------
SELECT
  p.oid,
  n.nspname AS schema_name,
  p.proname AS function_name,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_function_result(p.oid) AS result_type,
  p.prosecdef AS security_definer,
  p.proconfig AS config_settings,
  r.rolname AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_company_join_code',
    'redeem_company_join_code',
    'redeem_master_code',
    'get_user_company_links',
    'link_staff_company_membership',
    'get_platform_authorization_context',
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'redeem_academy_activation_code',
    'preview_academy_activation_code',
    'generate_master_code',
    'generate_company_join_code',
    'get_owner_join_code',
    'rotate_company_join_code',
    'validate_master_code',
    'count_company_student_licenses',
    'revoke_expired_subscriptions'
  )
ORDER BY p.proname, identity_arguments;

-- EXECUTE por função (authenticated / anon / PUBLIC)
SELECT
  routine_schema,
  routine_name,
  grantee,
  privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'preview_company_join_code',
    'redeem_company_join_code',
    'redeem_master_code',
    'get_user_company_links',
    'link_staff_company_membership',
    'get_platform_authorization_context',
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'redeem_academy_activation_code',
    'generate_master_code',
    'generate_company_join_code',
    'validate_master_code',
    'revoke_expired_subscriptions'
  )
ORDER BY routine_name, grantee, privilege_type;

-- Contagem de overloads (divergência local: link_staff 2-arg vs 3-arg)
SELECT
  p.proname,
  COUNT(*) AS overload_count,
  array_agg(pg_get_function_identity_arguments(p.oid) ORDER BY p.oid) AS all_signatures
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'link_staff_company_membership',
    'academy_consume_usage',
    'verificar_limite_antes_uso'
  )
GROUP BY p.proname;

-- ---------------------------------------------------------------------------
-- H-039-02 — Estrutura `public.companies`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.companies') IS NOT NULL AS table_exists;

SELECT
  column_name,
  data_type,
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'companies'
ORDER BY ordinal_position;

SELECT
  tc.constraint_name,
  tc.constraint_type,
  kcu.column_name
FROM information_schema.table_constraints tc
LEFT JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
  AND tc.table_schema = kcu.table_schema
WHERE tc.table_schema = 'public' AND tc.table_name = 'companies'
ORDER BY tc.constraint_type, tc.constraint_name;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'companies';

-- Colunas críticas (presença ausente = linha vazia)
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'companies'
  AND column_name IN (
    'id', 'name', 'email', 'owner_id',
    'join_code', 'join_code_version', 'join_code_rotated_at', 'join_code_revoked_at',
    'max_licenses', 'master_code', 'status', 'payment_status',
    'started_at', 'expires_at', 'next_billing_date',
    'subscription_status', 'trial_ends_at', 'subscription_expires_at',
    'cakto_transaction_id', 'created_at', 'plan_type', 'plan_name'
  )
ORDER BY column_name;

-- ---------------------------------------------------------------------------
-- H-039-03 — `public.company_memberships`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.company_memberships') IS NOT NULL AS table_exists;

SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'company_memberships'
ORDER BY ordinal_position;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'company_memberships';

SELECT c.relname, c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'company_memberships';

SELECT policyname, cmd, roles::text, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'company_memberships'
ORDER BY policyname;

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'company_memberships'
ORDER BY grantee, privilege_type;

-- ---------------------------------------------------------------------------
-- H-039-04 — `public.company_licenses`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.company_licenses') IS NOT NULL AS table_exists;

SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'company_licenses'
ORDER BY ordinal_position;

SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'company_licenses';

SELECT policyname, cmd, roles::text
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'company_licenses';

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'company_licenses'
ORDER BY grantee, privilege_type;

SELECT conname, pg_get_constraintdef(oid) AS def
FROM pg_constraint
WHERE conrelid = 'public.company_licenses'::regclass;

-- ---------------------------------------------------------------------------
-- H-039-05 — `public.company_monthly_usage`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.company_monthly_usage') IS NOT NULL AS table_exists;

SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'company_monthly_usage'
ORDER BY ordinal_position;

SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'company_monthly_usage';

SELECT policyname, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'company_monthly_usage';

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'company_monthly_usage'
ORDER BY grantee, privilege_type;

-- ---------------------------------------------------------------------------
-- H-039-06 — `join_code_events` e `join_code_attempts`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.join_code_events') IS NOT NULL AS join_code_events_exists,
       to_regclass('public.join_code_attempts') IS NOT NULL AS join_code_attempts_exists;

SELECT 'join_code_events' AS tbl, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'join_code_events'
UNION ALL
SELECT 'join_code_attempts', column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'join_code_attempts'
ORDER BY tbl, column_name;

SELECT tablename, c.relrowsecurity AS rls_enabled
FROM pg_tables t
JOIN pg_class c ON c.relname = t.tablename
JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = t.schemaname
WHERE t.schemaname = 'public'
  AND t.tablename IN ('join_code_events', 'join_code_attempts');

SELECT tablename, policyname, cmd
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('join_code_events', 'join_code_attempts');

SELECT table_name, grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN ('join_code_events', 'join_code_attempts')
ORDER BY table_name, grantee, privilege_type;

-- ---------------------------------------------------------------------------
-- H-039-07 — Segurança `public.invites`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.invites') IS NOT NULL AS table_exists;

SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'invites'
ORDER BY ordinal_position;

SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'invites';

SELECT policyname, cmd, roles::text
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'invites';

SELECT grantee, privilege_type, is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'invites'
ORDER BY grantee, privilege_type;

-- ---------------------------------------------------------------------------
-- H-039-08 — Segurança `public.users`
-- ---------------------------------------------------------------------------
SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users';

SELECT policyname, cmd, roles::text, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users'
ORDER BY policyname;

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'users'
ORDER BY grantee, privilege_type;

SELECT column_name
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'users'
  AND column_name IN (
    'username', 'academias_id', 'gym_role', 'tenant_role',
    'gym_id', 'academy_id', 'company_id', 'plan_type', 'subscription_status'
  )
ORDER BY column_name;

-- Policies que citam username / dev123 / Administrador (somente metadado)
SELECT policyname, qual::text AS using_expr, with_check::text AS check_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users'
  AND (
    qual::text ILIKE '%username%'
    OR qual::text ILIKE '%dev123%'
    OR qual::text ILIKE '%Desenvolvedor%'
    OR qual::text ILIKE '%Administrador%'
    OR with_check::text ILIKE '%username%'
  );

-- Trigger billing (somente existência)
SELECT t.tgname, pg_get_triggerdef(t.oid, true) AS trigger_def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users'
  AND NOT t.tgisinternal
  AND t.tgname ILIKE '%billing%';

-- ---------------------------------------------------------------------------
-- H-039-09 — Segurança `public.companies`
-- ---------------------------------------------------------------------------
SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'companies';

SELECT policyname, cmd, roles::text, qual::text, with_check::text
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'companies'
ORDER BY policyname;

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'companies'
ORDER BY grantee, privilege_type;

SELECT policyname, qual::text
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'companies'
  AND (qual::text ILIKE '%username%' OR with_check::text ILIKE '%username%');

-- ---------------------------------------------------------------------------
-- H-039-10 — `platform_admin_roles`
-- ---------------------------------------------------------------------------
SELECT to_regclass('public.platform_admin_roles') IS NOT NULL AS table_exists;

SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
ORDER BY ordinal_position;

SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'platform_admin_roles';

SELECT policyname, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'platform_admin_roles';

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
ORDER BY grantee, privilege_type;

SELECT p.proname, pg_get_function_identity_arguments(p.oid)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND (
    pg_get_functiondef(p.oid) ILIKE '%platform_admin_roles%'
    OR p.proname IN (
      'get_platform_authorization_context',
      'current_user_has_platform_role',
      'grant_platform_role_service',
      'revoke_platform_role_service'
    )
  )
ORDER BY p.proname, 2;

-- ---------------------------------------------------------------------------
-- H-039-11 — Funções SECURITY DEFINER (join, convites, vagas, autorização)
-- ---------------------------------------------------------------------------
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef,
  p.proconfig,
  r.rolname AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.prosecdef = true
  AND (
    p.proname LIKE '%join%'
    OR p.proname LIKE '%company%'
    OR p.proname LIKE '%academy%'
    OR p.proname LIKE '%invite%'
    OR p.proname LIKE '%master%'
    OR p.proname LIKE '%platform%'
    OR p.proname LIKE '%redeem%'
    OR p.proname LIKE '%consume%'
    OR p.proname LIKE '%limite%'
    OR p.proname = 'revoke_expired_subscriptions'
  )
ORDER BY p.proname, args;

-- ---------------------------------------------------------------------------
-- H-039-12 — Grants e RLS em tabelas críticas adicionais
-- ---------------------------------------------------------------------------
SELECT
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled,
  (SELECT COUNT(*) FROM pg_policies pol
   WHERE pol.schemaname = 'public' AND pol.tablename = c.relname) AS policy_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
    'user_subscriptions',
    'app_settings',
    'academies',
    'academy_subscriptions',
    'student_academy_links',
    'b2b_codes',
    'cakto_webhooks',
    'payments',
    'recharges'
  )
ORDER BY c.relname;

SELECT table_name, grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN (
    'user_subscriptions',
    'app_settings',
    'academies',
    'academy_subscriptions',
    'student_academy_links'
  )
  AND grantee IN ('anon', 'authenticated', 'PUBLIC', 'service_role')
ORDER BY table_name, grantee, privilege_type;

-- Opcional: historico supabase_migrations (pode falhar 42P01 — registrar erro)
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version DESC
LIMIT 50;