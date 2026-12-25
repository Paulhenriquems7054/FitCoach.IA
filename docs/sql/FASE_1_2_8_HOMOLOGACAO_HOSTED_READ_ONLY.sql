-- ============================================================================
-- FITCOACH.IA — FASE 1.2.8 — Pacote SQL READ-ONLY (homologação Hosted)
-- Project ref: dbugchiwqwnrnnnsszel
-- Data documental: 2026-12-23
--
-- REGRAS (obrigatórias):
--   • Somente SELECT / leitura de catálogo PostgreSQL e metadados.
--   • Sem DDL/DML. Sem GRANT/REVOKE. Sem SET ROLE. Sem set_config.
--   • Não executar RPCs de negócio (prepare_student_ai_byok_profile, etc.).
--   • Executar blocos H1–H8 individualmente no SQL Editor (postgres / read-only).
--   • Resultados anexar ao runbook FASE_1_2_8_RUNBOOK_HOMOLOGACAO_HOSTED.md
--
-- LIMITAÇÕES:
--   • Catálogo pode divergir do repositório local (053/060/061).
--   • pg_get_functiondef pode falhar em alguns objetos (permissão); registrar erro.
--   • Presença textual de um "kind" no corpo ≠ compatibilidade funcional (H3).
--   • GRANT (H7) + policy (H6) + trigger (H1/H2) = leitura conjunta para risco.
-- ============================================================================

-- ############################################################################
-- H1 — Definição atual de public.protect_users_billing_columns()
-- ############################################################################

-- H1-A — Existência, metadados (função convencional prokind = 'f'; trigger 0 args)
SELECT
  n.nspname AS function_schema,
  p.proname AS function_name,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_function_result(p.oid) AS result_type,
  l.lanname AS language,
  p.prosecdef AS security_definer,
  r.rolname AS owner,
  p.provolatile AS volatility_code,
  p.proconfig AS config_search_path_and_options,
  p.prokind AS prokind,
  CASE
    WHEN p.oid IS NULL THEN 'AUSENTE_NO_CATALOGO'
    ELSE 'PRESENTE'
  END AS existence_status
FROM pg_namespace n
LEFT JOIN pg_proc p
  ON p.pronamespace = n.oid
 AND p.proname = 'protect_users_billing_columns'
 AND p.pronargs = 0
 AND p.prokind = 'f'
LEFT JOIN pg_roles r ON r.oid = p.proowner
LEFT JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public';

-- H1-B — information_schema.routine_privileges (inventário nominal)
-- Não substitui avaliação por assinatura (pg_proc.oid) nem privilégio efetivo (H8-C / H8-E).
SELECT
  rp.routine_schema,
  rp.routine_name,
  rp.grantee,
  rp.privilege_type,
  rp.is_grantable
FROM information_schema.routine_privileges rp
WHERE rp.routine_schema = 'public'
  AND rp.routine_name = 'protect_users_billing_columns'
ORDER BY rp.grantee, rp.privilege_type;

-- H1-C — Definição integral (mensagem explícita se ausente)
SELECT
  CASE
    WHEN p.oid IS NULL THEN
      'FUNCAO_AUSENTE: public.protect_users_billing_columns() — verificar migrations / Onda 2 (053).'
    ELSE pg_get_functiondef(p.oid)
  END AS protect_users_billing_columns_definition
FROM pg_namespace n
LEFT JOIN pg_proc p
  ON p.pronamespace = n.oid
 AND p.proname = 'protect_users_billing_columns'
 AND p.pronargs = 0
 AND p.prokind = 'f'
WHERE n.nspname = 'public';

-- H1-D — Heurística textual no corpo (uma única extração pg_get_functiondef quando presente)
SELECT
  CASE WHEN p.oid IS NULL THEN NULL ELSE strpos(bd.function_def, 'profile_billing_cols') > 0 END
    AS mentions_profile_billing_cols,
  CASE WHEN p.oid IS NULL THEN NULL ELSE strpos(bd.function_def, 'protected_cols') > 0 END
    AS mentions_protected_cols,
  CASE WHEN p.oid IS NULL THEN NULL ELSE strpos(bd.function_def, 'profile_update') > 0 END
    AS mentions_profile_update,
  CASE WHEN p.oid IS NULL THEN NULL ELSE strpos(bd.function_def, 'RETURN NEW') > 0 END
    AS mentions_return_new,
  CASE WHEN p.oid IS NULL THEN NULL ELSE strpos(bd.function_def, 'service_role') > 0 END
    AS mentions_service_role_bypass
FROM pg_namespace n
LEFT JOIN pg_proc p
  ON p.pronamespace = n.oid
 AND p.proname = 'protect_users_billing_columns'
 AND p.pronargs = 0
 AND p.prokind = 'f'
LEFT JOIN LATERAL (
  SELECT pg_get_functiondef(p.oid) AS function_def
) AS bd ON p.oid IS NOT NULL
WHERE n.nspname = 'public';


-- ############################################################################
-- H2 — Triggers em public.users
-- ############################################################################

-- H2-A — Pré-requisito: tabela public.users
SELECT
  to_regclass('public.users') IS NOT NULL AS public_users_exists;

-- H2-B — Triggers de usuário (não internos) em public.users
SELECT
  n.nspname AS table_schema,
  c.relname AS table_name,
  t.tgname AS trigger_name,
  CASE t.tgenabled
    WHEN 'O' THEN 'ENABLED_ORIGIN'
    WHEN 'D' THEN 'DISABLED'
    WHEN 'R' THEN 'ENABLED_REPLICA'
    WHEN 'A' THEN 'ENABLED_ALWAYS'
    ELSE t.tgenabled::text
  END AS enabled_state,
  NOT t.tgisinternal AS is_user_trigger,
  pg_get_triggerdef(t.oid, true) AS trigger_definition
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND NOT t.tgisinternal
ORDER BY t.tgname;

-- H2-C — Foco: trg_protect_users_billing_columns (estado em pg_trigger.tgenabled)
-- Existência no catálogo não prova funcionamento em runtime.
SELECT
  expected.trigger_name_expected,
  CASE
    WHEN bt.trigger_oid IS NULL THEN 'AUSENTE'
    WHEN bt.tgenabled_raw = 'D' THEN 'PRESENTE_DESABILITADO'
    WHEN bt.tgenabled_raw = 'O' THEN 'PRESENTE_HABILITADO_ORIGIN'
    WHEN bt.tgenabled_raw = 'R' THEN 'PRESENTE_HABILITADO_REPLICA'
    WHEN bt.tgenabled_raw = 'A' THEN 'PRESENTE_HABILITADO_ALWAYS'
    ELSE 'PRESENTE_ESTADO_NAO_MAPEADO'
  END AS trg_protect_users_billing_columns_catalog_status,
  bt.tgenabled_raw,
  bt.trigger_definition
FROM (
  SELECT 'trg_protect_users_billing_columns'::text AS trigger_name_expected
) AS expected
LEFT JOIN LATERAL (
  SELECT
    t.oid AS trigger_oid,
    t.tgenabled::text AS tgenabled_raw,
    pg_get_triggerdef(t.oid, true) AS trigger_definition
  FROM pg_trigger t
  JOIN pg_class c ON c.oid = t.tgrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname = 'users'
    AND NOT t.tgisinternal
    AND t.tgname = 'trg_protect_users_billing_columns'
  LIMIT 1
) AS bt ON true;

-- H2-D — Função associada ao trigger de billing (se existir)
SELECT
  t.tgname,
  p.proname AS function_name,
  nfp.nspname AS function_schema,
  pg_get_function_identity_arguments(p.oid) AS function_args,
  p.prosecdef AS function_security_definer
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace nt ON nt.oid = c.relnamespace
JOIN pg_proc p ON p.oid = t.tgfoid
JOIN pg_namespace nfp ON nfp.oid = p.pronamespace
WHERE nt.nspname = 'public'
  AND c.relname = 'users'
  AND NOT t.tgisinternal
  AND t.tgname = 'trg_protect_users_billing_columns';


-- ############################################################################
-- H3 — Compatibilidade migrations 053 / 060 / 061 (evidência estática no catálogo)
-- ############################################################################

-- H3-A — Existência nominal de funções-chave
SELECT
  e.proname,
  e.expected_local_ref,
  EXISTS (
    SELECT 1
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = e.proname
  ) AS exists_in_catalog
FROM (
  VALUES
    ('protect_users_billing_columns', '053'),
    ('prepare_student_ai_byok_profile', '061'),
    ('_student_ai_individual_profile_gate', '060/061'),
    ('users_row_columns_changed', '053'),
    ('assert_users_self_service_insert', '053'),
    ('handle_new_user', '053'),
    ('update_own_profile', '017')
) AS e(proname, expected_local_ref)
ORDER BY e.expected_local_ref, e.proname;

-- H3-B — Kinds GUC: ocorrência textual no corpo do trigger protect_* (não = whitelist funcional)
-- Sempre uma linha por kind; função trigger ausente => INCONCLUSIVO_TRIGGER_AUSENTE.
WITH trigger_body AS (
  SELECT (
    SELECT pg_get_functiondef(p.oid)
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'protect_users_billing_columns'
      AND p.pronargs = 0
      AND p.prokind = 'f'
    LIMIT 1
  ) AS def
),
kinds AS (
  SELECT *
  FROM (
    VALUES
      ('trusted_user_provision', 'INSERT_ramification'),
      ('auth_profile_provision', 'INSERT_ramification'),
      ('redeem_master', 'R5_whitelist_UPDATE'),
      ('redeem_join', 'R5_whitelist_UPDATE'),
      ('b2b_code', 'R5_whitelist_UPDATE'),
      ('webhook', 'R5_whitelist_UPDATE'),
      ('recharge_apply', 'R5_whitelist_UPDATE'),
      ('coupon_apply', 'R5_whitelist_UPDATE'),
      ('trial_server', 'R5_whitelist_UPDATE'),
      ('usage_consume', 'R5_whitelist_UPDATE'),
      ('profile_update', 'R6_dedicated_branch'),
      ('prepare_student_ai_byok_profile', '061_not_in_repo_053_whitelist'),
      ('ia_byok_gate_align_060', '060_not_in_repo_053_whitelist')
  ) AS v(kind_literal, repo_053_classification)
)
SELECT
  k.kind_literal,
  k.repo_053_classification,
  CASE
    WHEN tb.def IS NULL THEN 'INCONCLUSIVO_TRIGGER_AUSENTE'
    WHEN position(k.kind_literal IN tb.def) > 0 THEN 'TEXTO_ENCONTRADO_NO_CORPO_TRIGGER'
    ELSE 'NAO_ENCONTRADO_NO_CORPO_TRIGGER'
  END AS hosted_textual_evidence,
  CASE
    WHEN tb.def IS NULL THEN 'EVIDENCIA_INCONCLUSIVA_FUNCAO_TRIGGER_AUSENTE'
    WHEN k.repo_053_classification IN ('061_not_in_repo_053_whitelist', '060_not_in_repo_053_whitelist')
         AND position(k.kind_literal IN tb.def) = 0
    THEN 'TEXTO_AUSENTE_NO_TRIGGER_NAO_IMPLICA_COMPATIBILIDADE'
    WHEN k.repo_053_classification IN ('061_not_in_repo_053_whitelist', '060_not_in_repo_053_whitelist')
         AND position(k.kind_literal IN tb.def) > 0
    THEN 'LITERAL_PRESENTE_NO_TRIGGER_AVALIAR_FUNCAO_COM_H3_C'
    ELSE 'AVALIAR_MANUALMENTE_COM_H1_C — SUBSTRING_NAO_E_WHITELIST'
  END AS compatibility_note
FROM kinds k
CROSS JOIN trigger_body tb
ORDER BY k.kind_literal;

-- H3-C — Funções public (prokind f/p; sem agregados) com evidência textual dos GUCs 060/061
WITH eligible AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS identity_arguments,
    p.prosecdef AS security_definer
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prokind IN ('f', 'p')
    AND (
      COALESCE(p.prosrc, '') ILIKE '%ia_byok_gate_align_060%'
      OR COALESCE(p.prosrc, '') ILIKE '%prepare_student_ai_byok_profile%'
    )
)
SELECT
  e.proname,
  e.identity_arguments,
  e.security_definer,
  fd.function_def IS NOT NULL AS definition_extracted,
  strpos(COALESCE(fd.function_def, ''), 'ia_byok_gate_align_060') > 0 AS mentions_ia_byok_gate_align_060,
  strpos(COALESCE(fd.function_def, ''), 'prepare_student_ai_byok_profile') > 0
    AS mentions_prepare_student_kind_literal,
  (
    strpos(COALESCE(fd.function_def, ''), 'set_config') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'ia_byok_gate_align_060') > 0
  ) AS textual_evidence_may_set_kind_060,
  (
    strpos(COALESCE(fd.function_def, ''), 'set_config') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'prepare_student_ai_byok_profile') > 0
  ) AS textual_evidence_may_set_kind_061
FROM eligible e
LEFT JOIN LATERAL (
  SELECT pg_get_functiondef(e.oid) AS function_def
) AS fd ON true
ORDER BY e.proname, e.identity_arguments;

-- H3-D — Definição integral prepare_student_ai_byok_profile (para cruzar GUC com H4)
SELECT
  CASE
    WHEN p.oid IS NULL THEN 'FUNCAO_AUSENTE: prepare_student_ai_byok_profile()'
    ELSE pg_get_functiondef(p.oid)
  END AS prepare_student_ai_byok_profile_definition
FROM pg_namespace n
LEFT JOIN pg_proc p
  ON p.pronamespace = n.oid
 AND p.proname = 'prepare_student_ai_byok_profile'
 AND p.pronargs = 0
 AND p.prokind = 'f'
WHERE n.nspname = 'public';


-- ############################################################################
-- H4 — prepare_student_ai_byok_profile(): existência, overloads, permissões
-- ############################################################################

-- H4-A — Todas as assinaturas (overloads) no catálogo
SELECT
  p.oid,
  n.nspname AS function_schema,
  p.proname AS function_name,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_function_result(p.oid) AS result_type,
  p.prosecdef AS security_definer,
  r.rolname AS owner,
  l.lanname AS language,
  p.proconfig AS config_options
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public'
  AND p.proname = 'prepare_student_ai_byok_profile'
ORDER BY p.oid;

-- H4-B — information_schema.routine_privileges por specific_name (inventário nominal)
-- Não substitui correlação por OID/assinatura (H8-C) nem has_function_privilege (H8-E).
SELECT
  rp.routine_name,
  rp.specific_name,
  rp.grantee,
  rp.privilege_type,
  rp.is_grantable
FROM information_schema.routine_privileges rp
WHERE rp.routine_schema = 'public'
  AND rp.routine_name = 'prepare_student_ai_byok_profile'
ORDER BY rp.specific_name, rp.grantee, rp.privilege_type;

-- H4-C — Papéis Supabase típicos: rolsuper informa se o role é superuser (não presumir postgres = superuser)
SELECT
  rolname,
  rolsuper,
  rolcanlogin
FROM pg_roles
WHERE rolname IN ('postgres', 'supabase_admin', 'authenticator', 'service_role', 'anon', 'authenticated')
ORDER BY rolname;

-- H4-D — Definição integral por OID (overloads; somente funções convencionais prokind = 'f')
SELECT
  p.oid,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'prepare_student_ai_byok_profile'
  AND p.prokind = 'f'
ORDER BY p.oid;


-- ############################################################################
-- H5 — Histórico de migrations (defensivo; não presumir schema/colunas)
-- ############################################################################

-- H5-A — Existência do schema supabase_migrations e da tabela schema_migrations
SELECT
  EXISTS (
    SELECT 1
    FROM pg_catalog.pg_namespace n
    WHERE n.nspname = 'supabase_migrations'
  ) AS schema_supabase_migrations_exists,
  to_regclass('supabase_migrations.schema_migrations') IS NOT NULL AS table_schema_migrations_exists,
  to_regclass('supabase_migrations.schema_migrations')::text AS table_regclass_text,
  CASE
    WHEN NOT EXISTS (
      SELECT 1
      FROM pg_catalog.pg_namespace n
      WHERE n.nspname = 'supabase_migrations'
    )
      OR to_regclass('supabase_migrations.schema_migrations') IS NULL
    THEN 'HISTÓRICO DE MIGRATIONS NÃO CONFIRMADO'
    ELSE 'SCHEMA_E_TABELA_NO_CATALOGO — prosseguir H5-B/H5-C (nao confirma migrations aplicadas)'
  END AS h5_probe_message;

-- H5-B — Colunas existentes (information_schema; vazio se tabela ausente — sem erro)
SELECT
  c.table_schema,
  c.table_name,
  c.column_name,
  c.ordinal_position,
  c.data_type,
  c.udt_name
FROM information_schema.columns c
WHERE c.table_schema = 'supabase_migrations'
  AND c.table_name = 'schema_migrations'
ORDER BY c.ordinal_position;

-- H5-C — Status em grade (sempre seguro; não referencia a tabela de dados)
WITH h5_flags AS (
  SELECT
    EXISTS (
      SELECT 1
      FROM pg_catalog.pg_namespace n
      WHERE n.nspname = 'supabase_migrations'
    ) AS schema_ok,
    to_regclass('supabase_migrations.schema_migrations') IS NOT NULL AS table_ok,
    (
      SELECT count(*)::integer
      FROM information_schema.columns c
      WHERE c.table_schema = 'supabase_migrations'
        AND c.table_name = 'schema_migrations'
    ) AS column_count,
    (
      SELECT count(*)::integer
      FROM information_schema.columns c
      WHERE c.table_schema = 'supabase_migrations'
        AND c.table_name = 'schema_migrations'
        AND c.data_type IN ('text', 'character varying', 'character')
    ) AS text_like_column_count
)
SELECT
  f.schema_ok,
  f.table_ok,
  f.column_count,
  f.text_like_column_count,
  CASE
    WHEN NOT f.schema_ok OR NOT f.table_ok THEN 'HISTÓRICO DE MIGRATIONS NÃO CONFIRMADO'
    WHEN f.column_count = 0 THEN 'HISTÓRICO DE MIGRATIONS NÃO CONFIRMADO'
    ELSE 'ESTRUTURA_CATALOGADA — historico_de_aplicacao_nao_confirmado_por_esta_fase'
  END AS historico_migrations_status,
  CASE
    WHEN NOT f.schema_ok OR NOT f.table_ok OR f.column_count = 0 THEN NULL
    ELSE
      'Apos H5-B: montar manualmente um SELECT read-only em supabase_migrations.schema_migrations '
      'usando apenas colunas listadas em H5-B (sem presumir nomes). '
      'Filtrar registros 053/060/061 conforme conteudo das colunas texto identificadas. '
      'A existencia da tabela nao confirma migrations aplicadas.'
  END AS proxima_acao_manual_registros
FROM h5_flags f;


-- ############################################################################
-- H6 — RLS e policies em public.users
-- ############################################################################

-- H6-A — Flags RLS na relação (relkind r = tabela, p = particionada; não presume users particionada)
SELECT
  n.nspname AS schema_name,
  c.relname AS table_name,
  c.relkind AS relation_kind,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND c.relkind IN ('r', 'p');

-- H6-B — Policies (pg_policies — PostgreSQL 9.5+)
SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
ORDER BY policyname, cmd;

-- H6-C — Policies com UPDATE (destaque operacional)
SELECT
  policyname,
  permissive,
  roles,
  qual,
  with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
  AND cmd IN ('UPDATE', 'ALL')
ORDER BY policyname;

-- H6-D — Checagem nominal de policies citadas na auditoria
SELECT
  expected.policy_name,
  CASE
    WHEN EXISTS (
      SELECT 1
      FROM pg_policies pp
      WHERE pp.schemaname = 'public'
        AND pp.tablename = 'users'
        AND pp.policyname = expected.policy_name
    ) THEN 'PRESENTE'
    ELSE 'AUSENTE'
  END AS status
FROM (
  VALUES
    ('Users can update own profile'),
    ('Users can view own profile'),
    ('Admins can update gym students')
) AS expected(policy_name)
ORDER BY expected.policy_name;


-- ############################################################################
-- H7 — GRANTS de tabela e coluna em public.users
-- ############################################################################

-- H7-A — Privilégios de tabela (information_schema)
SELECT
  tp.table_schema,
  tp.table_name,
  tp.grantee,
  tp.privilege_type,
  tp.is_grantable
FROM information_schema.table_privileges tp
WHERE tp.table_schema = 'public'
  AND tp.table_name = 'users'
ORDER BY tp.grantee, tp.privilege_type;

-- H7-B — Privilégios de coluna — lista prioritária da Fase 1.2.8
SELECT
  cp.table_schema,
  cp.table_name,
  cp.column_name,
  cp.grantee,
  cp.privilege_type,
  cp.is_grantable
FROM information_schema.column_privileges cp
WHERE cp.table_schema = 'public'
  AND cp.table_name = 'users'
  AND cp.column_name IN (
    'access_blocked',
    'blocked_at',
    'blocked_by',
    'blocked_reason',
    'email',
    'gym_id',
    'academy_id',
    'academias_id',
    'gym_role',
    'tenant_role',
    'plan_type',
    'subscription_status',
    'expiry_date',
    'uso_texto',
    'uso_imagem',
    'uso_voz_minutos',
    'trial_voice_total_seconds',
    'voice_used_today_seconds',
    'data_permissions',
    'security_settings'
  )
ORDER BY cp.column_name, cp.grantee, cp.privilege_type;

-- H7-C — Colunas prioritárias: existência (pg_attribute) + GRANT UPDATE de coluna
-- Coluna inexistente ≠ coluna sem GRANT UPDATE. Ausência de GRANT não prova acesso efetivo (RLS/trigger).
SELECT
  col.column_name,
  EXISTS (
    SELECT 1
    FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
    WHERE n.nspname = 'public'
      AND c.relname = 'users'
      AND c.relkind IN ('r', 'p')
      AND a.attname = col.column_name
      AND a.attnum > 0
      AND NOT a.attisdropped
  ) AS column_exists_in_users_catalog,
  CASE
    WHEN NOT EXISTS (
      SELECT 1
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public'
        AND c.relname = 'users'
        AND c.relkind IN ('r', 'p')
    ) THEN 'RELACAO_PUBLIC_USERS_AUSENTE_NO_CATALOGO'
    WHEN NOT EXISTS (
      SELECT 1
      FROM pg_catalog.pg_class c
      JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
      JOIN pg_catalog.pg_attribute a ON a.attrelid = c.oid
      WHERE n.nspname = 'public'
        AND c.relname = 'users'
        AND c.relkind IN ('r', 'p')
        AND a.attname = col.column_name
        AND a.attnum > 0
        AND NOT a.attisdropped
    ) THEN 'COLUNA_INEXISTENTE_OU_REMOVIDA'
    ELSE 'COLUNA_PRESENTE_NO_CATALOGO'
  END AS column_catalog_status,
  COALESCE(BOOL_OR(cp.privilege_type = 'UPDATE'), FALSE) AS has_column_grant_update,
  array_agg(DISTINCT cp.grantee ORDER BY cp.grantee)
    FILTER (WHERE cp.privilege_type = 'UPDATE') AS grantees_with_column_update
FROM (
  VALUES
    ('access_blocked'),
    ('blocked_at'),
    ('blocked_by'),
    ('blocked_reason'),
    ('email'),
    ('gym_id'),
    ('academy_id'),
    ('academias_id'),
    ('gym_role'),
    ('tenant_role'),
    ('plan_type'),
    ('subscription_status'),
    ('expiry_date'),
    ('uso_texto'),
    ('uso_imagem'),
    ('uso_voz_minutos'),
    ('trial_voice_total_seconds'),
    ('voice_used_today_seconds'),
    ('data_permissions'),
    ('security_settings')
) AS col(column_name)
LEFT JOIN information_schema.column_privileges cp
  ON cp.table_schema = 'public'
 AND cp.table_name = 'users'
 AND cp.column_name = col.column_name
GROUP BY col.column_name
ORDER BY col.column_name;

-- H7-D — Herança via PUBLIC na tabela users
SELECT
  tp.grantee,
  tp.privilege_type
FROM information_schema.table_privileges tp
WHERE tp.table_schema = 'public'
  AND tp.table_name = 'users'
  AND tp.grantee = 'PUBLIC'
ORDER BY tp.privilege_type;

-- H7-E — has_table_privilege para roles Supabase típicos (efetivo no catálogo; ainda sujeito a RLS)
SELECT
  r.rolname AS grantee_role,
  has_table_privilege(r.rolname, 'public.users', 'SELECT') AS can_select,
  has_table_privilege(r.rolname, 'public.users', 'INSERT') AS can_insert,
  has_table_privilege(r.rolname, 'public.users', 'UPDATE') AS can_update,
  has_table_privilege(r.rolname, 'public.users', 'DELETE') AS can_delete
FROM pg_roles r
WHERE r.rolname IN ('anon', 'authenticated', 'service_role', 'postgres')
ORDER BY r.rolname;

-- H7-F — Inventário completo de column_privileges em users (pode ser volumoso)
SELECT
  cp.column_name,
  cp.grantee,
  cp.privilege_type
FROM information_schema.column_privileges cp
WHERE cp.table_schema = 'public'
  AND cp.table_name = 'users'
ORDER BY cp.column_name, cp.grantee, cp.privilege_type;


-- ############################################################################
-- H8 — Funções Trusted Billing / GUCs (escopo: schema public; prokind f/p)
-- Outros schemas não cobertos. Ocorrência textual não prova configuração efetiva.
-- ############################################################################

-- H8-A — Referência a app.trusted_billing_mutation (pré-filtro prosrc; def via pg_get_functiondef)
WITH eligible AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS identity_arguments,
    p.prosecdef AS security_definer,
    r.rolname AS owner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  JOIN pg_roles r ON r.oid = p.proowner
  WHERE n.nspname = 'public'
    AND p.prokind IN ('f', 'p')
    AND COALESCE(p.prosrc, '') ILIKE '%trusted_billing_mutation%'
)
SELECT
  e.oid,
  e.proname,
  e.identity_arguments,
  e.security_definer,
  e.owner,
  fd.function_def IS NOT NULL AS definition_extracted,
  strpos(COALESCE(fd.function_def, ''), 'app.trusted_billing_mutation') > 0 AS mentions_trusted_billing_mutation,
  (
    strpos(COALESCE(fd.function_def, ''), 'set_config') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'app.trusted_billing_mutation') > 0
  ) AS textual_evidence_may_set_mutation_guc,
  (
    strpos(COALESCE(fd.function_def, ''), 'current_setting') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'app.trusted_billing_mutation') > 0
  ) AS textual_evidence_may_read_mutation_guc,
  (
    strpos(COALESCE(fd.function_def, ''), 'app.trusted_billing_mutation') > 0
    AND NOT (
      strpos(COALESCE(fd.function_def, ''), 'set_config') > 0
      OR strpos(COALESCE(fd.function_def, ''), 'current_setting') > 0
    )
  ) AS mention_only_without_set_or_read_tokens
FROM eligible e
LEFT JOIN LATERAL (
  SELECT pg_get_functiondef(e.oid) AS function_def
) AS fd ON true
ORDER BY e.proname, e.identity_arguments;

-- H8-B — Referência a app.billing_trusted_uid (mesmo critério de elegibilidade)
WITH eligible AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS identity_arguments,
    p.prosecdef AS security_definer,
    r.rolname AS owner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  JOIN pg_roles r ON r.oid = p.proowner
  WHERE n.nspname = 'public'
    AND p.prokind IN ('f', 'p')
    AND COALESCE(p.prosrc, '') ILIKE '%billing_trusted_uid%'
)
SELECT
  e.oid,
  e.proname,
  e.identity_arguments,
  e.security_definer,
  e.owner,
  fd.function_def IS NOT NULL AS definition_extracted,
  strpos(COALESCE(fd.function_def, ''), 'app.billing_trusted_uid') > 0 AS mentions_billing_trusted_uid,
  (
    strpos(COALESCE(fd.function_def, ''), 'set_config') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'app.billing_trusted_uid') > 0
  ) AS textual_evidence_may_set_uid_guc,
  (
    strpos(COALESCE(fd.function_def, ''), 'current_setting') > 0
    AND strpos(COALESCE(fd.function_def, ''), 'app.billing_trusted_uid') > 0
  ) AS textual_evidence_may_read_uid_guc
FROM eligible e
LEFT JOIN LATERAL (
  SELECT pg_get_functiondef(e.oid) AS function_def
) AS fd ON true
ORDER BY e.proname, e.identity_arguments;

-- H8-C — EXECUTE por assinatura (pg_proc.oid): proacl armazenada vs acldefault se proacl NULL
-- acldefault() reflete privilégios padrão do tipo, não GRANTs explícitos registrados pelo operador.
-- Privilégio efetivo por role: H8-E (has_function_privilege). Inventário nominal: H4-B / H1-B.
WITH targets AS (
  SELECT
    p.oid,
    n.nspname AS routine_schema,
    p.proname AS routine_name,
    pg_get_function_identity_arguments(p.oid) AS identity_arguments,
    p.prosecdef AS security_definer,
    owner.rolname AS owner,
    p.proacl,
    p.proowner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  JOIN pg_roles owner ON owner.oid = p.proowner
  WHERE n.nspname = 'public'
    AND p.prokind IN ('f', 'p')
    AND p.proname IN (
      'update_own_profile',
      'redeem_master_code',
      'apply_paid_recharge',
      'consume_b2c_voice_seconds',
      'consume_b2c_text_message',
      'prepare_student_ai_byok_profile',
      'ensure_public_user_profile_from_auth',
      'handle_new_user'
    )
),
execute_acl_rows AS (
  SELECT
    t.oid,
    'STORED_PROACL'::text AS execute_acl_source,
    ace.privilege_type,
    ace.grantee AS grantee_oid,
    ace.is_grantable
  FROM targets t
  CROSS JOIN LATERAL aclexplode(t.proacl) AS ace
  WHERE t.proacl IS NOT NULL
    AND ace.privilege_type = 'EXECUTE'

  UNION ALL

  SELECT
    t.oid,
    'DEFAULT_WHEN_PROACL_NULL'::text AS execute_acl_source,
    ace.privilege_type,
    ace.grantee AS grantee_oid,
    ace.is_grantable
  FROM targets t
  CROSS JOIN LATERAL aclexplode(acldefault('f', t.proowner)) AS ace
  WHERE t.proacl IS NULL
    AND ace.privilege_type = 'EXECUTE'
)
SELECT
  t.oid,
  t.routine_schema,
  t.routine_name,
  t.identity_arguments,
  t.security_definer,
  t.owner,
  t.proacl IS NOT NULL AS has_stored_proacl,
  COALESCE(
    ear.execute_acl_source,
    CASE
      WHEN t.proacl IS NOT NULL THEN 'STORED_PROACL_SEM_EXECUTE_LISTADO'
      ELSE 'PROACL_NULL_E_SEM_EXECUTE_NO_DEFAULT'
    END
  ) AS execute_acl_source,
  CASE
    WHEN ear.grantee_oid = 0 THEN 'PUBLIC'
    WHEN ear.grantee_oid IS NULL THEN NULL
    ELSE ear.grantee_oid::regrole::text
  END AS grantee,
  ear.privilege_type,
  ear.is_grantable
FROM targets t
LEFT JOIN execute_acl_rows ear ON ear.oid = t.oid
ORDER BY t.routine_name, t.identity_arguments, execute_acl_source, grantee;

-- H8-D — Definições integrais: funções expostas (amostra crítica; somente prokind = 'f')
SELECT
  p.oid,
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prokind = 'f'
  AND p.proname IN (
    'update_own_profile',
    'redeem_master_code',
    'prepare_student_ai_byok_profile',
    'apply_paid_recharge'
  )
ORDER BY p.proname, p.oid;

-- H8-E — Funções internas: ACL por oid + has_function_privilege (privilégio efetivo no catálogo)
-- Mesma distinção STORED_PROACL vs DEFAULT_WHEN_PROACL_NULL que H8-C; não misturar fontes.
WITH targets AS (
  SELECT
    p.oid,
    n.nspname AS routine_schema,
    p.proname AS routine_name,
    pg_get_function_identity_arguments(p.oid) AS identity_arguments,
    p.prosecdef AS security_definer,
    owner.rolname AS owner,
    p.proacl,
    p.proowner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  JOIN pg_roles owner ON owner.oid = p.proowner
  WHERE n.nspname = 'public'
    AND p.prokind IN ('f', 'p')
    AND p.proname IN (
      'ensure_public_user_profile_from_auth',
      '_redeem_master_code_apply',
      'assert_users_self_service_insert',
      'protect_users_billing_columns'
    )
),
execute_acl_rows AS (
  SELECT
    t.oid,
    'STORED_PROACL'::text AS execute_acl_source,
    ace.privilege_type,
    ace.grantee AS grantee_oid,
    ace.is_grantable
  FROM targets t
  CROSS JOIN LATERAL aclexplode(t.proacl) AS ace
  WHERE t.proacl IS NOT NULL
    AND ace.privilege_type = 'EXECUTE'

  UNION ALL

  SELECT
    t.oid,
    'DEFAULT_WHEN_PROACL_NULL'::text AS execute_acl_source,
    ace.privilege_type,
    ace.grantee AS grantee_oid,
    ace.is_grantable
  FROM targets t
  CROSS JOIN LATERAL aclexplode(acldefault('f', t.proowner)) AS ace
  WHERE t.proacl IS NULL
    AND ace.privilege_type = 'EXECUTE'
),
role_presence AS (
  SELECT
    EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE r.rolname = 'authenticated') AS role_authenticated_exists,
    EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE r.rolname = 'anon') AS role_anon_exists,
    EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE r.rolname = 'service_role') AS role_service_role_exists,
    EXISTS (SELECT 1 FROM pg_catalog.pg_roles r WHERE r.rolname = 'postgres') AS role_postgres_exists
)
SELECT
  t.oid,
  t.routine_schema,
  t.routine_name,
  t.identity_arguments,
  t.security_definer,
  t.owner,
  t.proacl IS NOT NULL AS has_stored_proacl,
  COALESCE(
    ear.execute_acl_source,
    CASE
      WHEN t.proacl IS NOT NULL THEN 'STORED_PROACL_SEM_EXECUTE_LISTADO'
      ELSE 'PROACL_NULL_E_SEM_EXECUTE_NO_DEFAULT'
    END
  ) AS execute_acl_source,
  CASE
    WHEN ear.grantee_oid = 0 THEN 'PUBLIC'
    WHEN ear.grantee_oid IS NULL THEN NULL
    ELSE ear.grantee_oid::regrole::text
  END AS grantee,
  ear.privilege_type,
  ear.is_grantable,
  rp.role_authenticated_exists,
  CASE
    WHEN rp.role_authenticated_exists THEN has_function_privilege('authenticated', t.oid, 'EXECUTE')
  END AS catalog_reports_authenticated_execute,
  CASE
    WHEN NOT rp.role_authenticated_exists THEN 'AVALIACAO_NAO_REALIZADA_PAPEL_AUSENTE'
    ELSE 'AVALIACAO_REALIZADA'
  END AS authenticated_execute_check_status,
  rp.role_anon_exists,
  CASE WHEN rp.role_anon_exists THEN has_function_privilege('anon', t.oid, 'EXECUTE') END
    AS catalog_reports_anon_execute,
  CASE
    WHEN NOT rp.role_anon_exists THEN 'AVALIACAO_NAO_REALIZADA_PAPEL_AUSENTE'
    ELSE 'AVALIACAO_REALIZADA'
  END AS anon_execute_check_status,
  rp.role_service_role_exists,
  CASE
    WHEN rp.role_service_role_exists THEN has_function_privilege('service_role', t.oid, 'EXECUTE')
  END AS catalog_reports_service_role_execute,
  CASE
    WHEN NOT rp.role_service_role_exists THEN 'AVALIACAO_NAO_REALIZADA_PAPEL_AUSENTE'
    ELSE 'AVALIACAO_REALIZADA'
  END AS service_role_execute_check_status,
  rp.role_postgres_exists,
  CASE WHEN rp.role_postgres_exists THEN has_function_privilege('postgres', t.oid, 'EXECUTE') END
    AS catalog_reports_postgres_execute,
  CASE
    WHEN NOT rp.role_postgres_exists THEN 'AVALIACAO_NAO_REALIZADA_PAPEL_AUSENTE'
    ELSE 'AVALIACAO_REALIZADA'
  END AS postgres_execute_check_status
FROM targets t
CROSS JOIN role_presence rp
LEFT JOIN execute_acl_rows ear ON ear.oid = t.oid
ORDER BY t.routine_name, t.identity_arguments, execute_acl_source, grantee;

-- ============================================================================
-- FIM FASE 1.2.8 — Não executar SQL além deste arquivo sem revisão humana.
-- ============================================================================