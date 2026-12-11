-- ============================================================================
-- FASE A43.1 — Consultas READ-ONLY: funções, RPCs, triggers (cadastro Hosted)
-- Project Ref esperado: dbugchiwqwnrnnnsszel
--
-- REGRAS:
--   • Somente SELECT / leitura de catálogo (sem DDL, DML, RPC operacional).
--   • Executar UM bloco por vez no SQL Editor do projeto correto.
--   • Copiar só de "-- ========== A43.1-XXX" até o fim desse bloco (antes do próximo
--     "-- =========="). Não colar dois blocos na mesma execução (erro de sintaxe).
--   • Confirmar visualmente no Dashboard: Settings → General → Reference ID.
--   • Sanitizar definições antes de compartilhar (sem senhas, tokens, PII).
--   • Retorno vazio = objeto ausente ou sem permissão de catálogo (registrar no relatório).
--   • O agente NÃO executa estas consultas no Hosted.
--
-- Relacionado:
--   docs/audits/FASE_A43_1_FECHAMENTO_EVIDENCIAS_HOSTED.md
--   docs/sql/FASE_A41_CONSULTAS_READONLY_CADASTRO.sql
--   docs/sql/FASE_A41_1_CONSULTAS_COMPLEMENTARES_READONLY.sql
-- ============================================================================

-- ========== A43.1-META — Sessão (sem PII) ==========
-- Objetivo: registrar banco, role e horário da coleta.
SELECT current_database() AS database_name,
       current_user AS db_user,
       session_user AS session_user,
       inet_server_addr()::text AS server_addr_hint,
       now() AS executed_at;


-- ========== A43.1-F-EXIST — Matriz de existência (todas as funções alvo) ==========
-- Objetivo: lista o que existe no Hosted antes de pedir definições completas.
WITH targets(proname) AS (
    SELECT unnest(ARRAY[
        'platform_bootstrap_company_owner',
        'preview_company_join_code',
        'provision_company_for_platform_super_admin',
        'redeem_company_join_code',
        'redeem_master_code',
        'get_platform_authorization_context',
        'get_student_academy_access',
        'current_user_has_platform_role',
        'create_auth_user',
        'insert_user_profile_after_signup',
        'handle_new_user',
        'assert_users_self_service_insert',
        'protect_users_billing_columns',
        'update_own_profile',
        '_redeem_master_code_apply',
        'link_staff_company_membership'
    ]::text[])
)
SELECT t.proname,
       COUNT(p.oid) AS overload_count,
       CASE WHEN COUNT(p.oid) = 0 THEN 'AUSENTE' ELSE 'PRESENTE' END AS hosted_status
FROM targets t
LEFT JOIN pg_proc p
       ON p.pronamespace = 'public'::regnamespace
      AND p.proname = t.proname
GROUP BY t.proname
ORDER BY t.proname;


-- ========== A43.1-F-META — Metadados (assinatura, owner, SD, search_path) ==========
-- Objetivo: inventário sem corpo (rápido).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_catalog.format_type(p.prorettype, NULL) AS return_type,
       l.lanname AS language,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       p.oid::regprocedure AS regprocedure
FROM pg_proc p
JOIN pg_language l ON l.oid = p.prolang
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'platform_bootstrap_company_owner',
      'preview_company_join_code',
      'provision_company_for_platform_super_admin',
      'redeem_company_join_code',
      'redeem_master_code',
      'get_platform_authorization_context',
      'get_student_academy_access',
      'current_user_has_platform_role',
      'create_auth_user',
      'insert_user_profile_after_signup',
      'handle_new_user',
      'assert_users_self_service_insert',
      'protect_users_billing_columns',
      'update_own_profile',
      '_redeem_master_code_apply',
      'link_staff_company_membership'
  )
ORDER BY p.proname, arguments;


-- ========== A43.1-F-DEF — Definições completas (sanitizar antes de colar) ==========
-- Objetivo: corpo integral para reconciliação com migrations locais.
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'platform_bootstrap_company_owner',
      'preview_company_join_code',
      'provision_company_for_platform_super_admin',
      'redeem_company_join_code',
      'redeem_master_code',
      'get_platform_authorization_context',
      'get_student_academy_access',
      'current_user_has_platform_role',
      'create_auth_user',
      'insert_user_profile_after_signup',
      'handle_new_user',
      'assert_users_self_service_insert',
      'protect_users_billing_columns',
      'update_own_profile',
      '_redeem_master_code_apply',
      'link_staff_company_membership'
  )
ORDER BY p.proname, arguments;


-- ========== A43.1-F-ACL — EXECUTE via aclexplode ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       CASE
           WHEN acl.grantee = 0 THEN 'PUBLIC'
           ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
CROSS JOIN LATERAL aclexplode(
    COALESCE(p.proacl, acldefault('f', p.proowner))
) acl
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'platform_bootstrap_company_owner',
      'preview_company_join_code',
      'provision_company_for_platform_super_admin',
      'redeem_company_join_code',
      'redeem_master_code',
      'get_platform_authorization_context',
      'get_student_academy_access',
      'current_user_has_platform_role',
      'create_auth_user',
      'insert_user_profile_after_signup',
      'handle_new_user',
      'assert_users_self_service_insert',
      'protect_users_billing_columns',
      'update_own_profile',
      '_redeem_master_code_apply',
      'link_staff_company_membership'
  )
ORDER BY p.proname, arguments, grantee, privilege_type;


-- ========== A43.1-F-ROUTINE-PRIVS — information_schema (complemento ACL) ==========
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
      'platform_bootstrap_company_owner',
      'preview_company_join_code',
      'provision_company_for_platform_super_admin',
      'redeem_company_join_code',
      'redeem_master_code',
      'get_platform_authorization_context',
      'get_student_academy_access',
      'current_user_has_platform_role',
      'create_auth_user',
      'insert_user_profile_after_signup',
      'handle_new_user',
      'assert_users_self_service_insert',
      'protect_users_billing_columns',
      'update_own_profile',
      'link_staff_company_membership'
  )
ORDER BY routine_name, grantee, privilege_type;


-- ========== A43.1-INSPECT-INSERT-RPC — Sinais estáticos em insert_user_profile_after_signup ==========
-- Objetivo: respostas objetivas sem EXECUTAR a RPC (análise do corpo no catálogo).
-- Se AUSENTE no A43.1-F-EXIST, este bloco retorna 0 linhas.
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_functiondef(p.oid) ILIKE '%auth.uid()%' AS body_mentions_auth_uid,
       pg_get_functiondef(p.oid) ILIKE '%p_user_id%' AS body_mentions_p_user_id,
       pg_get_functiondef(p.oid) ILIKE '%p_user_id% = %auth.uid()%' AS body_has_uid_equality_check,
       pg_get_functiondef(p.oid) ILIKE '%auth.users%' AS body_mentions_auth_users,
       pg_get_functiondef(p.oid) ILIKE '%tenant_role%' AS body_mentions_tenant_role,
       pg_get_functiondef(p.oid) ILIKE '%gym_role%' AS body_mentions_gym_role,
       pg_get_functiondef(p.oid) ILIKE '%ai_subscription%' AS body_mentions_ai_subscription,
       pg_get_functiondef(p.oid) ILIKE '%access_blocked%' AS body_mentions_access_blocked,
       pg_get_functiondef(p.oid) ILIKE '%p_user_data%' AS body_mentions_p_user_data
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'insert_user_profile_after_signup'
ORDER BY arguments;


-- ========== A43.1-INSPECT-ASSERT — Sinais estáticos em assert_users_self_service_insert ==========
-- (Bloco isolado: 0 linhas = função ausente no Hosted.)
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS search_path_config,
       pg_get_functiondef(p.oid) ILIKE '%auth.uid()%' AS body_mentions_auth_uid,
       pg_get_functiondef(p.oid) ILIKE '%tenant_role%' AS checks_tenant_role,
       pg_get_functiondef(p.oid) ILIKE '%gym_role%' AS checks_gym_role,
       pg_get_functiondef(p.oid) ILIKE '%plan_type%' AS checks_plan_type,
       pg_get_functiondef(p.oid) ILIKE '%subscription_status%' AS checks_subscription_status,
       pg_get_functiondef(p.oid) ILIKE '%gym_id%' AS checks_gym_id,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'assert_users_self_service_insert'
ORDER BY arguments;


-- ========== A43.1-INSPECT-PROTECT — Trigger function: INSERT branch e assert ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_functiondef(p.oid) ILIKE '%TG_OP%INSERT%' AS has_insert_branch,
       pg_get_functiondef(p.oid) ILIKE '%assert_users_self_service_insert%' AS calls_assert,
       pg_get_functiondef(p.oid) ILIKE '%auth_profile_provision%' AS mentions_auth_profile_provision,
       pg_get_functiondef(p.oid) ILIKE '%redeem_join%' AS mentions_redeem_join,
       pg_get_functiondef(p.oid) ILIKE '%trusted_user_provision%' AS mentions_trusted_user_provision
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'protect_users_billing_columns';


-- ========== A43.1-CALLERS — Funções que referenciam assert ou insert_user_profile ==========
SELECT p.proname AS caller_function,
       pg_get_function_identity_arguments(p.oid) AS caller_args,
       CASE
           WHEN pg_get_functiondef(p.oid) ILIKE '%assert_users_self_service_insert%' THEN true
           ELSE false
       END AS refs_assert,
       CASE
           WHEN pg_get_functiondef(p.oid) ILIKE '%insert_user_profile_after_signup%' THEN true
           ELSE false
       END AS refs_insert_rpc
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND (
      pg_get_functiondef(p.oid) ILIKE '%assert_users_self_service_insert%'
      OR pg_get_functiondef(p.oid) ILIKE '%insert_user_profile_after_signup%'
  )
ORDER BY p.proname, caller_args;


-- ========== A43.1-TRG — Triggers em auth.users e public.users ==========
SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       t.tgname AS trigger_name,
       t.tgenabled AS enabled_state,
       pg_get_triggerdef(t.oid, true) AS trigger_definition,
       pn.nspname AS function_schema,
       p.proname AS function_name,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS function_owner,
       p.proconfig AS function_config
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_proc p ON p.oid = t.tgfoid
JOIN pg_namespace pn ON pn.oid = p.pronamespace
WHERE NOT t.tgisinternal
  AND (
      (n.nspname = 'auth' AND c.relname = 'users')
      OR (n.nspname = 'public' AND c.relname = 'users')
  )
ORDER BY n.nspname, c.relname, t.tgname;


-- ========== A43.1-TRG-QA — Respostas objetivas (derivadas do catálogo) ==========
-- Objetivo: fechar checklist §7 do relatório A43.1 a partir de trigger_definition.
WITH trg AS (
    SELECT n.nspname AS schema_name,
           c.relname AS table_name,
           t.tgname AS trigger_name,
           t.tgenabled,
           pg_get_triggerdef(t.oid, true) AS trigger_definition,
           p.proname AS function_name
    FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_proc p ON p.oid = t.tgfoid
    WHERE NOT t.tgisinternal
      AND (
          (n.nspname = 'auth' AND c.relname = 'users')
          OR (n.nspname = 'public' AND c.relname = 'users')
      )
)
SELECT 'handle_new_user_on_auth_insert' AS check_id,
       EXISTS (
           SELECT 1 FROM trg
           WHERE schema_name = 'auth' AND table_name = 'users'
             AND function_name = 'handle_new_user'
             AND trigger_definition ILIKE '%AFTER INSERT%'
       ) AS result_yes_no
UNION ALL
SELECT 'public_users_before_insert_trigger',
       EXISTS (
           SELECT 1 FROM trg
           WHERE schema_name = 'public' AND table_name = 'users'
             AND trigger_definition ILIKE '%BEFORE INSERT%'
       )
UNION ALL
SELECT 'protect_billing_only_update',
       EXISTS (
           SELECT 1 FROM trg
           WHERE schema_name = 'public' AND table_name = 'users'
             AND function_name = 'protect_users_billing_columns'
             AND trigger_definition ILIKE '%BEFORE UPDATE%'
             AND trigger_definition NOT ILIKE '%BEFORE INSERT%'
             AND trigger_definition NOT ILIKE '%INSERT OR UPDATE%'
       )
UNION ALL
SELECT 'protect_billing_insert_or_update',
       EXISTS (
           SELECT 1 FROM trg
           WHERE schema_name = 'public' AND table_name = 'users'
             AND function_name = 'protect_users_billing_columns'
             AND (trigger_definition ILIKE '%INSERT OR UPDATE%' OR trigger_definition ILIKE '%BEFORE INSERT OR UPDATE%')
       );


-- ========== A43.1-CONSTRAINTS — CHECK em colunas sensíveis de public.users ==========
-- Objetivo: limites que complementam análise de insert_user_profile (somente catálogo).
SELECT con.conname AS constraint_name,
       con.contype AS constraint_type,
       pg_get_constraintdef(con.oid, true) AS constraint_def
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'users'
  AND con.contype IN ('c', 'f', 'p', 'u')
ORDER BY con.contype, con.conname;


-- ========== A43.1-COLUMNS — Colunas citadas na análise insert (existência no Hosted) ==========
SELECT column_name,
       data_type,
       is_nullable,
       column_default IS NOT NULL AS has_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
      'role', 'tenant_role', 'gym_role', 'plan_type', 'subscription_status',
      'ai_subscription_status', 'access_blocked', 'expiry_date',
      'voice_daily_limit_seconds', 'academy_id', 'academias_id', 'gym_id'
  )
ORDER BY column_name;


-- ========== A43.1-DEPEND — Dependências pg_depend (funções alvo → outros objetos) ==========
SELECT DISTINCT
       p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       CASE refclassid
           WHEN 'pg_proc'::regclass THEN (
               SELECT rp.proname || '(' || pg_get_function_identity_arguments(rp.oid) || ')'
               FROM pg_proc rp
               WHERE rp.oid = d.refobjid
           )
           WHEN 'pg_class'::regclass THEN (
               SELECT rn.nspname || '.' || rc.relname
               FROM pg_class rc
               JOIN pg_namespace rn ON rn.oid = rc.relnamespace
               WHERE rc.oid = d.refobjid
           )
           ELSE d.refobjid::text
       END AS referenced_object,
       d.deptype
FROM pg_proc p
JOIN pg_depend d ON d.objid = p.oid
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'platform_bootstrap_company_owner',
      'redeem_company_join_code',
      'redeem_master_code',
      'provision_company_for_platform_super_admin',
      'handle_new_user',
      'protect_users_billing_columns',
      'insert_user_profile_after_signup'
  )
  AND d.deptype IN ('n', 'a')
ORDER BY function_name, arguments, referenced_object;


-- ========== A43.1-POLICIES — INSERT em public.users (contexto cadastro) ==========
SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
  AND cmd = 'INSERT'
ORDER BY policyname;