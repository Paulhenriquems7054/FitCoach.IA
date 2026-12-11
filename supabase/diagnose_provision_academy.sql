-- Diagnóstico rápido: por que "Falha ao provisionar academia" no Painel Master
-- Execute no SQL Editor e leia as colunas ok / detalhe.

SELECT
  to_regprocedure('public.provision_company_for_platform_super_admin(jsonb)') IS NOT NULL AS rpc_provision_ok,
  to_regprocedure('public.list_companies_for_platform_super_admin()') IS NOT NULL AS rpc_list_companies_ok,
  to_regprocedure('public.update_company_for_platform_super_admin(jsonb)') IS NOT NULL AS rpc_update_company_ok,
  to_regprocedure('public.allocate_unique_join_code_from_name(text)') IS NOT NULL AS rpc_join_alloc_ok,
  to_regprocedure('public.generate_master_code()') IS NOT NULL AS rpc_master_code_ok,
  to_regprocedure('public.current_user_has_platform_role(text)') IS NOT NULL AS rpc_platform_role_ok,
  to_regclass('public.companies') IS NOT NULL AS table_companies_ok,
  to_regclass('public.join_code_events') IS NOT NULL AS table_join_events_ok,
  to_regclass('public.subscription_plans') IS NOT NULL AS table_plans_ok;

-- Se rpc_list_companies_ok = false → Painel Master / Dashboard não listam academias (RLS).
-- Aplique: supabase/migrations/036_list_companies_platform_super_admin.sql

SELECT count(*) AS companies_count FROM public.companies;

SELECT u.email, par.role, par.status
FROM public.platform_admin_roles par
JOIN auth.users u ON u.id = par.user_id
WHERE par.status = 'active'
ORDER BY u.email;

SELECT name, display_name, limits->>'max_licenses' AS max_licenses
FROM public.subscription_plans
WHERE name IN (
  'academy_starter_mini',
  'academy_starter',
  'academy_growth',
  'academy_pro'
)
ORDER BY name;

SELECT column_name
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'companies'
  AND column_name IN ('join_code', 'master_code', 'plan_type', 'max_licenses')
ORDER BY column_name;

-- Se join_code NÃO aparecer na lista acima, execute migrations/035_companies_join_code_minimal.sql