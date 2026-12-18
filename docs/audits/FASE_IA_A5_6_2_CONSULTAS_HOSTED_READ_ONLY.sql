-- ============================================================================
-- FITCOACH.IA — FASE IA-A.5.6.2
-- Pacote SQL READ-ONLY para validação Hosted antes do apply da migration 054
--   public.resolve_coach_context(TEXT, UUID)
--
-- Projeto (ref. documental): dbugchiwqwnrnnnsszel
-- REGRAS:
--   • Executar cada bloco separadamente no SQL Editor (Dashboard Supabase).
--   • Somente SELECT / WITH … SELECT — sem DDL, DML, RPC de negócio, sem chamar 054.
--   • Não retorna linhas de alunos (sem SELECT em tabelas de vínculo/dados).
--   • Erro 42P01 (relation does not exist): anotar — evidência de objeto ausente.
--   • Erro 42501 (permission denied): classificar item como NÃO VERIFICADO.
-- ============================================================================


-- ============================================================================
-- CONSULTA 01 — Identificação do ambiente
-- Interpretação:
--   • server_version: major PostgreSQL (Supabase).
--   • current_database: nome do DB (não é o project ref).
--   • session_user / current_user: role da sessão SQL Editor (geralmente postgres).
--   • Não expõe secrets; não lista usuários da aplicação.
-- ============================================================================
SELECT version() AS server_version;

SELECT current_database() AS database_name,
       session_user,
       current_user,
       current_setting('server_version_num', true) AS server_version_num;


-- ============================================================================
-- CONSULTA 02 — Existência nominal das tabelas (catálogo)
-- Interpretação:
--   • existe = true → objeto presente no schema public (não prova colunas corretas).
--   • existe = false → RPC 054 degrada caminhos (ver migration) ou falha staff/student_company.
-- companies: não é lida pela 054; útil para validar FK de company_memberships.
-- ============================================================================
SELECT 'company_licenses' AS objeto,
       to_regclass('public.company_licenses') IS NOT NULL AS existe
UNION ALL
SELECT 'company_memberships',
       to_regclass('public.company_memberships') IS NOT NULL
UNION ALL
SELECT 'student_academy_links',
       to_regclass('public.student_academy_links') IS NOT NULL
UNION ALL
SELECT 'academy_subscriptions',
       to_regclass('public.academy_subscriptions') IS NOT NULL
UNION ALL
SELECT 'companies',
       to_regclass('public.companies') IS NOT NULL
ORDER BY 1;


-- ============================================================================
-- CONSULTA 03 — Estrutura de colunas (information_schema — seguro se tabela ausente)
-- Interpretação:
--   • Sem linhas para um table_name ⇒ tabela ausente OU sem permissão de catálogo.
--   • Cruzar com lista “esperada 054” no relatório IA-A.5.6.2 (seção inventário).
-- Colunas mínimas esperadas pela 054:
--   company_licenses: user_id, company_id, status, seat_role (opcional em Hosted legado)
--   company_memberships: user_id, company_id, role, status
--   student_academy_links: student_user_id, academy_subscription_id, status
--   academy_subscriptions: id, status
-- ============================================================================
SELECT table_name,
       column_name,
       data_type,
       udt_name,
       is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY table_name, ordinal_position;


-- ============================================================================
-- CONSULTA 04 — Constraints e foreign keys (information_schema — sem regclass)
-- Interpretação:
--   • PRIMARY KEY / UNIQUE / CHECK: validar status e roles compatíveis com 054.
--   • FOREIGN KEY: relações company_id → companies, academy_subscription_id → academy_subscriptions.
--   • CHECK em status/role pode ser mais restrito que o código — anotar diferenças.
-- ============================================================================
SELECT tc.table_name,
       tc.constraint_type,
       tc.constraint_name,
       cc.check_clause
FROM information_schema.table_constraints AS tc
LEFT JOIN information_schema.check_constraints AS cc
  ON cc.constraint_schema = tc.constraint_schema
 AND cc.constraint_name = tc.constraint_name
WHERE tc.table_schema = 'public'
  AND tc.table_name IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;

SELECT kcu.table_name,
       kcu.column_name,
       ccu.table_name AS foreign_table_name,
       ccu.column_name AS foreign_column_name,
       tc.constraint_name
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
  ON tc.constraint_schema = kcu.constraint_schema
 AND tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage AS ccu
  ON ccu.constraint_schema = tc.constraint_schema
 AND ccu.constraint_name = tc.constraint_name
WHERE tc.table_schema = 'public'
  AND tc.constraint_type = 'FOREIGN KEY'
  AND kcu.table_name IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions'
  )
ORDER BY kcu.table_name, kcu.ordinal_position;


-- ============================================================================
-- CONSULTA 05 — Índices relevantes (pg_indexes — vazio se tabela ausente)
-- Interpretação:
--   • Busca substrings em indexdef: user_id, company_id, student_user_id,
--     academy_subscription_id, status, seat_role.
--   • Ausência de índice não bloqueia apply 054; impacto é performance em escala.
-- ============================================================================
SELECT schemaname,
       tablename,
       indexname,
       indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions'
  )
  AND (
    indexdef ILIKE '%user_id%'
    OR indexdef ILIKE '%company_id%'
    OR indexdef ILIKE '%student_user_id%'
    OR indexdef ILIKE '%academy_subscription_id%'
    OR indexdef ILIKE '%status%'
    OR indexdef ILIKE '%seat_role%'
  )
ORDER BY tablename, indexname;


-- ============================================================================
-- CONSULTA 06 — Estado da função resolve_coach_context (NÃO invocar a RPC)
-- Interpretação:
--   • function_exists = false ⇒ esperado ANTES do deploy 054.
--   • prosecdef = true ⇒ SECURITY DEFINER (esperado após apply).
--   • proconfig deve conter search_path=pg_catalog, public (pós-054).
--   • function_owner: anotar; owner típico postgres/supabase_admin no SQL Editor.
-- ============================================================================
SELECT EXISTS (
  SELECT 1
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'resolve_coach_context'
) AS function_exists;

SELECT p.proname AS function_name,
       pg_catalog.pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_catalog.format_type(p.prorettype, NULL) AS return_type,
       l.lanname AS language,
       p.prosecdef AS security_definer,
       p.provolatile AS volatility,
       p.proconfig AS config_settings,
       pg_catalog.pg_get_userbyid(p.proowner) AS function_owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
ORDER BY identity_args;


-- ============================================================================
-- CONSULTA 07 — Privilégios EXECUTE na função (se existir)
-- Interpretação (esperado PÓS-054 conforme migration):
--   • authenticated: EXECUTE permitido.
--   • anon e PUBLIC: sem EXECUTE.
-- Se function_exists = false, routine_privileges retorna vazio — normal.
-- Subquery de papéis: se 42501 em algum has_function_privilege, ignorar linha.
-- ============================================================================
SELECT grantee,
       privilege_type,
       routine_name,
       specific_name
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'resolve_coach_context'
ORDER BY grantee, privilege_type;

SELECT r.rolname AS role_name,
       CASE
         WHEN EXISTS (
           SELECT 1 FROM pg_proc p
           JOIN pg_namespace n ON n.oid = p.pronamespace
           WHERE n.nspname = 'public'
             AND p.proname = 'resolve_coach_context'
             AND pg_catalog.pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid'
         ) THEN has_function_privilege(
           r.oid,
           'public.resolve_coach_context(text, uuid)',
           'EXECUTE'
         )
         ELSE NULL
       END AS can_execute_resolve_coach_context
FROM pg_roles r
WHERE r.rolname IN ('anon', 'authenticated', 'postgres', 'service_role')
ORDER BY r.rolname;


-- ============================================================================
-- CONSULTA 08 — RLS e políticas (metadados — sem ler linhas de negócio)
-- Interpretação:
--   • rls_enabled: migration 040/012b/023 costumam habilitar RLS.
--   • FORCE RLS (relforcerowsecurity): raro; anotar se true.
--   • student_academy_links: após 015, authenticated pode não ter SELECT na tabela
--     — 054 lê via SECURITY DEFINER (esperado).
--   • Políticas vazias + RLS on ⇒ deny-by-default para o papel sem policy.
-- ============================================================================
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY c.relname;

SELECT schemaname,
       tablename,
       policyname,
       cmd,
       roles::text AS policy_roles,
       qual IS NOT NULL AS has_using_expression,
       with_check IS NOT NULL AS has_with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY tablename, policyname;

SELECT grantee,
       table_name,
       privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions'
  )
  AND grantee IN ('anon', 'authenticated', 'PUBLIC', 'postgres', 'service_role')
ORDER BY table_name, grantee, privilege_type;


-- ============================================================================
-- CONSULTA 09 — Histórico de migrations (não é prova única de schema)
-- Interpretação:
--   • schema_supabase_migrations_exists / table_schema_migrations_exists:
--     se false, histórico INCONCLUSIVO — priorizar CONSULTA 02–04 e 10.
--   • Bloco 09-D: executar SOMENTE se table_schema_migrations_exists = true.
--     Erro 42P01 → anotar e pular.
-- NÃO usar schema_migrations como única fonte de verdade (política do projeto).
-- ============================================================================

-- 09-A
SELECT EXISTS (
  SELECT 1 FROM information_schema.schemata
  WHERE schema_name = 'supabase_migrations'
) AS schema_supabase_migrations_exists;

-- 09-B
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations'
    AND table_name = 'schema_migrations'
) AS table_schema_migrations_exists;

-- 09-C — colunas (seguro: retorna vazio se tabela não existir)
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'supabase_migrations'
  AND table_name = 'schema_migrations'
ORDER BY ordinal_position;

-- 09-D — OPCIONAL: descomentar apenas se 09-B = true
-- SELECT version
-- FROM supabase_migrations.schema_migrations
-- WHERE version ILIKE '%054%'
--    OR version ILIKE '%resolve_coach%'
--    OR version ILIKE '%012b%'
--    OR version ILIKE '%040%'
--    OR version ILIKE '%023%'
-- ORDER BY version;

-- 09-E — funções “âncora” no catálogo (proxy de pacotes aplicados; não substitui 02)
SELECT anchor_function,
       EXISTS (
         SELECT 1 FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.proname = anchor_function
       ) AS exists_in_catalog
FROM (
  VALUES
    ('get_user_company_links'),
    ('get_student_academy_access'),
    ('redeem_academy_activation_code'),
    ('get_ai_credential_status'),
    ('resolve_coach_context')
) AS t(anchor_function)
ORDER BY anchor_function;


-- ============================================================================
-- CONSULTA 10 — Compatibilidade final consolidada (somente catálogo)
-- Interpretação por linha:
--   • TABLE_MISSING — apply 054 possível, mas caminhos MT/legado/staff degradam.
--   • COLUMN_MISSING — NÃO aplicar 054 até alinhar schema (migration intermediária).
--   • OK — coluna presente (tipo não validado aqui; ver CONSULTA 03).
--   • FUNCTION_ALREADY_PRESENT — revisar se deploy duplicado ou função manual.
-- Pós-deploy esperado: resolve_coach_context exists + colunas OK.
-- ============================================================================
WITH expected_columns AS (
  SELECT *
  FROM (
    VALUES
      ('company_licenses'::text, 'user_id'::text),
      ('company_licenses', 'company_id'),
      ('company_licenses', 'status'),
      ('company_licenses', 'seat_role'),
      ('company_memberships', 'user_id'),
      ('company_memberships', 'company_id'),
      ('company_memberships', 'role'),
      ('company_memberships', 'status'),
      ('student_academy_links', 'student_user_id'),
      ('student_academy_links', 'academy_subscription_id'),
      ('student_academy_links', 'status'),
      ('academy_subscriptions', 'id'),
      ('academy_subscriptions', 'status')
  ) AS e(table_name, column_name)
),
catalog AS (
  SELECT table_name, column_name
  FROM information_schema.columns
  WHERE table_schema = 'public'
    AND table_name IN (
      SELECT DISTINCT table_name FROM expected_columns
    )
)
SELECT e.table_name,
       e.column_name,
       to_regclass('public.' || quote_ident(e.table_name)) IS NOT NULL AS table_exists,
       CASE
         WHEN to_regclass('public.' || quote_ident(e.table_name)) IS NULL THEN 'TABLE_MISSING'
         WHEN EXISTS (
           SELECT 1 FROM catalog c
           WHERE c.table_name = e.table_name AND c.column_name = e.column_name
         ) THEN 'OK'
         ELSE 'COLUMN_MISSING'
       END AS structural_status
FROM expected_columns e
ORDER BY e.table_name, e.column_name;

-- Resumo único (contagens)
WITH structural AS (
  SELECT *
  FROM (
    SELECT e.table_name,
           e.column_name,
           CASE
             WHEN to_regclass('public.' || quote_ident(e.table_name)) IS NULL THEN 'TABLE_MISSING'
             WHEN EXISTS (
               SELECT 1
               FROM information_schema.columns c
               WHERE c.table_schema = 'public'
                 AND c.table_name = e.table_name
                 AND c.column_name = e.column_name
             ) THEN 'OK'
             ELSE 'COLUMN_MISSING'
           END AS structural_status
    FROM (
      VALUES
        ('company_licenses', 'user_id'),
        ('company_licenses', 'company_id'),
        ('company_licenses', 'status'),
        ('company_licenses', 'seat_role'),
        ('company_memberships', 'user_id'),
        ('company_memberships', 'company_id'),
        ('company_memberships', 'role'),
        ('company_memberships', 'status'),
        ('student_academy_links', 'student_user_id'),
        ('student_academy_links', 'academy_subscription_id'),
        ('student_academy_links', 'status'),
        ('academy_subscriptions', 'id'),
        ('academy_subscriptions', 'status')
    ) AS e(table_name, column_name)
  ) x
)
SELECT structural_status,
       COUNT(*) AS item_count
FROM structural
GROUP BY structural_status
ORDER BY structural_status;

SELECT 'resolve_coach_context' AS objeto,
       EXISTS (
         SELECT 1 FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context'
       ) AS present_before_deploy,
       CASE
         WHEN EXISTS (
           SELECT 1 FROM pg_proc p
           JOIN pg_namespace n ON n.oid = p.pronamespace
           WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context'
         ) THEN 'FUNCTION_ALREADY_PRESENT'
         ELSE 'ABSENT_AS_EXPECTED_PRE_054'
       END AS deploy_readiness_hint;

-- seat_role ausente: 054 ainda aceita NULL — marcar como AVISO, não bloqueio, se demais OK
SELECT 'company_licenses.seat_role' AS check_item,
       CASE
         WHEN to_regclass('public.company_licenses') IS NULL THEN 'TABLE_MISSING'
         WHEN EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_schema = 'public'
             AND table_name = 'company_licenses'
             AND column_name = 'seat_role'
         ) THEN 'COLUMN_OK'
         ELSE 'COLUMN_MISSING_054_TOLERATES_NULL'
       END AS note_for_decision;


-- ============================================================================
-- FIM — Anotar resultados em:
--   docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md
--   (matriz de compatibilidade, seção “Resultado Hosted”.)
-- ============================================================================