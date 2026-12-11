-- FitCoach.IA — Inventário e smoke RLS (014) — executar apenas em STAGING com tokens de teste.
-- NÃO executar em produção com dados reais sem isolamento.

-- ---------------------------------------------------------------------------
-- Inventário de policies (Hosted pode ter nomes extras não versionados)
-- ---------------------------------------------------------------------------
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('academy_subscriptions', 'student_academy_links')
ORDER BY tablename, policyname;

-- Privilégios de tabela/coluna
SELECT grantee, table_name, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name = 'academy_subscriptions';

SELECT grantee, table_name, column_name, privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'student_academy_links'
  AND column_name = 'activation_code';

-- EXECUTE nas RPCs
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

-- ---------------------------------------------------------------------------
-- Cenários (substituir tokens JWT de teste nos clientes REST)
-- ---------------------------------------------------------------------------
-- [1] authenticated vinculado: GET get_student_academy_access → sem activation_code
-- [2] authenticated: GET student_academy_links?select=* → 403 (015: sem privilégio SELECT na tabela)
-- [3] authenticated: GET academy_subscriptions → 0 linhas ou 403
-- [4] authenticated outro aluno: id academia A → 0 linhas
-- [5] anon: POST rpc/get_student_academy_activation → 401/403
-- [6] authenticated: POST student_academy_links INSERT → RLS violation
-- [7–8] resgate concorrente última licença — dois workers, um exhausted
