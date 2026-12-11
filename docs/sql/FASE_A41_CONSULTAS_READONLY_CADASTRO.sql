-- ============================================================================
-- FASE A41 — Consultas READ-ONLY: cadastro e provisionamento (Hosted)
-- Project Ref: dbugchiwqwnrnnnsszel (confirmar no Dashboard Supabase)
--
-- REGRAS:
--   • Somente SELECT / catálogo (sem DDL, DML, RPC operacional, GRANT/REVOKE).
--   • Executar um bloco por vez no SQL Editor (role postgres ou leitura).
--   • Antes de colar resultados no relatório A41: remover PII, tokens, hashes,
--     segredos e trechos sensíveis das definições de função se necessário.
--   • O agente NÃO executa estas consultas no Hosted.
--
-- Relacionado: docs/audits/FASE_A41_RECONCILIACAO_FINAL_CADASTRO_HOSTED.md
--              docs/audits/FASE_A40_AUDITORIA_FLUXO_CRIACAO_USUARIOS.md
-- ============================================================================

-- ========== A41-META — Sessão (sem PII) ==========
SELECT current_database() AS database_name,
       current_user AS db_user,
       now() AS executed_at;


-- ========== ETAPA A — Policies RLS em public.users ==========
SELECT schemaname,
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
ORDER BY policyname;

SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND c.relkind IN ('r', 'p');


-- ========== ETAPA B — Triggers em auth.users e public.users ==========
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


-- ========== ETAPA C — Funções de criação e proteção (existência + definição) ==========
-- ATENÇÃO: pg_get_functiondef pode expor lógica longa; sanitizar antes de compartilhar.
SELECT n.nspname AS schema_name,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       p.proacl,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
      'create_auth_user',
      'handle_new_user',
      'insert_user_profile_after_signup',
      'protect_users_billing_columns',
      'update_own_profile',
      'assert_users_self_service_insert',
      'users_row_columns_changed'
  )
ORDER BY p.proname, arguments;


-- ========== ETAPA C (leve) — Existência sem corpo (pré-checagem) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'create_auth_user',
      'handle_new_user',
      'insert_user_profile_after_signup',
      'protect_users_billing_columns',
      'update_own_profile',
      'assert_users_self_service_insert',
      'users_row_columns_changed'
  )
ORDER BY p.proname, arguments;


-- ========== ETAPA D — Privilégios EXECUTE (ACL funções cadastro/provisionamento) ==========
SELECT n.nspname AS schema_name,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       CASE
           WHEN acl.grantee = 0 THEN 'PUBLIC'
           ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN LATERAL aclexplode(
    COALESCE(p.proacl, acldefault('f', p.proowner))
) acl
WHERE n.nspname = 'public'
  AND p.proname IN (
      'create_auth_user',
      'handle_new_user',
      'insert_user_profile_after_signup',
      'protect_users_billing_columns',
      'update_own_profile',
      'assert_users_self_service_insert',
      'redeem_company_join_code',
      'platform_bootstrap_company_owner',
      'current_user_has_platform_role'
  )
ORDER BY p.proname, arguments, grantee, acl.privilege_type;


-- ========== ETAPA E — RPCs vínculo / provisionamento (catálogo + definição) ==========
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'redeem_company_join_code',
      'preview_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'update_company_for_platform_super_admin',
      'get_student_academy_access',
      'get_platform_authorization_context',
      'current_user_has_platform_role',
      'link_staff_company_membership',
      'redeem_master_code'
  )
ORDER BY p.proname, arguments;

-- EXECUTE grants (information_schema — complemento à Etapa D)
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
      'redeem_company_join_code',
      'preview_company_join_code',
      'platform_bootstrap_company_owner',
      'provision_company_for_platform_super_admin',
      'update_company_for_platform_super_admin',
      'get_student_academy_access',
      'get_platform_authorization_context',
      'current_user_has_platform_role',
      'link_staff_company_membership',
      'redeem_master_code'
  )
ORDER BY routine_name, grantee, privilege_type;


-- ========== ETAPA F — Grants tabela public.users ==========
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'users'
ORDER BY grantee, privilege_type;

SELECT grantee,
       column_name,
       privilege_type,
       is_grantable
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'users'
ORDER BY column_name, grantee, privilege_type;

-- Colunas citadas em auditorias (filtro opcional — sem valores de linha)
SELECT grantee,
       column_name,
       privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
      'security_settings',
      'subscription_status',
      'tenant_role',
      'username',
      'data_permissions',
      'gym_role',
      'role',
      'plan_type',
      'academy_id',
      'gym_id'
  )
ORDER BY column_name, grantee, privilege_type;


-- ========== ETAPA G — Constraints em public.users ==========
SELECT con.conname,
       con.contype,
       con.convalidated,
       pg_get_constraintdef(con.oid, true) AS definition
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
ORDER BY con.contype, con.conname;


-- ========== A41-EXTRA — Dependências de create_auth_user (somente catálogo) ==========
SELECT DISTINCT
       d.classid::regclass AS dep_class,
       d.objid,
       d.refobjid::regclass AS referenced
FROM pg_depend d
JOIN pg_proc p ON p.oid = d.objid
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'create_auth_user'
  AND d.deptype IN ('n', 'a')
LIMIT 50;
-- Nota: resultado pode ser vazio; não prova ausência de chamadas externas fora do catálogo.


-- ========== A41-EXTRA — Políticas DELETE em public.users (se existirem) ==========
SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'users'
  AND cmd = 'DELETE';