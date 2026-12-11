-- ============================================================================
-- READ-ONLY: não executar comandos de alteração de estrutura ou dados.
-- FitCoach.IA — FASE 024.9 — Inventário Hosted (PostgreSQL 17+)
-- Executar no SQL Editor do Supabase como proprietário do projeto.
-- Proibido neste arquivo: INSERT, UPDATE, DELETE, DDL, GRANT, REVOKE, RPCs mutáveis.
-- Não copiar resultados que contenham connection strings ou secrets do painel.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- [META-01] Contexto da sessão (somente metadados)
-- Devolver: database_name, current_user, server_version
-- ----------------------------------------------------------------------------
SELECT current_database() AS database_name,
       current_user AS session_role,
       version() AS server_version;


-- =============================================================================
-- BLOCO A — Schema e tabelas (inventário)
-- =============================================================================

-- [A-01] Existência das tabelas alvo (public)
-- Devolver: table_name, exists_flag
-- ----------------------------------------------------------------------------
SELECT t.table_name,
       CASE WHEN c.oid IS NOT NULL THEN true ELSE false END AS exists_flag
FROM (VALUES
  ('companies'),
  ('company_licenses'),
  ('company_memberships'),
  ('student_academy_links'),
  ('invites'),
  ('company_monthly_usage'),
  ('join_code_events'),
  ('join_code_attempts'),
  ('users'),
  ('academy_subscriptions'),
  ('coupons'),
  ('invite_usages'),
  ('user_coupon_links')
) AS t(table_name)
LEFT JOIN pg_class c
  ON c.relname = t.table_name
 AND c.relnamespace = 'public'::regnamespace
 AND c.relkind = 'r'
ORDER BY t.table_name;


-- [A-02] Colunas: catálogo completo das tabelas existentes (sem dados de linhas)
-- Devolver: table_name, column_name, data_type, udt_name, is_nullable, column_default
-- ----------------------------------------------------------------------------
SELECT c.table_name,
       c.column_name,
       c.data_type,
       c.udt_name,
       c.is_nullable,
       c.column_default
FROM information_schema.columns c
WHERE c.table_schema = 'public'
  AND c.table_name IN (
    'companies', 'company_licenses', 'company_memberships',
    'student_academy_links', 'invites', 'company_monthly_usage',
    'join_code_events', 'join_code_attempts', 'users',
    'academy_subscriptions', 'coupons', 'invite_usages', 'user_coupon_links'
  )
ORDER BY c.table_name, c.ordinal_position;


-- [A-03] Colunas obrigatórias — checklist 025b / join_code / app (presença sim/não)
-- Repositório espera (entre outras): companies.join_code; company_licenses.seat_role;
-- company_monthly_usage (user_id, company_id, periodo_mes, uso_*); invites (code, status, expires_at, academy_id, invited_role).
-- Devolver: expected_column, table_name, present
-- ----------------------------------------------------------------------------
WITH expected AS (
  SELECT * FROM (VALUES
    ('companies', 'join_code'),
    ('companies', 'join_code_version'),
    ('companies', 'join_code_revoked_at'),
    ('companies', 'owner_id'),
    ('companies', 'limite_texto'),
    ('companies', 'limite_imagem'),
    ('companies', 'limite_voz'),
    ('company_licenses', 'company_id'),
    ('company_licenses', 'user_id'),
    ('company_licenses', 'status'),
    ('company_licenses', 'seat_role'),
    ('company_memberships', 'company_id'),
    ('company_memberships', 'user_id'),
    ('company_memberships', 'role'),
    ('company_memberships', 'status'),
    ('company_memberships', 'consumes_seat'),
    ('company_monthly_usage', 'user_id'),
    ('company_monthly_usage', 'company_id'),
    ('company_monthly_usage', 'periodo_mes'),
    ('company_monthly_usage', 'uso_texto'),
    ('company_monthly_usage', 'uso_imagem'),
    ('company_monthly_usage', 'uso_voz_minutos'),
    ('invites', 'id'),
    ('invites', 'academy_id'),
    ('invites', 'code'),
    ('invites', 'invited_role'),
    ('invites', 'status'),
    ('invites', 'expires_at'),
    ('invites', 'created_by_user_id'),
    ('users', 'saldo_voz_extra'),
    ('users', 'gym_id'),
    ('users', 'gym_role'),
    ('users', 'academy_id'),
    ('users', 'academias_id')
  ) AS v(table_name, column_name)
)
SELECT e.table_name,
       e.column_name,
       EXISTS (
         SELECT 1
         FROM information_schema.columns c
         WHERE c.table_schema = 'public'
           AND c.table_name = e.table_name
           AND c.column_name = e.column_name
       ) AS present
FROM expected e
ORDER BY e.table_name, e.column_name;


-- [A-04] Constraints (PK, UNIQUE, CHECK, FK) — sem valores de dados
-- Devolver: table_name, constraint_name, constraint_type
-- ----------------------------------------------------------------------------
SELECT tc.table_name,
       tc.constraint_name,
       tc.constraint_type
FROM information_schema.table_constraints tc
WHERE tc.table_schema = 'public'
  AND tc.table_name IN (
    'companies', 'company_licenses', 'company_memberships',
    'student_academy_links', 'invites', 'company_monthly_usage',
    'join_code_events', 'join_code_attempts', 'users',
    'academy_subscriptions', 'coupons', 'invite_usages', 'user_coupon_links'
  )
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;


-- [A-05] Detalhe UNIQUE / FK (colunas envolvidas)
-- Devolver: table_name, constraint_name, column_name, foreign_table
-- ----------------------------------------------------------------------------
SELECT tc.table_name,
       tc.constraint_name,
       kcu.column_name,
       ccu.table_name AS foreign_table_name,
       ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
LEFT JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name
 AND ccu.table_schema = tc.table_schema
WHERE tc.table_schema = 'public'
  AND tc.constraint_type IN ('PRIMARY KEY', 'UNIQUE', 'FOREIGN KEY')
  AND tc.table_name IN (
    'company_licenses', 'company_memberships', 'invites',
    'company_monthly_usage', 'join_code_events', 'join_code_attempts'
  )
ORDER BY tc.table_name, tc.constraint_name, kcu.ordinal_position;


-- [A-06] Índices (definição, sem scan de dados)
-- Devolver: tablename, indexname, indexdef
-- ----------------------------------------------------------------------------
SELECT tablename,
       indexname,
       indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN (
    'companies', 'company_licenses', 'company_memberships',
    'invites', 'company_monthly_usage', 'join_code_attempts'
  )
ORDER BY tablename, indexname;


-- [A-07] Triggers por tabela
-- Devolver: table_name, trigger_name, action_timing, event_manipulation
-- ----------------------------------------------------------------------------
SELECT event_object_table AS table_name,
       trigger_name,
       action_timing,
       string_agg(event_manipulation, ', ' ORDER BY event_manipulation) AS events
FROM information_schema.triggers
WHERE trigger_schema = 'public'
  AND event_object_table IN (
    'users', 'companies', 'company_licenses', 'company_memberships'
  )
GROUP BY event_object_table, trigger_name, action_timing
ORDER BY table_name, trigger_name;


-- [A-08] RLS habilitada (relrowsecurity)
-- Devolver: table_name, rls_enabled, rls_forced
-- ----------------------------------------------------------------------------
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
    'companies', 'company_licenses', 'company_memberships',
    'student_academy_links', 'invites', 'company_monthly_usage',
    'users', 'coupons', 'user_coupon_links', 'invite_usages'
  )
ORDER BY c.relname;


-- =============================================================================
-- BLOCO B — Tabela invites (prioritário)
-- =============================================================================

-- [B-01] invites: existência e contagem agregada por status (sem códigos)
-- Devolver: status, row_count  (se tabela inexistente → erro 42P01 documentar)
-- ----------------------------------------------------------------------------
SELECT status,
       COUNT(*)::bigint AS row_count
FROM public.invites
GROUP BY status
ORDER BY status;

-- Se B-01 falhar com "relation invites does not exist", registrar: tabela ausente.


-- [B-02] invites: colunas usadas por inviteService + RPC 025b
-- Devolver: subset column metadata (repetição focada)
-- ----------------------------------------------------------------------------
SELECT column_name,
       data_type,
       is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'invites'
  AND column_name IN (
    'id', 'academy_id', 'code', 'invited_role', 'status',
    'expires_at', 'created_by_user_id', 'created_at', 'updated_at'
  )
ORDER BY column_name;


-- [B-03] invites: CHECK constraints e UNIQUE em code (metadados)
-- Devolver: conname, pg_get_constraintdef
-- ----------------------------------------------------------------------------
SELECT con.conname AS constraint_name,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'invites'
  AND con.contype IN ('c', 'u', 'p', 'f')
ORDER BY con.conname;


-- [B-04] invites: políticas RLS
-- Devolver: policyname, cmd, qual, with_check (textos de policy — sem dados de linhas)
-- ----------------------------------------------------------------------------
SELECT pol.policyname,
       pol.cmd,
       pol.roles::text AS roles,
       pol.qual::text AS using_expression,
       pol.with_check::text AS with_check_expression
FROM pg_policies pol
WHERE pol.schemaname = 'public'
  AND pol.tablename = 'invites'
ORDER BY pol.policyname;


-- [B-05] invites: grants de tabela
-- Devolver: grantee, privilege_type, is_grantable
-- ----------------------------------------------------------------------------
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'invites'
ORDER BY grantee, privilege_type;


-- =============================================================================
-- BLOCO C — RPC 013 / migration 024
-- =============================================================================

-- [C-01] Funções de ativação academia (todas as assinaturas)
-- Devolver: proname, identity_args, prosecdef, proconfig
-- ----------------------------------------------------------------------------
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_academy_activation_code',
    'redeem_academy_activation_code'
  )
ORDER BY p.proname, identity_args;


-- [C-02] Indício de stub migration 024 (texto da definição contém deprecated_use_join_code)
-- Não executa a RPC; só lê catálogo.
-- Devolver: proname, args, is_likely_024_stub
-- ----------------------------------------------------------------------------
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       (pg_get_functiondef(p.oid) ILIKE '%deprecated_use_join_code%') AS is_likely_024_stub
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_academy_activation_code',
    'redeem_academy_activation_code'
  )
ORDER BY p.proname, identity_args;


-- [C-03] EXECUTE grants — RPC 013/024
-- Devolver: routine_name, grantee, privilege_type
-- ----------------------------------------------------------------------------
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'preview_academy_activation_code',
    'redeem_academy_activation_code'
  )
ORDER BY routine_name, grantee, privilege_type;


-- [C-04] Join code substituto (022+) — funções de adesão aluno
-- Devolver: proname, identity_args, security_definer
-- ----------------------------------------------------------------------------
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_company_join_code',
    'preview_company_join_code',
    'normalize_join_code',
    'get_user_company_links'
  )
ORDER BY p.proname, identity_args;


-- =============================================================================
-- BLOCO D — migration 025
-- =============================================================================

-- [D-01] Tabela company_monthly_usage — constraints nomeadas esperadas no repo
-- Esperado local: uq_company_monthly_usage UNIQUE (user_id, company_id, periodo_mes)
-- Devolver: constraint_name, definition
-- ----------------------------------------------------------------------------
SELECT con.conname AS constraint_name,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'company_monthly_usage';


-- [D-02] Todas as assinaturas de academy_consume_usage
-- Repo 025/025b: (p_tipo_uso text, p_quantidade integer, p_company_id uuid default null)
-- Repo 016 legado: (text, integer) — não deve coexistir após 025 apply
-- Devolver: identity_args, security_definer, proconfig
-- ----------------------------------------------------------------------------
SELECT pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS mentions_company_id,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS mentions_for_update
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'academy_consume_usage'
ORDER BY identity_args;


-- [D-03] Todas as assinaturas de verificar_limite_antes_uso
-- Repo 025: (p_user_id uuid, p_tipo_uso text, p_quantidade int, p_company_id uuid default null)
-- Devolver: identity_args, security_definer
-- ----------------------------------------------------------------------------
SELECT pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS mentions_company_id
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'verificar_limite_antes_uso'
ORDER BY identity_args;


-- [D-04] Helpers 025 — licença aluno e links
-- Devolver: proname, identity_args
-- ----------------------------------------------------------------------------
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'user_has_active_student_license',
    'user_has_active_company_membership',
    'get_platform_authorization_context'
  )
ORDER BY p.proname, identity_args;


-- [D-05] Grants EXECUTE — consumo e limite
-- Devolver: routine_name, grantee, privilege_type
-- ----------------------------------------------------------------------------
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'user_has_active_student_license'
  )
ORDER BY routine_name, grantee;


-- =============================================================================
-- BLOCO E — migration 025b
-- Arquivo local: supabase/migrations/025b_remediation_multiacademy_security.sql
-- =============================================================================

-- [E-01] link_staff_company_membership — todas as assinaturas
-- Repo 025 (pré-025b): (uuid, text) — vulnerável se ainda existir
-- Repo 025b: (uuid, text, text) com p_invite_code
-- Devolver: identity_args, security_definer, invite_code_param
-- ----------------------------------------------------------------------------
SELECT pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       (pg_get_functiondef(p.oid) ILIKE '%p_invite_code%') AS mentions_invite_code,
       (pg_get_functiondef(p.oid) ILIKE '%public.invites%') AS references_invites_table
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'link_staff_company_membership'
ORDER BY identity_args;


-- [E-02] academy_consume_usage — indícios 025b (FOR UPDATE, saldo_voz_extra)
-- Devolver: identity_args, has_for_update, has_saldo_voz_extra
-- ----------------------------------------------------------------------------
SELECT pg_get_function_identity_arguments(p.oid) AS identity_args,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS has_for_update,
       (pg_get_functiondef(p.oid) ILIKE '%saldo_voz_extra%') AS has_saldo_voz_extra,
       (pg_get_functiondef(p.oid) ILIKE '%company_monthly_usage%') AS uses_company_monthly_usage
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'academy_consume_usage'
ORDER BY identity_args;


-- [E-03] EXECUTE grants — link_staff
-- Repo espera: authenticated sim; anon/public não
-- Devolver: grantee, privilege_type
-- ----------------------------------------------------------------------------
SELECT grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'link_staff_company_membership'
ORDER BY grantee, privilege_type;


-- [E-04] Compatibilidade apply 025b — convite bloqueado sem tabela
-- Devolver: invites_table_exists, link_staff_3arg_exists, link_staff_2arg_exists
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name = 'invites'
) AS invites_table_exists,
EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'link_staff_company_membership'
    AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_role text, p_invite_code text'
) AS link_staff_3arg_exists,
EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'link_staff_company_membership'
    AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_role text'
) AS link_staff_2arg_exists;


-- =============================================================================
-- BLOCO F — RLS e isolamento multiacademia
-- =============================================================================

-- [F-01] Todas as policies das tabelas críticas
-- Devolver: tablename, policyname, cmd, roles, using_expression
-- Procurar manualmente menções a gym_id, academy_id, academias_id
-- ----------------------------------------------------------------------------
SELECT schemaname,
       tablename,
       policyname,
       cmd,
       roles::text AS roles,
       qual::text AS using_expression,
       with_check::text AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'companies', 'company_licenses', 'company_memberships',
    'student_academy_links', 'users', 'invites', 'invite_usages',
    'company_monthly_usage'
  )
ORDER BY tablename, policyname;


-- [F-02] Policies que referenciam gym_id (heurística em expressão)
-- Devolver: tablename, policyname, cmd
-- ----------------------------------------------------------------------------
SELECT tablename,
       policyname,
       cmd
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('company_licenses', 'companies', 'invite_usages', 'users')
  AND (
    qual::text ILIKE '%gym_id%'
    OR with_check::text ILIKE '%gym_id%'
  )
ORDER BY tablename, policyname;


-- [F-03] company_memberships — policies (repo 022: RLS on, pode não haver policy)
-- Devolver: policy_count
-- ----------------------------------------------------------------------------
SELECT COUNT(*)::int AS policy_count
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'company_memberships';


-- =============================================================================
-- BLOCO G — Grants e permissões
-- =============================================================================

-- [G-01] Privilégios de tabela — multi-tenant core
-- Devolver: table_name, grantee, privilege_type
-- ----------------------------------------------------------------------------
SELECT table_name,
       grantee,
       privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN (
    'company_licenses', 'company_memberships', 'company_monthly_usage',
    'invites', 'companies'
  )
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY table_name, grantee, privilege_type;


-- [G-02] Funções SECURITY DEFINER — pacote 024.9 (amostra crítica)
-- Devolver: proname, args, security_definer, search_path_config
-- ----------------------------------------------------------------------------
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'link_staff_company_membership',
    'academy_consume_usage',
    'redeem_company_join_code',
    'redeem_academy_activation_code',
    'get_user_company_links'
  )
  AND p.prosecdef = true
ORDER BY p.proname, identity_args;


-- [G-03] EXECUTE em PUBLIC / anon — funções sensíveis (deve estar vazio ou mínimo)
-- Devolver: routine_name, grantee
-- ----------------------------------------------------------------------------
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND grantee IN ('PUBLIC', 'anon')
  AND routine_name IN (
    'link_staff_company_membership',
    'academy_consume_usage',
    'redeem_academy_activation_code',
    'redeem_company_join_code',
    'preview_academy_activation_code'
  )
ORDER BY routine_name, grantee;


-- =============================================================================
-- BLOCO H — Histórico de migrations (complementar)
-- =============================================================================

-- [H-01] Schema supabase_migrations existe?
-- Devolver: schema_exists
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.schemata
  WHERE schema_name = 'supabase_migrations'
) AS schema_supabase_migrations_exists;


-- [H-02] Tabela schema_migrations existe? (executar só se H-01 = true)
-- Devolver: table_exists
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations'
    AND table_name = 'schema_migrations'
) AS table_schema_migrations_exists;


-- [H-03] Colunas de schema_migrations (executar só se H-02 = true)
-- Devolver: column_name, data_type
-- ----------------------------------------------------------------------------
SELECT column_name,
       data_type
FROM information_schema.columns
WHERE table_schema = 'supabase_migrations'
  AND table_name = 'schema_migrations'
ORDER BY ordinal_position;


-- [H-04] Buscar registros cujo version/name mencione 024, 025 ou 025b
-- Executar adaptando conforme colunas existentes (version e/ou name).
-- Não colar conteúdo de statements se contiver PII.
-- Devolver: colunas disponíveis + linhas filtradas (somente identificadores)
-- ----------------------------------------------------------------------------
-- Variante A (coluna version):
SELECT version
FROM supabase_migrations.schema_migrations
WHERE version ILIKE '%024%'
   OR version ILIKE '%025%'
   OR version ILIKE '%025b%'
   OR version ILIKE '%deprecate_rpc_013%'
   OR version ILIKE '%multi_tenant%'
   OR version ILIKE '%remediation_multiacademy%'
ORDER BY version;

-- Variante B (coluna name) — usar se version não existir:
-- SELECT name FROM supabase_migrations.schema_migrations
-- WHERE name ILIKE '%024%' OR name ILIKE '%025%' OR name ILIKE '%025b%'
-- ORDER BY name;

-- Se H-01 ou H-02 = false: classificar histórico como INCONCLUSIVO (aplicação manual provável).


-- =============================================================================
-- FIM — Devolver ao Cursor: resultados por ID ([A-01] … [H-04])
-- Anexar exports CSV/JSON sem códigos de convite, join_code, activation_code ou e-mails.
-- ============================================================================