-- ============================================================================
-- FitCoach.IA — FASE 024.10.2 — Coleta complementar Hosted (READ-ONLY)
-- PostgreSQL 17+ / Supabase SQL Editor
-- PROIBIDO: INSERT, UPDATE, DELETE, TRUNCATE, DDL, GRANT, REVOKE, CALL de RPCs
-- de negócio, set_config, ou qualquer comando mutável.
-- Não exportar códigos de convite, join_code, activation_code ou PII.
-- Evidência histórica B-04/B-05 (invites): reconfirmar com INV-B-04 / INV-B-05.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- [META-01] Contexto da sessão
-- Comprova: papel e versão PG para interpretar grants.
-- Interpretação: session_role postgres/supabase_admin é normal no painel.
-- ----------------------------------------------------------------------------
SELECT current_database() AS database_name,
       current_user AS session_role,
       version() AS server_version;


-- =============================================================================
-- G-TRG-01 — protect_users_billing_columns + triggers em users
-- =============================================================================

-- [G-TRG-01-A] Catálogo da função (0 linhas = função inexistente)
-- Comprova: existência, SD/INVOKER, proconfig (pode incluir search_path; não garante path efetivo herdado).
-- Repo esperado (se 022 aplicado): corpo com redeem_join, billing_changed.
-- ----------------------------------------------------------------------------
SELECT p.oid,
       p.oid::regprocedure::text AS regprocedure_sig,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config,
       pg_get_userbyid(p.proowner) AS owner_name
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';


-- [G-TRG-01-B] Corpo integral (pg_get_functiondef)
-- Comprova: texto canônico para comparar com 022_join_code_shared_adhesion.sql L582–701.
-- Interpretação: 0 linhas na [G-TRG-01-A] => não executar esperança de trigger billing.
-- ATENÇÃO: export pode ser grande; não colar em canais públicos.
-- ----------------------------------------------------------------------------
SELECT pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';


-- [G-TRG-01-C] Flags de colunas/padrões no corpo (indicadores ILIKE/regex)
-- Comprova: indícios para cruzar com repo 022 (não substitui leitura do corpo [G-TRG-01-B]).
-- LIMITAÇÃO: flags textuais NÃO provam comportamento completo, ordem de avaliação nem segurança.
-- Falso negativo possível (comentários, nomes alternativos). 0 linhas => função ausente.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       (pg_get_functiondef(p.oid) ILIKE '%redeem_join%') AS mentions_redeem_join,
       (pg_get_functiondef(p.oid) ~* 'billing_changed[\s\S]*academias_id') AS academias_id_inside_billing_changed,
       (pg_get_functiondef(p.oid) ILIKE '%academias_id%') AS mentions_academias_id,
       (pg_get_functiondef(p.oid) ILIKE '%academy_id%') AS mentions_academy_id,
       (pg_get_functiondef(p.oid) ILIKE '%gym_id%') AS mentions_gym_id,
       (pg_get_functiondef(p.oid) ILIKE '%gym_role%') AS mentions_gym_role,
       (pg_get_functiondef(p.oid) ILIKE '%tenant_role%') AS mentions_tenant_role,
       (pg_get_functiondef(p.oid) ILIKE '%subscription_status%') AS mentions_subscription_status,
       (pg_get_functiondef(p.oid) ILIKE '%plan_type%') AS mentions_plan_type,
       (pg_get_functiondef(p.oid) ILIKE '%saldo_voz_extra%') AS mentions_saldo_voz_extra,
       (pg_get_functiondef(p.oid) ILIKE '%uso_texto%') AS mentions_uso_texto,
       (pg_get_functiondef(p.oid) ILIKE '%modo_demo%') AS mentions_modo_demo,
       (pg_get_functiondef(p.oid) ILIKE '%app.trusted_billing_mutation%') AS mentions_trusted_billing_guc,
       (pg_get_functiondef(p.oid) ILIKE '%app.billing_trusted_uid%') AS mentions_billing_trusted_uid
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';


-- [G-TRG-01-D] Triggers em public.users (todos, não só billing)
-- Comprova: trg_protect_users_billing_columns e timing INSERT/UPDATE.
-- ----------------------------------------------------------------------------
SELECT tg.tgname AS trigger_name,
       pg_get_triggerdef(tg.oid, true) AS trigger_definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;


-- [G-TRG-01-E] Dependências trigger → função (pg_depend)
-- Comprova: triggers que dependem de protect_users_billing_columns (ref = função).
-- Escopo: classid = pg_trigger, refclassid = pg_proc apenas.
-- ----------------------------------------------------------------------------
SELECT n_tbl.nspname AS table_schema,
       c1.relname AS dependent_table,
       t.tgname AS trigger_name,
       p.proname AS function_name
FROM pg_depend d
JOIN pg_proc p
  ON p.oid = d.refobjid
 AND d.refclassid = 'pg_proc'::regclass
JOIN pg_namespace np ON np.oid = p.pronamespace
JOIN pg_trigger t
  ON t.oid = d.objid
 AND d.classid = 'pg_trigger'::regclass
JOIN pg_class c1 ON c1.oid = t.tgrelid
JOIN pg_namespace n_tbl ON n_tbl.oid = c1.relnamespace
WHERE np.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns'
  AND d.deptype IN ('n', 'a', 'i')
ORDER BY dependent_table, trigger_name;


-- =============================================================================
-- JOIN-REDEEM-01 — redeem_company_join_code
-- =============================================================================

-- [JOIN-REDEEM-01-A] Existência e todas as overloads
-- Comprova: quantas assinaturas existem (esperado: 1x text).
-- 0 linhas = RPC ausente (não confundir com falta de EXECUTE).
-- ----------------------------------------------------------------------------
SELECT p.oid,
       p.oid::regprocedure::text AS regprocedure_sig,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_function_arguments(p.oid) AS args_with_names,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config,
       pg_get_userbyid(p.proowner) AS owner_name
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'redeem_company_join_code'
ORDER BY p.oid;


-- [JOIN-REDEEM-01-B] Corpo integral
-- Comprova: versão 022 vs 023 (UPDATE gym_id/academy_id/tenant_role).
-- Repo 023: L171–184 set_config redeem_join + UPDATE users.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'redeem_company_join_code'
ORDER BY p.oid;


-- [JOIN-REDEEM-01-C] Flags de comportamento no corpo (indicadores ILIKE)
-- LIMITAÇÃO: menções textuais (ex.: gym_id em comentário) podem gerar falso positivo;
-- ausência de menção NÃO prova que o comportamento não existe. Use [JOIN-REDEEM-01-B] para decisão P0.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       (pg_get_functiondef(p.oid) ILIKE '%auth.uid()%') AS checks_auth_uid,
       (pg_get_functiondef(p.oid) ILIKE '%''redeem_join''%') AS sets_redeem_join_guc,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS uses_for_update,
       (pg_get_functiondef(p.oid) ILIKE '%company_licenses%') AS touches_company_licenses,
       (pg_get_functiondef(p.oid) ILIKE '%company_memberships%') AS touches_company_memberships,
       (pg_get_functiondef(p.oid) ILIKE '%join_code%') AS mentions_join_code,
       (pg_get_functiondef(p.oid) ILIKE '%count_company_student_licenses%'
        OR pg_get_functiondef(p.oid) ILIKE '%max_licenses%') AS mentions_seat_capacity,
       (pg_get_functiondef(p.oid) ILIKE '%academias_id%') AS updates_academias_id,
       (pg_get_functiondef(p.oid) ILIKE '%academy_id%') AS mentions_academy_id,
       (pg_get_functiondef(p.oid) ILIKE '%gym_id%') AS mentions_gym_id,
       (pg_get_functiondef(p.oid) ILIKE '%tenant_role%') AS mentions_tenant_role,
       (pg_get_functiondef(p.oid) ILIKE '%gym_role%') AS mentions_gym_role
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'redeem_company_join_code'
ORDER BY p.oid;


-- [JOIN-REDEEM-01-D] preview_company_join_code — existência + flags
-- Comprova: par preview/redeem da migration 022+.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config,
       length(pg_get_functiondef(p.oid)) AS def_length_chars
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'preview_company_join_code'
ORDER BY p.oid;


-- =============================================================================
-- G-EXEC-01 — RPCs: existência, SD, search_path, EXECUTE por papel
-- Não confundir com grants de TABELA (ver INV-B-05).
-- =============================================================================

-- [G-EXEC-01-A] Catálogo + has_function_privilege (distinto de routine_privileges vazio)
-- Comprova: função existe; authenticated pode executar?
-- Interpretação: 0 linhas para proname = inexistente; linha com can_execute false = existe sem grant.
-- ----------------------------------------------------------------------------
WITH rpc AS (
  SELECT unnest(ARRAY[
    'preview_academy_activation_code',
    'redeem_academy_activation_code',
    'preview_company_join_code',
    'redeem_company_join_code',
    'normalize_join_code',
    'link_staff_company_membership',
    'get_user_company_links',
    'get_platform_authorization_context',
    'user_has_active_student_license',
    'user_has_active_company_membership',
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'consume_b2c_voice_seconds',
    'consume_b2c_text_message',
    'reset_b2c_daily_counters_if_needed',
    'redeem_master_code',
    'validate_master_code',
    'activate_b2b_code',
    'validate_and_apply_coupon',
    'update_own_profile',
    'generate_company_join_code',
    'count_company_student_licenses'
  ]) AS proname
)
SELECT p.proname,
       p.oid::regprocedure::text AS sig,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config,
       pg_get_userbyid(p.proowner) AS owner_name,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role_execute,
       p.proacl::text AS acl_raw
FROM rpc r
JOIN pg_proc p ON p.proname = r.proname
JOIN pg_namespace n ON n.oid = p.pronamespace AND n.nspname = 'public'
ORDER BY p.proname, p.oid;


-- [G-EXEC-01-A2] RPCs esperadas: existe no catálogo? (inclui ausentes)
-- Comprova: overload_count só em public; nomes ausentes => overload_count = 0.
-- ----------------------------------------------------------------------------
WITH rpc AS (
  SELECT unnest(ARRAY[
    'preview_academy_activation_code',
    'redeem_academy_activation_code',
    'preview_company_join_code',
    'redeem_company_join_code',
    'link_staff_company_membership',
    'get_user_company_links',
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'consume_b2c_voice_seconds',
    'consume_b2c_text_message',
    'redeem_master_code',
    'validate_master_code'
  ]) AS proname
),
public_overloads AS (
  SELECT p.proname,
         COUNT(*)::int AS overload_count
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace AND n.nspname = 'public'
  GROUP BY p.proname
)
SELECT r.proname,
       COALESCE(po.overload_count, 0) AS overload_count,
       COALESCE(po.overload_count, 0) > 0 AS exists_in_catalog
FROM rpc r
LEFT JOIN public_overloads po ON po.proname = r.proname
ORDER BY r.proname;


-- [G-EXEC-01-B] Contagem de overloads (detecta 016+025 coexistindo)
-- Comprova: academy_consume_usage e link_staff sem duplicata perigosa.
-- ----------------------------------------------------------------------------
SELECT p.proname,
       COUNT(*)::int AS overload_count,
       string_agg(pg_get_function_identity_arguments(p.oid), ' | ' ORDER BY p.oid) AS all_identity_args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'link_staff_company_membership',
    'redeem_company_join_code'
  )
GROUP BY p.proname
ORDER BY p.proname;


-- [G-EXEC-01-C] EXECUTE em PUBLIC via information_schema (complementar)
-- Comprova: indício de grant em PUBLIC/anon; linhas aqui NÃO provam função inexistente
-- (cruzar com [G-EXEC-01-A] / has_function_privilege). Não substitui análise de segurança.
-- ----------------------------------------------------------------------------
SELECT routine_schema,
       routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND grantee IN ('PUBLIC', 'anon')
  AND routine_name IN (
    'validate_master_code',
    'redeem_master_code',
    'preview_academy_activation_code',
    'redeem_academy_activation_code',
    'redeem_company_join_code',
    'link_staff_company_membership'
  )
ORDER BY routine_name, grantee, privilege_type;


-- =============================================================================
-- E-04b — invites: estrutura, dependências, link_staff (sem revogar nada)
-- =============================================================================

-- [INV-B-04] RLS em invites (reconfirmação B-04)
-- Comprova: relrowsecurity / relforcerowsecurity.
-- ----------------------------------------------------------------------------
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname = 'invites';


-- [INV-B-05] Grants tabela invites (reconfirmação B-05)
-- Comprova: privilégios por grantee; is_grantable NO ≠ ausência de privilégio.
-- ----------------------------------------------------------------------------
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'invites'
ORDER BY grantee, privilege_type;


-- [E-04b-01] Existência e colunas (information_schema — não lê linhas)
-- Comprova: schema vs inviteService.ts / 025b.
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name = 'invites'
) AS invites_table_exists;


SELECT column_name, data_type, udt_name, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'invites'
ORDER BY ordinal_position;


-- [E-04b-02] Constraints em invites (PK, FK, CHECK, UNIQUE)
-- Comprova: invited_role student/personal; unicidade code.
-- ----------------------------------------------------------------------------
SELECT con.conname AS constraint_name,
       con.contype AS constraint_type,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'invites'
ORDER BY con.conname;


-- [E-04b-03] Políticas RLS (0 linhas + rls_enabled false = configuracao atual historica)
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


-- [E-04b-04] FKs que referenciam ou partem de invites
-- Comprova: origem (tc.table_name, kcu.column_name) e destino (ccu.*) — podem ser tabelas distintas.
-- kcu: colunas na tabela da FK; ccu: tabela/coluna referenciada (ex.: invites.academy_id → academies.id).
-- ----------------------------------------------------------------------------
SELECT tc.constraint_name,
       tc.table_name,
       kcu.column_name,
       ccu.table_name AS foreign_table_name,
       ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
 AND tc.table_name = kcu.table_name
LEFT JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name
 AND ccu.constraint_schema = tc.constraint_schema
WHERE tc.table_schema = 'public'
  AND tc.constraint_type = 'FOREIGN KEY'
  AND (tc.table_name = 'invites' OR ccu.table_name = 'invites')
ORDER BY tc.table_name, tc.constraint_name, kcu.ordinal_position;


-- [E-04b-05] Funções public que referenciam invites no corpo (varredura ILIKE)
-- Comprova: dependências prováveis antes de REVOKE/RLS (lista pode ser incompleta).
-- LIMITAÇÃO: não detecta invocação dinâmica; ILIKE '% invites %' pode ter falsos positivos.
-- Pode ser lenta em bases grandes; somente leitura de catálogo.
-- ----------------------------------------------------------------------------
SELECT p.proname,
       p.oid::regprocedure::text AS sig,
       p.prosecdef AS security_definer,
       (pg_get_functiondef(p.oid) ILIKE '%public.invites%'
        OR pg_get_functiondef(p.oid) ILIKE '% invites %') AS references_invites
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prokind = 'f'
  AND (
    pg_get_functiondef(p.oid) ILIKE '%public.invites%'
    OR pg_get_functiondef(p.oid) ILIKE '% invites %'
  )
ORDER BY p.proname, p.oid;


-- [E-04b-06] Triggers em invites (se houver)
-- ----------------------------------------------------------------------------
SELECT tg.tgname,
       pg_get_triggerdef(tg.oid, true) AS trigger_definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'invites'
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;


-- [E-04b-07] Views que mencionam invites (definição)
-- ----------------------------------------------------------------------------
SELECT c.relname AS view_name,
       pg_get_viewdef(c.oid, true) AS view_definition
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('v', 'm')
  AND pg_get_viewdef(c.oid, true) ILIKE '%invites%'
ORDER BY c.relname;


-- [E-04b-08] link_staff_company_membership — metadados + flags no corpo
-- Comprova: 2-arg vs 3-arg; p_invite_code; uso FOR UPDATE invites.
-- proconfig: configurações da função (ex.: search_path); não prova path efetivo da sessão.
-- Flags ILIKE: indicadores, não prova completa de segurança ou lógica.
-- Repo 025b: obrigatório p_invite_code.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_function_arguments(p.oid) AS args_with_names,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       pg_get_userbyid(p.proowner) AS owner_name,
       (pg_get_functiondef(p.oid) ILIKE '%p_invite_code%') AS has_invite_code_param,
       (pg_get_functiondef(p.oid) ILIKE '%public.invites%') AS references_invites_table,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS uses_for_update,
       (pg_get_functiondef(p.oid) ILIKE '%auth.uid()%') AS checks_auth_uid
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'link_staff_company_membership'
ORDER BY p.oid;


-- [E-04b-09] link_staff — definição integral (opcional, corpo completo)
-- ----------------------------------------------------------------------------
SELECT pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'link_staff_company_membership'
ORDER BY p.oid;


-- =============================================================================
-- D-01 / D-02 / D-CAT — migrations 022–025b vs catálogo real
-- =============================================================================

-- [D-CAT-01] Inventário de tabelas esperadas (não falha se ausente)
-- Comprova: apply parcial; comparar com repo 022–025b.
-- Repo: companies.join_code, company_memberships, company_monthly_usage, join_code_*.
-- ----------------------------------------------------------------------------
SELECT t.table_name,
       EXISTS (
         SELECT 1 FROM pg_class c
         JOIN pg_namespace n ON n.oid = c.relnamespace
         WHERE n.nspname = 'public'
           AND c.relname = t.table_name
           AND c.relkind IN ('r', 'p')
       ) AS exists_flag
FROM (VALUES
  ('companies'),
  ('company_licenses'),
  ('company_memberships'),
  ('company_monthly_usage'),
  ('join_code_events'),
  ('join_code_attempts'),
  ('invites'),
  ('invite_usages'),
  ('student_academy_links'),
  ('users')
) AS t(table_name)
ORDER BY t.table_name;


-- [D-CAT-02] Colunas esperadas (checklist repo) — somente metadados
-- Comprova: join_code, seat_role, uso_* mensal.
-- ----------------------------------------------------------------------------
WITH expected AS (
  SELECT * FROM (VALUES
    ('companies', 'join_code'),
    ('companies', 'join_code_version'),
    ('companies', 'join_code_revoked_at'),
    ('company_licenses', 'seat_role'),
    ('company_monthly_usage', 'user_id'),
    ('company_monthly_usage', 'company_id'),
    ('company_monthly_usage', 'periodo_mes'),
    ('company_monthly_usage', 'uso_texto'),
    ('company_monthly_usage', 'uso_imagem'),
    ('company_monthly_usage', 'uso_voz_minutos'),
    ('users', 'academias_id'),
    ('users', 'gym_id'),
    ('users', 'academy_id'),
    ('users', 'tenant_role')
  ) AS v(table_name, column_name)
)
SELECT e.table_name,
       e.column_name,
       EXISTS (
         SELECT 1 FROM information_schema.columns c
         WHERE c.table_schema = 'public'
           AND c.table_name = e.table_name
           AND c.column_name = e.column_name
       ) AS present
FROM expected e
ORDER BY e.table_name, e.column_name;


-- [D-01] Constraints company_monthly_usage (vazio se tabela ausente)
-- Repo 025: uq_company_monthly_usage UNIQUE (user_id, company_id, periodo_mes).
-- ----------------------------------------------------------------------------
SELECT con.conname AS constraint_name,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'company_monthly_usage'
ORDER BY con.conname;


-- [D-02] academy_consume_usage — overloads + corpo completo + flags 025b
-- Repo 025b: company_monthly_usage, FOR UPDATE, saldo_voz_extra.
-- proconfig: configurações gravadas na função; search_path efetivo pode diferir.
-- Flags ILIKE: indícios apenas — confirmar comportamento em [D-02] function_definition.
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       p.prosecdef AS security_definer,
       p.proconfig AS search_path_config,
       (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS mentions_company_id,
       (pg_get_functiondef(p.oid) ILIKE '%company_monthly_usage%') AS uses_company_monthly_usage,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS uses_for_update,
       (pg_get_functiondef(p.oid) ILIKE '%saldo_voz_extra%') AS uses_saldo_voz_extra,
       (pg_get_functiondef(p.oid) ILIKE '%usage_consume%')
        OR (pg_get_functiondef(p.oid) ILIKE '%trusted_billing_mutation%') AS sets_usage_consume_guc
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'academy_consume_usage'
ORDER BY p.oid;


SELECT p.oid::regprocedure::text AS sig,
       pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'academy_consume_usage'
ORDER BY p.oid;


-- [D-02b] verificar_limite_antes_uso — overloads
-- ----------------------------------------------------------------------------
SELECT p.oid::regprocedure::text AS sig,
       p.prosecdef AS security_definer,
       (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS mentions_company_id
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'verificar_limite_antes_uso'
ORDER BY p.oid;


-- [D-03] RPC 013 / stub 024 no corpo
-- Comprova: deprecated_use_join_code presente.
-- ----------------------------------------------------------------------------
SELECT p.proname,
       p.oid::regprocedure::text AS sig,
       (pg_get_functiondef(p.oid) ILIKE '%deprecated_use_join_code%') AS is_likely_024_stub,
       length(pg_get_functiondef(p.oid)) AS def_length_chars
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_academy_activation_code',
    'redeem_academy_activation_code'
  )
ORDER BY p.proname, p.oid;


-- =============================================================================
-- H-MIG — Histórico de migrations (complementar; não prova objetos corretos)
-- =============================================================================

-- [H-MIG-01] Schema supabase_migrations existe?
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.schemata WHERE schema_name = 'supabase_migrations'
) AS schema_supabase_migrations_exists;


-- [H-MIG-02] Tabela schema_migrations existe?
-- ----------------------------------------------------------------------------
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations' AND table_name = 'schema_migrations'
) AS table_schema_migrations_exists;


-- [H-MIG-03] Colunas schema_migrations (somente se H-MIG-02 = true)
-- Interpretação: se false, histórico INCONCLUSIVO — confiar em D-CAT + G-EXEC.
-- ----------------------------------------------------------------------------
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'supabase_migrations'
  AND table_name = 'schema_migrations'
ORDER BY ordinal_position;


-- [H-MIG-04] Versões com menção 022–025b (executar SOMENTE se H-MIG-02 = true)
-- Se erro relation does not exist: ignorar e marcar histórico inconclusivo.
-- ----------------------------------------------------------------------------
-- SELECT version
-- FROM supabase_migrations.schema_migrations
-- WHERE version ILIKE '%022%'
--    OR version ILIKE '%023%'
--    OR version ILIKE '%024%'
--    OR version ILIKE '%025%'
--    OR version ILIKE '%join_code%'
--    OR version ILIKE '%multi_tenant%'
--    OR version ILIKE '%remediation%'
-- ORDER BY version;


-- =============================================================================
-- G-USR-01 — Grants users (proteção academias_id / UPDATE cliente)
-- =============================================================================

-- [G-USR-01] Privilégios de tabela em users e tenants
-- Comprova: authenticated com UPDATE em users (R2 auditoria).
-- ----------------------------------------------------------------------------
SELECT table_name, grantee, privilege_type, is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN ('users', 'companies', 'company_memberships', 'company_licenses')
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY table_name, grantee, privilege_type;


-- =============================================================================
-- FIM — Devolver resultados por ID ao Cursor (sem PII).
-- Ordem sugerida: ver docs/audits/FASE_024_10_2_PREPARACAO_COLETA_HOSTED.md
-- ============================================================================