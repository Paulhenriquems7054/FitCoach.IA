-- CONSULTAS EXCLUSIVAMENTE READ-ONLY. NÃO EXECUTAR DDL/DML.
-- FitCoach.IA — FASE A43.3 — Fechamento de pendências (A41.1-C, F-EXIST, identidade)
-- Project Ref esperado: dbugchiwqwnrnnnsszel
-- Executar UM bloco por vez no SQL Editor. Colar JSON no relatório A43.3.


-- =============================================================================
-- PROJECT EVIDENCE — Identidade do banco / projeto
-- ======================================================'=======================

-- A43.3-PROJ-01 — Metadados de sessão (registrar executed_at + database_name)
SELECT current_database() AS database_name,
       current_user AS db_user,
       version() AS pg_version,
       now() AS executed_at;

-- A43.3-PROJ-02 — Referência Supabase (comparar com Dashboard → Settings → General)
-- O Reference ID no painel deve ser: dbugchiwqwnrnnnsszel
SELECT current_setting('request.jwt.claim.sub', true) AS jwt_sub_sample,
       current_setting('role', true) AS session_role;


-- =============================================================================
-- GRANTS — Tabela public.users
-- =============================================================================

-- A43.3-GRANT-TBL — Privilégios de tabela (information_schema)
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'users'
ORDER BY grantee, privilege_type;

-- A43.3-GRANT-TBL-ACL — Privilégios via aclexplode (complemento)
SELECT CASE WHEN grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(grantee) END AS grantee,
       privilege_type,
       is_grantable
FROM aclexplode((SELECT relacl FROM pg_class c
                 JOIN pg_namespace n ON n.oid = c.relnamespace
                 WHERE n.nspname = 'public' AND c.relname = 'users'))
ORDER BY grantee, privilege_type;

-- A43.3-GRANT-EFFECTIVE — has_table_privilege por papel alvo
SELECT r.rolname,
       has_table_privilege(r.rolname, 'public.users', 'SELECT') AS sel,
       has_table_privilege(r.rolname, 'public.users', 'INSERT') AS ins,
       has_table_privilege(r.rolname, 'public.users', 'UPDATE') AS upd,
       has_table_privilege(r.rolname, 'public.users', 'DELETE') AS del,
       has_table_privilege(r.rolname, 'public.users', 'TRUNCATE') AS trunc
FROM pg_roles r
WHERE r.rolname IN ('anon', 'authenticated', 'service_role', 'postgres')
ORDER BY r.rolname;


-- =============================================================================
-- COLUMN PRIVILEGES — Colunas prioritárias
-- =============================================================================

-- A43.3-COL-C3 — Existência das colunas (antes de interpretar grants vazios)
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
      'id', 'email', 'role', 'tenant_role', 'gym_role',
      'academy_id', 'gym_id', 'access_blocked',
      'plan_type', 'subscription_status',
      'trial_ends_at', 'subscription_expires_at', 'expiry_date',
      'trial_end_date', 'trial_expires_at',
      'data_permissions', 'security_settings', 'username'
  )
ORDER BY column_name;

-- A43.3-COL-C2 — Grants de coluna (todas as colunas listadas que existirem)
SELECT grantee,
       column_name,
       privilege_type,
       is_grantable
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
  AND column_name IN (
      'id', 'email', 'role', 'tenant_role', 'gym_role',
      'academy_id', 'gym_id', 'access_blocked',
      'plan_type', 'subscription_status',
      'trial_ends_at', 'subscription_expires_at', 'expiry_date',
      'trial_end_date', 'trial_expires_at',
      'data_permissions', 'security_settings', 'username'
  )
ORDER BY column_name, grantee, privilege_type;

-- A43.3-COL-EFFECTIVE — has_column_privilege (amostra por papel)
SELECT col.column_name,
       has_column_privilege('anon', 'public.users', col.column_name, 'SELECT') AS anon_sel,
       has_column_privilege('anon', 'public.users', col.column_name, 'UPDATE') AS anon_upd,
       has_column_privilege('authenticated', 'public.users', col.column_name, 'SELECT') AS auth_sel,
       has_column_privilege('authenticated', 'public.users', col.column_name, 'UPDATE') AS auth_upd
FROM (
    SELECT unnest(ARRAY[
        'id','email','role','tenant_role','gym_role','academy_id','gym_id',
        'access_blocked','plan_type','subscription_status','data_permissions','security_settings'
    ]::text[]) AS column_name
) col
WHERE EXISTS (
    SELECT 1 FROM information_schema.columns c
    WHERE c.table_schema = 'public' AND c.table_name = 'users'
      AND c.column_name = col.column_name
)
ORDER BY col.column_name;


-- =============================================================================
-- FUNCTION EXISTENCE — link_staff e RPCs P0
-- =============================================================================

-- A43.3-F-EXIST — Matriz de existência (inclui link_staff)
WITH targets(proname) AS (
    SELECT unnest(ARRAY[
        'link_staff_company_membership',
        'create_auth_user',
        'insert_user_profile_after_signup',
        'assert_users_self_service_insert'
    ]::text[])
)
SELECT t.proname,
       COUNT(p.oid) AS overload_count,
       string_agg(p.oid::regprocedure::text, ' | ' ORDER BY p.oid::regprocedure::text) AS signatures,
       CASE WHEN COUNT(p.oid) = 0 THEN 'AUSENTE' ELSE 'PRESENTE' END AS hosted_status
FROM targets t
LEFT JOIN pg_proc p
       ON p.pronamespace = 'public'::regnamespace
      AND p.proname = t.proname
GROUP BY t.proname
ORDER BY t.proname;


-- =============================================================================
-- FUNCTION ACL — EXECUTE efetivo
-- =============================================================================

-- A43.3-F-ACL — link_staff + P0 (aclexplode)
SELECT p.oid::regprocedure AS signature,
       p.prosecdef AS security_definer,
       CASE WHEN acl.grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(acl.grantee) END AS grantee,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
CROSS JOIN LATERAL aclexplode(
    COALESCE(p.proacl, acldefault('f', p.proowner))
) acl
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN (
      'link_staff_company_membership',
      'create_auth_user',
      'insert_user_profile_after_signup'
  )
ORDER BY p.proname, signature, grantee;

-- A43.3-F-PRIV — has_function_privilege (substituir assinatura após F-EXIST)
-- SELECT has_function_privilege('anon', 'public.link_staff_company_membership(uuid,text,text)', 'EXECUTE');


-- =============================================================================
-- FUNCTION DEPENDENCIES — Catálogo (sem corpo)
-- =============================================================================

-- A43.3-F-DEP — Objetos referenciados por link_staff (se existir)
SELECT p.oid::regprocedure AS function_signature,
       CASE d.refclassid
           WHEN 'pg_proc'::regclass THEN (
               SELECT rp.proname || '(' || pg_get_function_identity_arguments(rp.oid) || ')'
               FROM pg_proc rp WHERE rp.oid = d.refobjid
           )
           WHEN 'pg_class'::regclass THEN (
               SELECT rn.nspname || '.' || rc.relname
               FROM pg_class rc
               JOIN pg_namespace rn ON rn.oid = rc.relnamespace
               WHERE rc.oid = d.refobjid
           )
           ELSE d.refobjid::text
       END AS referenced_object
FROM pg_proc p
JOIN pg_depend d ON d.objid = p.oid
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'link_staff_company_membership'
  AND d.deptype IN ('n', 'a')
ORDER BY function_signature, referenced_object;


-- =============================================================================
-- SUBSCRIPTION CONSTRAINTS
-- =============================================================================

-- A43.3-SUB-CHECK — CHECK subscription_status e relacionados
SELECT conname, pg_get_constraintdef(oid) AS def
FROM pg_constraint
WHERE conrelid = 'public.users'::regclass
  AND contype = 'c'
  AND (
      pg_get_constraintdef(oid) ILIKE '%subscription%'
      OR pg_get_constraintdef(oid) ILIKE '%plan_type%'
      OR conname ILIKE '%trial%'
  )
ORDER BY conname;


-- =============================================================================
-- RLS — Policies users (complemento grants)
-- =============================================================================

-- A43.3-RLS — Todas as policies em public.users
SELECT policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users'
ORDER BY cmd, policyname;