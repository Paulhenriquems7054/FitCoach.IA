-- ============================================================================
-- FASE IA-A.3.3 — Complemento READ-ONLY ao FASE_IA_A31_STAGING_READONLY.sql
-- FitCoach.IA — Inventário estrutural + greenfield (projeto staging confirmado)
--
-- PRÉ-CONDIÇÃO OBRIGATÓRIA (Etapa Zero IA-A.3.3):
--   Seção 1 de docs/FASE_023_STAGING_IDENTIFICATION.md preenchida
--   Project Ref ≠ dbugchiwqwnrnnnsszel
--   Ref confirmado visualmente no Dashboard antes de executar qualquer bloco.
--
-- REGRAS:
--   1) Um bloco SELECT por execução (copiar sem comentários Markdown).
--   2) Somente metadados de catálogo — sem key_ciphertext, key_iv, secrets.
--   3) Não executar RPCs de negócio (consume, set_consent, etc.).
--   4) Não usar supabase_migrations.schema_migrations como prova de apply.
--   5) Blocos BYOK detalhados: usar também FASE_IA_A31_STAGING_READONLY.sql (A0–B11).
-- ============================================================================

-- ========== C0 — Metadado de sessão (fraco — validar ref no Dashboard, não só aqui) ==========
SELECT current_database() AS database_name, current_user AS db_user, now() AS executed_at;

-- ========== C1 — Schemas de usuário (não system internos) ==========
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name NOT IN ('pg_catalog', 'information_schema', 'pg_toast')
  AND schema_name NOT LIKE 'pg_temp_%'
  AND schema_name NOT LIKE 'pg_toast_temp_%'
ORDER BY schema_name;

-- ========== C2 — Greenfield: contagem de tabelas BASE em public ==========
SELECT
  COUNT(*) AS public_base_table_count,
  COUNT(*) FILTER (WHERE c.relrowsecurity) AS tables_with_rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r';

-- ========== C3 — Inventário completo de tabelas public (existência estrutural) ==========
SELECT
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
ORDER BY c.relname;

-- ========== C4 — Views e materialized views em public ==========
SELECT table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type IN ('VIEW', 'LOCAL TEMPORARY', 'FOREIGN')
ORDER BY table_type, table_name;

-- ========== C5 — Triggers em public (metadados) ==========
SELECT
  event_object_table AS table_name,
  trigger_name,
  action_timing,
  event_manipulation AS event,
  action_orientation
FROM information_schema.triggers
WHERE trigger_schema = 'public'
ORDER BY event_object_table, trigger_name;

-- ========== C6 — Funções em public (contagem por proname — detectar objeto inesperado) ==========
SELECT proname AS function_name, COUNT(*) AS overload_count
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prokind = 'f'
GROUP BY proname
ORDER BY proname;

-- ========== C7 — BYOK/consent: índices (somente se tabela existir) ==========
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
  i.relname AS index_name,
  ix.indisunique AS is_unique,
  ix.indisprimary AS is_primary
FROM expected e
JOIN pg_class t ON t.relname = e.table_name
JOIN pg_namespace n ON n.oid = t.relnamespace AND n.nspname = 'public'
JOIN pg_index ix ON ix.indrelid = t.oid
JOIN pg_class i ON i.oid = ix.indexrelid
ORDER BY e.table_name, i.relname;

-- ========== C8 — Constraints em tabelas BYOK (existência condicional via JOIN) ==========
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('student_ai_individual_consent'::text),
    ('student_ai_individual_consent_events'::text)
)
SELECT
  e.table_name,
  tc.constraint_name,
  tc.constraint_type
FROM expected e
JOIN information_schema.tables t
  ON t.table_schema = 'public' AND t.table_name = e.table_name
JOIN information_schema.table_constraints tc
  ON tc.table_schema = 'public' AND tc.table_name = e.table_name
ORDER BY e.table_name, tc.constraint_type, tc.constraint_name;

-- ========== C9 — Heurística migrations 030–052: checklist booleano (LEFT JOIN — seguro em DB vazio) ==========
WITH expected(obj_kind, obj_name) AS (
  VALUES
    ('table', 'user_ai_credentials'),
    ('table', 'ai_proxy_rate_buckets'),
    ('table', 'ai_proxy_inflight'),
    ('table', 'student_ai_individual_consent'),
    ('table', 'student_ai_individual_consent_events'),
    ('table', 'platform_admin_roles'),
    ('function', 'get_ai_credential_status'),
    ('function', 'ai_proxy_rate_limit_consume'),
    ('function', 'ai_proxy_rate_limit_release'),
    ('function', 'get_student_ai_individual_consent_status'),
    ('function', 'set_student_ai_individual_consent'),
    ('function', 'assert_student_ai_individual_access'),
    ('function', 'assert_student_ai_individual_profile_only'),
    ('function', '_student_ai_individual_profile_gate')
)
SELECT
  e.obj_kind,
  e.obj_name,
  CASE
    WHEN e.obj_kind = 'table' THEN EXISTS (
      SELECT 1 FROM information_schema.tables
      WHERE table_schema = 'public' AND table_name = e.obj_name
    )
    WHEN e.obj_kind = 'function' THEN EXISTS (
      SELECT 1 FROM pg_proc p
      JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = e.obj_name
    )
    ELSE NULL
  END AS object_exists
FROM expected e
ORDER BY e.obj_kind, e.obj_name;

-- ========== C10 — Sinal de “não greenfield”: tabelas típicas de app FitCoach (sem presumir migrate) ==========
WITH app_markers(table_name) AS (
  VALUES
    ('users'::text),
    ('user_subscriptions'::text),
    ('academy_subscriptions'::text),
    ('companies'::text),
    ('cakto_webhooks'::text)
)
SELECT
  m.table_name,
  EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = m.table_name
  ) AS marker_table_exists
FROM app_markers m
ORDER BY m.table_name;

-- ========== C11 — service_role / anon: grants agregados em public (metadado) ==========
SELECT grantee, COUNT(DISTINCT table_name) AS tables_with_privilege
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated', 'service_role')
GROUP BY grantee
ORDER BY grantee;