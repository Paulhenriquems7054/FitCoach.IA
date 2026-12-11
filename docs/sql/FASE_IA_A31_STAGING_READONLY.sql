-- ============================================================================
-- FASE IA-A.3.1 — Consultas READ-ONLY (Supabase SQL Editor)
-- FitCoach.IA — Inventário BYOK / consentimento (migrations 030–052)
--
-- REGRAS:
-- 1) Executar SOMENTE no projeto Supabase de STAGING confirmado pelo responsável.
-- 2) NÃO usar o ref de produção documentado (dbugchiwqwnrnnnsszel) para homologação BYOK
--    sem autorização explícita e confirmação de que não é o alvo desta fase.
-- 3) Copiar UM bloco por vez (sem linhas Markdown).
-- 4) Não SELECT em key_ciphertext, key_iv ou conteúdo sensível.
-- 5) Não executar RPCs (apenas metadados).
-- 6) Não usar supabase_migrations.schema_migrations como prova.
-- ============================================================================

-- ========== A0 — Confirmação visual (metadado fraco — validar ref no Dashboard) ==========
SELECT current_database() AS database_name, current_user AS db_user, now() AS executed_at;

-- ========== B1 — Tabelas BYOK / rate / consent (existência + RLS) ==========
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text),
    ('student_ai_individual_consent'::text),
    ('student_ai_individual_consent_events'::text)
)
SELECT
  e.table_name,
  (c.oid IS NOT NULL) AS table_exists,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS force_rls_enabled
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid AND c.relkind = 'r' AND c.relname = e.table_name
ORDER BY e.table_name;

-- ========== B2 — Colunas (metadados; SEM bytea de credencial) ==========
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events'
  )
  AND column_name NOT IN ('key_ciphertext', 'key_iv')
ORDER BY table_name, ordinal_position;

-- ========== B3 — RPCs / funções (existência, args, SECURITY DEFINER) ==========
WITH expected(proname) AS (
  VALUES
    ('get_ai_credential_status'),
    ('ai_proxy_rate_limit_consume'),
    ('ai_proxy_rate_limit_release'),
    ('_ai_proxy_rate_limit_for_operation'),
    ('get_student_ai_individual_consent_status'),
    ('set_student_ai_individual_consent'),
    ('assert_student_ai_individual_access'),
    ('assert_student_ai_individual_profile_only'),
    ('_student_ai_individual_profile_gate')
)
SELECT
  e.proname AS function_name,
  (p.oid IS NOT NULL) AS function_exists,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS security_definer
FROM expected e
LEFT JOIN pg_proc p
  ON p.pronamespace = 'public'::regnamespace AND p.proname = e.proname
ORDER BY e.proname, args NULLS FIRST;

-- ========== B3b — search_path (proconfig em SECURITY DEFINER — esperado pg_catalog, public pós-030+) ==========
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.proconfig
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
    'get_ai_credential_status',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only',
    '_student_ai_individual_profile_gate'
  )
ORDER BY p.proname, args;

-- ========== B4 — EXECUTE grants em RPCs (authenticated / anon / service_role) ==========
SELECT
  routine_name,
  grantee,
  privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'get_ai_credential_status',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only'
  )
ORDER BY routine_name, grantee;

-- ========== B5 — Privilégios em tabelas (TABLE privileges) ==========
SELECT table_name, grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events'
  )
ORDER BY table_name, grantee, privilege_type;

-- ========== B6 — Policies RLS ==========
SELECT schemaname, tablename, policyname, permissive, roles, cmd
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'user_ai_credentials',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events'
  )
ORDER BY tablename, policyname;

-- ========== B7 — Heurística 051: consume permite byok_* (texto da função) ==========
SELECT
  p.proname,
  position('byok_upsert' in pg_get_functiondef(p.oid)) > 0 AS mentions_byok_upsert,
  position('v_byok' in pg_get_functiondef(p.oid)) > 0 AS mentions_v_byok
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'ai_proxy_rate_limit_consume';

-- ========== B8 — Heurística 052: opt-out sem profile gate (texto set_student_ai) ==========
-- Responsável: validar que o ramo p_opted_in false NÃO contém _student_ai_individual_profile_gate
SELECT LEFT(pg_get_functiondef(p.oid), 500) AS function_head,
       position('_student_ai_individual_profile_gate' in pg_get_functiondef(p.oid)) AS mentions_profile_gate
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'set_student_ai_individual_consent'
LIMIT 1;

-- ========== B9 — REVOKE gate interno (051): EXECUTE para authenticated em _student_ai_individual_profile_gate ==========
SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = '_student_ai_individual_profile_gate'
ORDER BY grantee;

-- ========== B10 — platform_admin_roles (dependência gate 050/051) ==========
SELECT EXISTS (
  SELECT 1
  FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
) AS platform_admin_roles_exists;

-- ========== B11 — Contagens agregadas (SEM ler credenciais) — opcional ==========
-- Descomente apenas se B1 confirmar table_exists = true para cada tabela.

-- SELECT COUNT(*) AS consent_rows FROM public.student_ai_individual_consent;
-- SELECT COUNT(*) AS consent_event_rows FROM public.student_ai_individual_consent_events;
-- SELECT COUNT(*) AS active_credentials
-- FROM public.user_ai_credentials WHERE revoked_at IS NULL;