-- ============================================================================
-- FITCOACH.IA — FASE IA-A.5 — Pacote SQL READ-ONLY Hosted (consolidado)
-- Project ref: dbugchiwqwnrnnnsszel
-- Versão documental: IA-A.5.1.2 (R0-A via to_regclass)
--
-- REGRAS:
--   - Somente SELECT / catálogo. Sem DDL/DML. Sem SELECT de RPC de negócio.
--   - pg_get_functiondef(oid) permitido; R13-B = armazenamento LOCAL PRIVADO.
--   - R0-B = inventário NOMINAL (PRESENTE_NOMINALMENTE | AUSENTE |
--     PRESENTE_MAS_NAO_VALIDADA só após R02–R13).
--   - R12 = evidência estática; não cobre SQL dinâmico (EXECUTE).
--   - R06/R07/R10 não provam privilégio efetivo sem R16-A* + leitura conjunta.
--
-- ORDEM: R16-A0 → R0 → R15 → R01 → (R02–R04 se tabelas) → R05 → R06+R07 →
--        R16-B → R08 → R09-A/B → R16-C → R10 → R11 → R12-A/B → R13-A → R13-B →
--        RAMO R16: PG16+ (R16-A1,A1b,A2,A3) OU legacy (R16-A1-legacy,A1-legacy-b,
--        R16-A2-legacy) conforme R16-A0 → R14
-- ============================================================================

-- ========== R16-A0 — Probe obrigatório (escolher ramo R16) ==========
SELECT a.attnum,
       a.attname,
       pg_catalog.format_type(a.atttypid, a.atttypmod) AS data_type
FROM pg_catalog.pg_attribute a
JOIN pg_catalog.pg_class c ON c.oid = a.attrelid
JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'pg_catalog'
  AND c.relname = 'pg_auth_members'
  AND a.attnum > 0
  AND NOT a.attisdropped
ORDER BY a.attnum;

SELECT version() AS server_version;

-- ========== R0-A — Pré-requisitos (existência nominal no catálogo) ==========
SELECT 'auth.users' AS objeto,
       to_regclass('auth.users') IS NOT NULL AS existe;

SELECT 'public.users' AS objeto,
       to_regclass('public.users') IS NOT NULL AS existe;

SELECT 'public.platform_admin_roles' AS objeto,
       to_regclass('public.platform_admin_roles') IS NOT NULL AS existe;

-- ========== R0-B — Inventário nominal BYOK (não = compatibilidade estrutural) ==========
WITH expected(obj_kind, obj_name, migration_local_ref) AS (
  VALUES
    ('table', 'user_ai_credentials', '030'),
    ('table', 'ai_proxy_rate_buckets', '031'),
    ('table', 'ai_proxy_inflight', '031'),
    ('table', 'student_ai_individual_consent', '050'),
    ('table', 'student_ai_individual_consent_events', '050'),
    ('function', 'get_ai_credential_status', '030'),
    ('function', 'get_student_ai_individual_consent_status', '050'),
    ('function', 'set_student_ai_individual_consent', '050/052'),
    ('function', 'assert_student_ai_individual_access', '050'),
    ('function', 'assert_student_ai_individual_profile_only', '051'),
    ('function', '_student_ai_individual_profile_gate', '050/051'),
    ('function', '_ai_proxy_rate_limit_for_operation', '031/050'),
    ('function', 'ai_proxy_rate_limit_consume', '031/051'),
    ('function', 'ai_proxy_rate_limit_release', '031')
)
SELECT e.migration_local_ref,
       e.obj_kind,
       e.obj_name,
       CASE
         WHEN e.obj_kind = 'table' THEN to_regclass('public.' || quote_ident(e.obj_name)) IS NOT NULL
         ELSE EXISTS (
           SELECT 1 FROM pg_proc p
           JOIN pg_namespace n ON n.oid = p.pronamespace
           WHERE n.nspname = 'public' AND p.proname = e.obj_name
         )
       END AS existe_no_catalogo
FROM expected e
ORDER BY e.migration_local_ref, e.obj_kind, e.obj_name;

-- ========== R0-C — Alerta estado parcial ==========
SELECT
  to_regclass('public.user_ai_credentials') IS NOT NULL AS tem_030_tabela,
  EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'assert_student_ai_individual_access'
  ) AS tem_050_assert,
  EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'set_student_ai_individual_consent'
  ) AS tem_consent_set;

-- ========== R01 ==========
SELECT c.relname AS table_name,
       c.relkind,
       c.relrowsecurity AS rls_enabled_catalog,
       c.relforcerowsecurity AS rls_forced_catalog
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY 1;

-- ========== R02 ==========
SELECT table_name, ordinal_position, column_name, data_type, udt_name,
       is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY table_name, ordinal_position;

-- ========== R03 ==========
SELECT rel.relname AS table_name,
       con.conname,
       con.contype,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY rel.relname, con.contype, con.conname;

-- ========== R04 ==========
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY tablename, indexname;

-- ========== R05-A ==========
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced,
       (SELECT count(*)::int
        FROM pg_policies pol
        WHERE pol.schemaname = 'public' AND pol.tablename = c.relname) AS policy_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY 1;

-- ========== R05-B ==========
SELECT schemaname, tablename, policyname, permissive, roles, cmd,
       qual AS using_expression,
       with_check AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY tablename, policyname;

-- ========== R06 ==========
SELECT table_schema, table_name, grantee, privilege_type, is_grantable
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY table_name, grantee, privilege_type;

SELECT table_name, grantee, privilege_type, is_grantable
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY table_name, grantee, privilege_type;

-- ========== R07 ==========
SELECT table_schema, table_name, column_name, grantee, privilege_type, is_grantable
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY table_name, column_name, grantee, privilege_type;

SELECT column_name, grantee, privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'user_ai_credentials'
  AND grantee IN ('PUBLIC', 'anon', 'authenticated', 'service_role')
ORDER BY column_name, grantee;

-- ========== R08 ==========
WITH alvo(proname) AS (
  VALUES
    ('get_ai_credential_status'::text),
    ('get_student_ai_individual_consent_status'),
    ('set_student_ai_individual_consent'),
    ('assert_student_ai_individual_access'),
    ('assert_student_ai_individual_profile_only'),
    ('ai_proxy_rate_limit_consume'),
    ('ai_proxy_rate_limit_release'),
    ('_student_ai_individual_profile_gate'),
    ('_ai_proxy_rate_limit_for_operation')
)
SELECT p.oid,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_function_result(p.oid) AS result_type,
       p.prokind,
       p.prosecdef AS security_definer,
       p.provolatile,
       r.rolname AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
JOIN alvo a ON a.proname = p.proname
WHERE n.nspname = 'public'
ORDER BY p.proname, identity_args;

-- ========== R09-A ==========
WITH byok AS (
  SELECT p.oid,
         p.proname,
         pg_get_function_identity_arguments(p.oid) AS identity_args,
         p.proconfig,
         pg_get_userbyid(p.proowner) AS owner_name
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'get_ai_credential_status',
      'get_student_ai_individual_consent_status',
      'set_student_ai_individual_consent',
      'assert_student_ai_individual_access',
      'assert_student_ai_individual_profile_only',
      'ai_proxy_rate_limit_consume',
      'ai_proxy_rate_limit_release',
      '_student_ai_individual_profile_gate',
      '_ai_proxy_rate_limit_for_operation'
    )
)
SELECT proname,
       identity_args,
       owner_name,
       proconfig,
       EXISTS (
         SELECT 1
         FROM unnest(COALESCE(proconfig, ARRAY[]::text[])) AS opt(opt)
         WHERE opt LIKE 'search_path=%'
       ) AS tem_search_path_explicito,
       (SELECT string_agg(opt, ' | ')
        FROM unnest(COALESCE(proconfig, ARRAY[]::text[])) AS opt(opt)
        WHERE opt LIKE 'search_path=%') AS search_path_linhas
FROM byok
ORDER BY proname, identity_args;

-- ========== R09-B (CTE independente de R09-A) ==========
WITH byok AS (
  SELECT p.proname,
         pg_get_function_identity_arguments(p.oid) AS identity_args,
         p.proconfig,
         pg_get_userbyid(p.proowner) AS owner_name
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'get_ai_credential_status',
      'get_student_ai_individual_consent_status',
      'set_student_ai_individual_consent',
      'assert_student_ai_individual_access',
      'assert_student_ai_individual_profile_only',
      'ai_proxy_rate_limit_consume',
      'ai_proxy_rate_limit_release',
      '_student_ai_individual_profile_gate',
      '_ai_proxy_rate_limit_for_operation'
    )
)
SELECT proname, identity_args, owner_name
FROM byok
WHERE proconfig IS NULL
   OR cardinality(proconfig) = 0
ORDER BY proname, identity_args;

-- ========== R10 ==========
WITH byok_funcs AS (
  SELECT p.oid,
         p.proname,
         pg_get_function_identity_arguments(p.oid) AS identity_args,
         p.proacl,
         p.proowner
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'get_ai_credential_status',
      'get_student_ai_individual_consent_status',
      'set_student_ai_individual_consent',
      'assert_student_ai_individual_access',
      'assert_student_ai_individual_profile_only',
      'ai_proxy_rate_limit_consume',
      'ai_proxy_rate_limit_release',
      '_student_ai_individual_profile_gate',
      '_ai_proxy_rate_limit_for_operation'
    )
)
SELECT bf.oid,
       bf.proname,
       bf.identity_args,
       CASE WHEN bf.proacl IS NULL THEN 'ACL_DEFAULT' ELSE 'ACL_EXPLICITO' END AS acl_fonte,
       CASE
         WHEN x.grantee = 0 THEN 'PUBLIC'
         ELSE (x.grantee::regrole)::text
       END AS grantee,
       x.privilege_type,
       x.is_grantable
FROM byok_funcs bf
CROSS JOIN LATERAL aclexplode(
  COALESCE(bf.proacl, acldefault('f', bf.proowner))
) AS x
ORDER BY bf.proname, bf.identity_args, grantee, x.privilege_type;

-- ========== R11 ==========
SELECT c.relname AS table_name,
       t.tgname AS trigger_name,
       pg_get_triggerdef(t.oid, true) AS trigger_def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND NOT t.tgisinternal
  AND c.relname IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY c.relname, t.tgname;

-- ========== R12-A — função → relação (estática; não cobre SQL dinâmico) ==========
WITH byok_funcs AS (
  SELECT p.oid AS func_oid,
         p.proname,
         pg_get_function_identity_arguments(p.oid) AS identity_args
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'get_ai_credential_status',
      'get_student_ai_individual_consent_status',
      'set_student_ai_individual_consent',
      'assert_student_ai_individual_access',
      'assert_student_ai_individual_profile_only',
      'ai_proxy_rate_limit_consume',
      'ai_proxy_rate_limit_release',
      '_student_ai_individual_profile_gate',
      '_ai_proxy_rate_limit_for_operation'
    )
)
SELECT bf.proname,
       bf.identity_args,
       d.deptype,
       n_ref.nspname AS ref_schema,
       c.relname AS ref_name,
       c.relkind AS ref_kind
FROM byok_funcs bf
JOIN pg_depend d
  ON d.objid = bf.func_oid
 AND d.classid = 'pg_proc'::regclass
 AND d.refclassid = 'pg_class'::regclass
JOIN pg_class c ON c.oid = d.refobjid
JOIN pg_namespace n_ref ON n_ref.oid = c.relnamespace
WHERE d.deptype IN ('n', 'a', 'p')
  AND n_ref.nspname IN ('public', 'auth')
  AND c.relkind IN ('r', 'p', 'v', 'm')
ORDER BY bf.proname, bf.identity_args, ref_schema, ref_name;

-- ========== R12-B — função → função (estática) ==========
WITH byok_funcs AS (
  SELECT p.oid AS func_oid,
         p.proname,
         pg_get_function_identity_arguments(p.oid) AS identity_args
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'assert_student_ai_individual_access',
      'set_student_ai_individual_consent',
      'ai_proxy_rate_limit_consume',
      'get_ai_credential_status',
      'get_student_ai_individual_consent_status',
      'assert_student_ai_individual_profile_only',
      'ai_proxy_rate_limit_release',
      '_student_ai_individual_profile_gate',
      '_ai_proxy_rate_limit_for_operation'
    )
)
SELECT bf.proname AS dependent_function,
       bf.identity_args AS dependent_args,
       d.deptype,
       p_ref.proname AS referenced_function,
       pg_get_function_identity_arguments(p_ref.oid) AS referenced_args,
       n_ref.nspname AS referenced_schema
FROM byok_funcs bf
JOIN pg_depend d
  ON d.objid = bf.func_oid
 AND d.classid = 'pg_proc'::regclass
 AND d.refclassid = 'pg_proc'::regclass
JOIN pg_proc p_ref ON p_ref.oid = d.refobjid
JOIN pg_namespace n_ref ON n_ref.oid = p_ref.pronamespace
WHERE d.deptype IN ('n', 'a', 'p')
  AND n_ref.nspname = 'public'
ORDER BY dependent_function, dependent_args, referenced_function, referenced_args;

-- ========== R13-A — triagem (não é veredicto de segurança) ==========
SELECT p.oid,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.provolatile,
       p.prosecdef,
       CASE p.provolatile
         WHEN 'i' THEN 'IMMUTABLE'
         WHEN 's' THEN 'STABLE'
         WHEN 'v' THEN 'VOLATILE'
       END AS volatility_label,
       CASE
         WHEN p.proname LIKE '\_%' ESCAPE '\' THEN 'INTERNA_REVISAR_ACL_R10'
         WHEN p.proname LIKE 'get\_%' ESCAPE '\' THEN 'TRIAGEM_PROVAVEL_LEITURA'
         WHEN p.proname LIKE 'set\_%' ESCAPE '\' THEN 'TRIAGEM_PROVAVEL_ESCRITA'
         WHEN p.proname LIKE '%consume%' OR p.proname LIKE '%release%' THEN 'TRIAGEM_MUTACAO'
         ELSE 'TRIAGEM_MANUAL'
       END AS triagem_operador
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_ai_credential_status',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    '_student_ai_individual_profile_gate',
    '_ai_proxy_rate_limit_for_operation'
  )
ORDER BY p.proname, identity_args;

-- ========== R13-B — PRIVADO: não compartilhar bruto (pg_get_functiondef) ==========
SELECT p.oid,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_ai_credential_status',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    '_student_ai_individual_profile_gate',
    '_ai_proxy_rate_limit_for_operation'
  )
ORDER BY p.proname, identity_args;

-- ========== R14 ==========
SELECT p.oid,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'consume_b2c_text_message',
    'consume_b2c_voice_seconds',
    'reset_b2c_daily_counters_if_needed',
    'academy_consume_usage',
    'verificar_limite_antes_uso'
  )
ORDER BY p.proname, identity_args;

-- ========== R15 ==========
SELECT to_regclass('public.platform_admin_roles') IS NOT NULL AS table_exists,
       (SELECT count(*)::int
        FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'platform_admin_roles') AS column_count;

-- ========== R16-B ==========
SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       pg_get_userbyid(c.relowner) AS owner_role,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname IN (
    'user_ai_credentials',
    'student_ai_individual_consent',
    'student_ai_individual_consent_events',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY table_name;

-- ========== R16-C ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_userbyid(p.proowner) AS owner_role,
       p.prosecdef AS security_definer,
       p.oid
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_ai_credential_status',
    'get_student_ai_individual_consent_status',
    'set_student_ai_individual_consent',
    'assert_student_ai_individual_access',
    'assert_student_ai_individual_profile_only',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release',
    '_student_ai_individual_profile_gate',
    '_ai_proxy_rate_limit_for_operation'
  )
ORDER BY p.proname, identity_args;

-- ============================================================================
-- RAMO PostgreSQL 16+ — executar SOMENTE se R16-A0 listar inherit_option e
-- set_option. NÃO executar R16-A3 no ramo legacy.
-- ============================================================================

-- ========== R16-A1 (PG16+) ==========
SELECT member.rolname AS member_role,
       parent.rolname AS parent_role,
       m.admin_option,
       m.inherit_option,
       m.set_option,
       member.rolcanlogin AS member_can_login,
       parent.rolcanlogin AS parent_can_login,
       CASE
         WHEN m.inherit_option IS TRUE THEN 'HERANCA_AUTOMATICA_PRIVILEGIOS'
         WHEN m.inherit_option IS FALSE AND m.set_option IS TRUE THEN 'APENAS_SET_ROLE_SEM_HERANCA_AUTO'
         WHEN m.inherit_option IS FALSE AND m.set_option IS FALSE THEN 'VINCULO_SEM_HERANCA_SEM_SET'
         ELSE 'REVISAR'
       END AS interpretacao_vinculo
FROM pg_catalog.pg_auth_members m
JOIN pg_catalog.pg_roles member ON member.oid = m.member
JOIN pg_catalog.pg_roles parent ON parent.oid = m.roleid
WHERE member.rolname IN (
        'anon', 'authenticated', 'service_role',
        'authenticator', 'supabase_auth_admin'
      )
   OR parent.rolname IN (
        'anon', 'authenticated', 'service_role',
        'authenticator', 'supabase_auth_admin'
      )
ORDER BY parent.rolname, member.rolname;

-- ========== R16-A1b (PG16+) ==========
SELECT member.rolname AS member_role,
       parent.rolname AS parent_role,
       m.admin_option,
       m.inherit_option,
       m.set_option
FROM pg_catalog.pg_auth_members m
JOIN pg_catalog.pg_roles member ON member.oid = m.member
JOIN pg_catalog.pg_roles parent ON parent.oid = m.roleid
ORDER BY parent.rolname, member.rolname;

-- ========== R16-A2 (PG16+) — profundidade máx. 6 ==========
WITH RECURSIVE inherit_chain AS (
  SELECT m.member AS origin_member_oid,
         m.roleid AS current_parent_oid,
         1 AS depth,
         ARRAY[m.member, m.roleid]::oid[] AS path_oids
  FROM pg_catalog.pg_auth_members m
  WHERE m.inherit_option IS TRUE
    AND m.member IN (
      SELECT oid FROM pg_catalog.pg_roles
      WHERE rolname IN ('anon', 'authenticated', 'service_role')
    )
  UNION ALL
  SELECT ic.origin_member_oid,
         m.roleid,
         ic.depth + 1,
         ic.path_oids || m.roleid
  FROM inherit_chain ic
  JOIN pg_catalog.pg_auth_members m
    ON m.member = ic.current_parent_oid
   AND m.inherit_option IS TRUE
  WHERE ic.depth < 6
    AND NOT (m.roleid = ANY (ic.path_oids))
)
SELECT origin.rolname AS origin_role,
       ic.depth AS hop_depth,
       parent.rolname AS parent_role_at_this_hop,
       (
         SELECT string_agg(r.rolname, ' → ' ORDER BY u.ord)
         FROM unnest(ic.path_oids) WITH ORDINALITY AS u(oid, ord)
         JOIN pg_catalog.pg_roles r ON r.oid = u.oid
       ) AS cadeia_ordenada
FROM inherit_chain ic
JOIN pg_catalog.pg_roles origin ON origin.oid = ic.origin_member_oid
JOIN pg_catalog.pg_roles parent ON parent.oid = ic.current_parent_oid
ORDER BY origin_role, hop_depth, cadeia_ordenada;

-- ========== R16-A3 (PG16+ apenas) ==========
SELECT member.rolname AS member_role,
       parent.rolname AS parent_role,
       m.inherit_option,
       m.set_option,
       m.admin_option
FROM pg_catalog.pg_auth_members m
JOIN pg_catalog.pg_roles member ON member.oid = m.member
JOIN pg_catalog.pg_roles parent ON parent.oid = m.roleid
WHERE m.inherit_option IS FALSE
  AND (
    member.rolname IN ('anon', 'authenticated', 'service_role')
    OR parent.rolname IN ('anon', 'authenticated', 'service_role')
  )
ORDER BY member.rolname, parent.rolname;

-- ============================================================================
-- RAMO PostgreSQL < 16 — executar SOMENTE se R16-A0 NÃO listar inherit_option.
-- NÃO executar R16-A1/A1b/A2/A3 deste arquivo nesse ramo.
-- ============================================================================

-- ========== R16-A1-legacy ==========
SELECT member.rolname AS member_role,
       member.rolinherit AS member_rolinherit,
       parent.rolname AS parent_role,
       parent.rolinherit AS parent_rolinherit,
       m.admin_option,
       member.rolcanlogin AS member_can_login,
       parent.rolcanlogin AS parent_can_login,
       CASE
         WHEN member.rolinherit IS TRUE THEN 'HERANCA_AUTOMATICA_POSSIVEL_NESTA_ARESTA'
         WHEN member.rolinherit IS FALSE THEN 'SEM_HERANCA_AUTO_MEMBER_rolinherit_FALSE'
         ELSE 'REVISAR'
       END AS condicao_heranca_aresta
FROM pg_catalog.pg_auth_members m
JOIN pg_catalog.pg_roles member ON member.oid = m.member
JOIN pg_catalog.pg_roles parent ON parent.oid = m.roleid
WHERE member.rolname IN ('anon', 'authenticated', 'service_role')
   OR parent.rolname IN ('anon', 'authenticated', 'service_role')
ORDER BY parent.rolname, member.rolname;

-- ========== R16-A1-legacy-b ==========
SELECT member.rolname AS member_role,
       member.rolinherit AS member_rolinherit,
       parent.rolname AS parent_role,
       parent.rolinherit AS parent_rolinherit,
       m.admin_option,
       CASE
         WHEN member.rolinherit IS TRUE THEN 'HERANCA_AUTOMATICA_POSSIVEL_NESTA_ARESTA'
         ELSE 'SEM_HERANCA_AUTO_MEMBER_rolinherit_FALSE'
       END AS condicao_heranca_aresta
FROM pg_catalog.pg_auth_members m
JOIN pg_catalog.pg_roles member ON member.oid = m.member
JOIN pg_catalog.pg_roles parent ON parent.oid = m.roleid
ORDER BY parent.rolname, member.rolname;

-- ========== R16-A2-legacy — profundidade máx. 6; member.rolinherit em cada hop ==========
WITH RECURSIVE inherit_chain AS (
  SELECT m.member AS origin_member_oid,
         m.roleid AS current_parent_oid,
         1 AS depth,
         ARRAY[m.member, m.roleid]::oid[] AS path_oids
  FROM pg_catalog.pg_auth_members m
  JOIN pg_catalog.pg_roles member_role ON member_role.oid = m.member
  WHERE member_role.rolinherit IS TRUE
    AND m.member IN (
      SELECT oid FROM pg_catalog.pg_roles
      WHERE rolname IN ('anon', 'authenticated', 'service_role')
    )
  UNION ALL
  SELECT ic.origin_member_oid,
         m.roleid,
         ic.depth + 1,
         ic.path_oids || m.roleid
  FROM inherit_chain ic
  JOIN pg_catalog.pg_auth_members m
    ON m.member = ic.current_parent_oid
  JOIN pg_catalog.pg_roles stepping_member ON stepping_member.oid = m.member
  WHERE stepping_member.rolinherit IS TRUE
    AND ic.depth < 6
    AND NOT (m.roleid = ANY (ic.path_oids))
)
SELECT origin.rolname AS origin_role,
       ic.depth AS hop_depth,
       parent.rolname AS parent_role_at_this_hop,
       (
         SELECT string_agg(r.rolname, ' → ' ORDER BY u.ord)
         FROM unnest(ic.path_oids) WITH ORDINALITY AS u(oid, ord)
         JOIN pg_catalog.pg_roles r ON r.oid = u.oid
       ) AS cadeia_ordenada
FROM inherit_chain ic
JOIN pg_catalog.pg_roles origin ON origin.oid = ic.origin_member_oid
JOIN pg_catalog.pg_roles parent ON parent.oid = ic.current_parent_oid
ORDER BY origin_role, hop_depth, cadeia_ordenada;