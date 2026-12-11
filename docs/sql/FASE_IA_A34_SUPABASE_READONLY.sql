-- ============================================================================
-- FASE IA-A.3.4 — Inventário READ-ONLY — Supabase único (produção controlada)
-- Project Ref esperado: dbugchiwqwnrnnnsszel
--
-- ANTES DE EXECUTAR:
--   Confirmar visualmente no Dashboard → Settings → General → Project Ref.
--   Não executar se o ref do painel for diferente.
--
-- REGRAS:
--   Somente SELECT / catálogo. Sem DDL/DML. Sem RPC de negócio.
--   Sem key_ciphertext, key_iv, PII, secrets.
--   Não usar supabase_migrations.schema_migrations como prova de apply.
--   Um bloco por execução no SQL Editor.
-- ============================================================================

-- ========== H0 — Sessão (metadado fraco) ==========
SELECT current_database() AS database_name, current_user AS db_user, now() AS executed_at;

-- ========== H1 — Schemas ==========
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name NOT IN ('pg_catalog', 'information_schema', 'pg_toast')
  AND schema_name NOT LIKE 'pg_temp_%'
ORDER BY schema_name;

-- ========== H2 — Tabelas public (inventário + RLS) ==========
SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled, c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'r'
ORDER BY c.relname;

-- ========== H3 — Contagem tabelas public ==========
SELECT COUNT(*) AS public_base_table_count,
       COUNT(*) FILTER (WHERE c.relrowsecurity) AS with_rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'r';

-- ========== H4 — BYOK / consent / rate (existência) ==========
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text),
    ('student_ai_individual_consent'::text),
    ('student_ai_individual_consent_events'::text)
)
SELECT e.table_name,
       (c.oid IS NOT NULL) AS table_exists,
       c.relrowsecurity AS rls_enabled
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_class c ON c.relnamespace = n.oid AND c.relkind = 'r' AND c.relname = e.table_name
ORDER BY e.table_name;

-- ========== H5 — Colunas BYOK/consent (exclui bytea de segredo) ==========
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

-- ========== H6 — RPCs BYOK / consent / rate ==========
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
SELECT e.proname AS function_name,
       (p.oid IS NOT NULL) AS function_exists,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config
FROM expected e
LEFT JOIN pg_proc p ON p.pronamespace = 'public'::regnamespace AND p.proname = e.proname
ORDER BY e.proname, args NULLS FIRST;

-- ========== H7 — Heurísticas migrations 051 / 052 (definição no catálogo) ==========
SELECT p.proname,
       position('byok_upsert' in pg_get_functiondef(p.oid)) > 0 AS mentions_byok_upsert,
       position('v_byok' in pg_get_functiondef(p.oid)) > 0 AS mentions_v_byok
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'ai_proxy_rate_limit_consume';

SELECT p.proname,
       position('_student_ai_individual_profile_gate' in pg_get_functiondef(p.oid)) AS mentions_profile_gate
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'set_student_ai_individual_consent'
LIMIT 1;

-- ========== H8 — EXECUTE grants (RPCs BYOK) ==========
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'get_ai_credential_status',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only',
    '_student_ai_individual_profile_gate'
  )
ORDER BY routine_name, grantee;

-- ========== H9 — Table privileges BYOK ==========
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

-- ========== H10 — RLS policies BYOK ==========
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

-- ========== H11 — Índices BYOK (somente se tabela existir) ==========
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('student_ai_individual_consent'::text),
    ('student_ai_individual_consent_events'::text)
)
SELECT e.table_name, i.relname AS index_name, ix.indisunique, ix.indisprimary
FROM expected e
JOIN pg_class t ON t.relname = e.table_name
JOIN pg_namespace n ON n.oid = t.relnamespace AND n.nspname = 'public'
JOIN pg_index ix ON ix.indrelid = t.oid
JOIN pg_class i ON i.oid = ix.indexrelid
ORDER BY e.table_name, i.relname;

-- ========== H12 — Constraints BYOK ==========
WITH expected(table_name) AS (
  VALUES ('user_ai_credentials'::text), ('student_ai_individual_consent'::text), ('student_ai_individual_consent_events'::text)
)
SELECT e.table_name, tc.constraint_name, tc.constraint_type
FROM expected e
JOIN information_schema.tables t ON t.table_schema = 'public' AND t.table_name = e.table_name
JOIN information_schema.table_constraints tc ON tc.table_schema = 'public' AND tc.table_name = e.table_name
ORDER BY e.table_name, tc.constraint_type;

-- ========== H13 — Triggers em public ==========
SELECT event_object_table AS table_name, trigger_name, action_timing, event_manipulation
FROM information_schema.triggers
WHERE trigger_schema = 'public'
ORDER BY event_object_table, trigger_name;

-- ========== H14 — Views em public ==========
SELECT table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'public' AND table_type = 'VIEW'
ORDER BY table_name;

-- ========== H15 — platform_admin_roles (dependência gate 050+) ==========
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
) AS platform_admin_roles_exists;

-- ========== H16 — Marcadores billing / app (existência, não conteúdo) ==========
WITH markers(table_name) AS (
  VALUES
    ('users'::text),
    ('user_subscriptions'::text),
    ('academy_subscriptions'::text),
    ('companies'::text),
    ('company_monthly_usage'::text),
    ('cakto_webhooks'::text),
    ('student_academy_links'::text)
)
SELECT m.table_name,
       EXISTS (
         SELECT 1 FROM information_schema.tables
         WHERE table_schema = 'public' AND table_name = m.table_name
       ) AS exists
FROM markers m
ORDER BY m.table_name;

-- ========== H17 — Amostra RPCs billing/academia (existência) ==========
WITH expected(proname) AS (
  VALUES
    ('consume_b2c_text_message'),
    ('consume_b2c_voice_seconds'),
    ('academy_consume_usage'),
    ('redeem_master_code'),
    ('preview_academy_activation_code'),
    ('apply_paid_recharge')
)
SELECT e.proname,
       EXISTS (
         SELECT 1 FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.proname = e.proname
       ) AS function_exists
FROM expected e
ORDER BY e.proname;

-- ========== H18 — Funções SECURITY DEFINER em public (contagem por nome) ==========
SELECT p.proname, COUNT(*) AS overloads, BOOL_OR(p.prosecdef) AS any_security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prokind = 'f'
GROUP BY p.proname
HAVING BOOL_OR(p.prosecdef)
ORDER BY p.proname;

-- ========== H19 — Grants agregados anon / authenticated / service_role ==========
SELECT grantee, COUNT(DISTINCT table_name) AS tables_with_table_privilege
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated', 'service_role')
GROUP BY grantee
ORDER BY grantee;