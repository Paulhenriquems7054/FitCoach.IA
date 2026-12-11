-- FitCoach.IA — Verificação de privilégios pós-015 (executar em staging com role adequada)
-- Resultados esperados após 015:
--   authenticated_can_select_table = false
--   authenticated_can_select_activation_code = false
--   anon_can_select_table = false
--   anon_can_select_activation_code = false

SELECT
    has_table_privilege(
        'authenticated',
        'public.student_academy_links',
        'SELECT'
    ) AS authenticated_can_select_table,
    has_column_privilege(
        'authenticated',
        'public.student_academy_links',
        'activation_code',
        'SELECT'
    ) AS authenticated_can_select_activation_code,
    has_table_privilege(
        'anon',
        'public.student_academy_links',
        'SELECT'
    ) AS anon_can_select_table,
    has_column_privilege(
        'anon',
        'public.student_academy_links',
        'activation_code',
        'SELECT'
    ) AS anon_can_select_activation_code,
    has_table_privilege(
        'service_role',
        'public.student_academy_links',
        'SELECT'
    ) AS service_role_can_select_table;

-- Default privileges que reintroduzem SELECT (investigar origem no staging)
SELECT defaclrole::regrole AS grantor,
       defaclnamespace::regnamespace AS schema,
       defaclobjtype AS object_type,
       defaclacl AS default_acl
FROM pg_default_acl
WHERE defaclnamespace = 'public'::regnamespace;

-- Policies atuais (não substituir privilégio SQL; documentação)
SELECT policyname, roles, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'student_academy_links'
ORDER BY policyname;

-- RPC EXECUTE (aluno)
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
      'get_student_academy_access',
      'preview_academy_activation_code',
      'redeem_academy_activation_code',
      'check_available_licenses'
  )
ORDER BY routine_name, grantee;

-- Teste REST documentado (manual, JWT de teste — não executar aqui):
-- GET /rest/v1/student_academy_links?select=id,status          → 401/403
-- GET /rest/v1/student_academy_links?select=activation_code      → 401/403
-- POST /rest/v1/rpc/get_student_academy_access  Body: {}     → 200 (aluno vinculado)
