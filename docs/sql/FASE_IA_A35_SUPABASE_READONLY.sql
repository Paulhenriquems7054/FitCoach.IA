-- ============================================================================
-- FASE IA-A.3.5 — Auditoria complementar READ-ONLY
-- Project Ref: dbugchiwqwnrnnnsszel (confirmar no Dashboard antes de executar)
-- Um bloco por vez. Somente SELECT / catálogo. Sem RPC de negócio.
--
-- Nota (precisão consultas, pós-revisão IA-A.3.7): blocos abaixo foram alinhados
-- para schema public explícito, relkind correto e table_exists/rls_forced — não
-- constituem nova evidência de execução no Hosted.
-- ============================================================================

-- ========== FRENTE A0 — Metadado de sessão ==========
SELECT current_database() AS database_name, current_user AS db_user, now() AS executed_at;

-- ========== FRENTE A1 — 18 tabelas sem RLS (H2): existência + flags RLS ==========
WITH no_rls_expected(table_name) AS (
  VALUES
    ('academies'::text), ('ai_monthly_usage'::text), ('ai_usage'::text),
    ('ai_usage_logs'::text), ('app_plans'::text), ('cakto_webhooks'::text),
    ('coupons'::text), ('email_queue'::text), ('email_templates'::text),
    ('invites'::text), ('plans'::text), ('spending_analysis'::text),
    ('spending_logs'::text), ('students'::text), ('subscriptions'::text),
    ('usage_alerts'::text), ('usage_tracking'::text), ('user_coupon_links'::text)
)
SELECT e.table_name,
       (t.oid IS NOT NULL) AS table_exists,
       COALESCE(t.relrowsecurity, false) AS rls_enabled,
       COALESCE(t.relforcerowsecurity, false) AS rls_forced
FROM no_rls_expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_class t
  ON t.relnamespace = n.oid
 AND t.relname = e.table_name
 AND t.relkind IN ('r', 'p')
ORDER BY e.table_name;

-- ========== FRENTE A2 — Privilégios TABLE (anon / authenticated / service_role) ==========
WITH no_rls_expected(table_name) AS (
  VALUES
    ('academies'::text), ('ai_monthly_usage'::text), ('ai_usage'::text),
    ('ai_usage_logs'::text), ('app_plans'::text), ('cakto_webhooks'::text),
    ('coupons'::text), ('email_queue'::text), ('email_templates'::text),
    ('invites'::text), ('plans'::text), ('spending_analysis'::text),
    ('spending_logs'::text), ('students'::text), ('subscriptions'::text),
    ('usage_alerts'::text), ('usage_tracking'::text), ('user_coupon_links'::text)
)
SELECT tp.table_name, tp.grantee, tp.privilege_type
FROM information_schema.table_privileges tp
JOIN no_rls_expected e ON e.table_name = tp.table_name
WHERE tp.table_schema = 'public'
  AND tp.grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
ORDER BY tp.table_name, tp.grantee, tp.privilege_type;

-- ========== FRENTE A3 — Policies (esperado vazio se RLS desligado) ==========
SELECT schemaname, tablename, policyname, roles, cmd
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'academies', 'ai_monthly_usage', 'ai_usage', 'ai_usage_logs', 'app_plans',
    'cakto_webhooks', 'coupons', 'email_queue', 'email_templates', 'invites',
    'plans', 'spending_analysis', 'spending_logs', 'students', 'subscriptions',
    'usage_alerts', 'usage_tracking', 'user_coupon_links'
  )
ORDER BY tablename, policyname;

-- ========== FRENTE A4 — Tabelas expostas via PostgREST (aproximação: GRANT SELECT/INSERT a anon/auth) ==========
SELECT DISTINCT table_name, grantee,
       string_agg(privilege_type, ', ' ORDER BY privilege_type) AS privileges
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated', 'service_role')
  AND privilege_type IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES')
GROUP BY table_name, grantee
HAVING table_name IN (
  'students', 'academies', 'subscriptions', 'ai_monthly_usage', 'ai_usage',
  'ai_usage_logs', 'cakto_webhooks', 'user_coupon_links', 'coupons'
)
ORDER BY table_name, grantee;

-- ========== FRENTE B1 — Funções SECURITY DEFINER prioritárias (existência + metadados) ==========
-- Várias linhas por function_name se houver sobrecarga — conferir coluna args.
WITH priority(proname) AS (
  VALUES
    ('create_auth_user'::text),
    ('get_platform_authorization_context'::text),
    ('get_current_user_gym_id'::text),
    ('get_current_user_gym_role'::text),
    ('current_user_has_platform_role'::text),
    ('provision_company_for_platform_super_admin'::text),
    ('update_company_for_platform_super_admin'::text),
    ('redeem_company_join_code'::text),
    ('redeem_academy_activation_code'::text),
    ('validate_and_apply_coupon'::text),
    ('apply_paid_recharge'::text),
    ('get_student_academy_access'::text),
    ('grant_platform_role_service'::text),
    ('revoke_platform_role_service'::text),
    ('update_own_profile'::text),
    ('preview_academy_activation_code'::text),
    ('preview_coupon_code'::text),
    ('redeem_master_code'::text)
)
SELECT pr.proname AS function_name,
       (p.oid IS NOT NULL) AS function_exists,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner_name,
       p.proconfig
FROM priority pr
LEFT JOIN pg_proc p
  ON p.pronamespace = 'public'::regnamespace
 AND p.proname = pr.proname
ORDER BY pr.proname, args NULLS FIRST;

-- ========== FRENTE B2 — EXECUTE grants funções prioritárias ==========
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'create_auth_user', 'get_platform_authorization_context', 'get_current_user_gym_id',
    'get_current_user_gym_role', 'current_user_has_platform_role',
    'provision_company_for_platform_super_admin', 'update_company_for_platform_super_admin',
    'redeem_company_join_code', 'redeem_academy_activation_code', 'validate_and_apply_coupon',
    'apply_paid_recharge', 'get_student_academy_access', 'grant_platform_role_service',
    'revoke_platform_role_service', 'update_own_profile', 'preview_academy_activation_code',
    'preview_coupon_code', 'redeem_master_code'
  )
ORDER BY routine_name, grantee;

-- ========== FRENTE B3 — Presença de auth.uid() na definição (heurística textual) ==========
WITH priority(proname) AS (
  VALUES
    ('get_platform_authorization_context'::text),
    ('redeem_company_join_code'::text),
    ('apply_paid_recharge'::text),
    ('get_student_academy_access'::text),
    ('update_own_profile'::text),
    ('redeem_master_code'::text)
)
SELECT pr.proname,
       (p.oid IS NOT NULL) AS function_exists,
       CASE
         WHEN p.oid IS NULL THEN NULL
         ELSE position('auth.uid()' in pg_get_functiondef(p.oid)) > 0
       END AS mentions_auth_uid,
       CASE
         WHEN p.oid IS NULL THEN NULL
         ELSE position('search_path' in coalesce(array_to_string(p.proconfig, ','), '')) > 0
       END AS has_proconfig_search_path
FROM priority pr
LEFT JOIN pg_proc p
  ON p.pronamespace = 'public'::regnamespace
 AND p.proname = pr.proname
ORDER BY pr.proname, p.oid NULLS FIRST;

-- ========== FRENTE B4 — Listagem completa SECURITY DEFINER (complemento H18) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       pg_get_userbyid(p.proowner) AS owner_name,
       p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prokind = 'f' AND p.prosecdef
ORDER BY p.proname, args;

-- ========== FRENTE C1 — Triggers public (detalhe H13) ==========
SELECT tg.tgname AS trigger_name,
       c.relname AS table_name,
       p.proname AS function_name,
       CASE tg.tgenabled WHEN 'O' THEN 'origin' WHEN 'D' THEN 'disabled' WHEN 'R' THEN 'replica' WHEN 'A' THEN 'always' END AS enabled,
       (tg.tgtype::int & 2) <> 0 AS is_before,
       (tg.tgtype::int & 4) <> 0 AS is_insert,
       (tg.tgtype::int & 8) <> 0 AS is_delete,
       (tg.tgtype::int & 16) <> 0 AS is_update
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = tg.tgfoid
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND NOT tg.tgisinternal
ORDER BY c.relname, tg.tgname;

-- ========== FRENTE C2 — Triggers em tabelas sensíveis ==========
SELECT c.relname AS table_name, tg.tgname, p.proname AS trigger_function
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = tg.tgfoid
WHERE n.nspname = 'public'
  AND NOT tg.tgisinternal
  AND c.relkind IN ('r', 'p')
  AND c.relname IN ('users', 'students', 'companies', 'completed_workouts', 'user_coupon_links', 'coupons')
ORDER BY c.relname, tg.tgname;

-- ========== FRENTE C3 — View companies_summary (definição) ==========
-- Parte 1: existência + metadados (public, relkind = v)
SELECT c.relname AS view_name,
       c.relkind,
       pg_get_userbyid(c.relowner) AS owner,
       c.reloptions,
       true AS view_exists
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'v'
  AND c.relname = 'companies_summary';

-- Parte 2: definição — executar SOMENTE se a Parte 1 retornou linha
SELECT c.relname AS view_name,
       pg_get_viewdef(c.oid, true) AS view_definition
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'v'
  AND c.relname = 'companies_summary';

-- ========== FRENTE C4 — Grants na view companies_summary ==========
SELECT table_name, grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name = 'companies_summary'
  AND grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
ORDER BY grantee, privilege_type;

-- ========== FRENTE D1 — BYOK checklist (repetição H4/H6 para pós-apply futuro) ==========
-- Ver FASE_IA_A34 blocos H4, H6, H7–H10.
-- Inventário ampliado: FASE_IA_A37 bloco A37-09.

-- ========== FRENTE D2 — platform_admin_roles (pré-requisito 050) ==========
SELECT
  (c.oid IS NOT NULL) AS platform_admin_roles_exists,
  COALESCE(c.relrowsecurity, false) AS rls_enabled,
  COALESCE(c.relforcerowsecurity, false) AS rls_forced
FROM pg_namespace n
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid
 AND c.relname = 'platform_admin_roles'
 AND c.relkind IN ('r', 'p')
WHERE n.nspname = 'public';

-- ========== FRENTE E1 — Placeholder checklist Edges/secrets (executar no Dashboard, não SQL) ==========
-- ai-proxy: Presente / Ausente / Não verificado
-- ai-byok-credential: idem
-- AI_CREDENTIALS_ENCRYPTION_KEY: idem (sem valor)