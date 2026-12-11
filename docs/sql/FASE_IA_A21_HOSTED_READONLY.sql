-- FASE IA-A.2.1 — consultas READ-ONLY para Supabase SQL Editor
-- Copiar UM bloco por vez. Não incluir linhas com ``` .

-- ========== F.1 — Existência tabelas BYOK + rate (030/031) ==========
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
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

-- ========== F.3 — Funções RPC BYOK / rate ==========
WITH expected(function_name) AS (
  VALUES
    ('get_ai_credential_status'::text),
    ('ai_proxy_rate_limit_consume'::text),
    ('ai_proxy_rate_limit_release'::text)
)
SELECT
  e.function_name,
  (p.oid IS NOT NULL) AS function_exists,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS security_definer
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_proc p ON p.pronamespace = n.oid AND p.proname = e.function_name
ORDER BY e.function_name, args NULLS FIRST;

-- ========== F.5 — Policies RLS (0 linhas esperado se tabelas ausentes) ==========
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('user_ai_credentials', 'ai_proxy_rate_buckets', 'ai_proxy_inflight')
ORDER BY tablename, policyname;

-- ========== Opt-in — colunas comerciais em users (NÃO reutilizar como opt-in) ==========
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
    'modo_demo', 'interacoes_demo_usadas', 'subscription_status',
    'ai_subscription_status', 'trial_active'
  )
ORDER BY column_name;

-- ========== Busca tabelas de preferência/consentimento ==========
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (
    table_name ILIKE '%preference%'
    OR table_name ILIKE '%opt%'
    OR table_name ILIKE '%consent%'
  )
ORDER BY table_name;

-- ========== F.2 — Colunas user_ai_credentials (SOMENTE se F.1 table_exists = true) ==========
-- SELECT column_name, data_type, is_nullable
-- FROM information_schema.columns
-- WHERE table_schema = 'public' AND table_name = 'user_ai_credentials'
-- ORDER BY ordinal_position;

-- ========== Contagem agregada (SOMENTE se tabela existir) ==========
-- SELECT
--   COUNT(*) AS total_rows,
--   COUNT(*) FILTER (WHERE revoked_at IS NULL) AS active_rows,
--   COUNT(DISTINCT user_id) FILTER (WHERE revoked_at IS NULL) AS distinct_users_active
-- FROM public.user_ai_credentials;