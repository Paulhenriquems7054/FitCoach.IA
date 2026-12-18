-- ============================================================================
-- MASTER-03.5 — Consultas READ-ONLY pós-apply (055→059)
-- Executar no SQL Editor APÓS migrations aplicadas. Sem INSERT/UPDATE/DDL.
-- Não logar PII completa nos relatórios de homologação.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Catálogo: funções do pacote Master operacional
-- ----------------------------------------------------------------------------
SELECT p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'check_company_operational_access',
    '_user_may_query_company_operational_access',
    'company_requires_explicit_master_release',
    'company_effective_access_granted_at',
    'is_company_payment_allowed'
  )
ORDER BY 1;

-- Esperado: check_company_operational_access(uuid) com security_definer = true
-- Esperado: _user_may_query_company_operational_access(uuid, uuid) presente (helper 059)

-- ----------------------------------------------------------------------------
-- 2. GRANTs da RPC pública vs helper interno
-- ----------------------------------------------------------------------------
SELECT routine_name,
       grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'check_company_operational_access',
    '_user_may_query_company_operational_access'
  )
ORDER BY routine_name, grantee;

-- Esperado:
--   check_company_operational_access → EXECUTE para authenticated, service_role
--   _user_may_query_company_operational_access → SEM grant para authenticated/anon

-- ----------------------------------------------------------------------------
-- 3. Comentário da função (confirma versão 059)
-- ----------------------------------------------------------------------------
SELECT obj_description(
  'public.check_company_operational_access(uuid)'::regprocedure,
  'pg_proc'
) AS check_rpc_comment;

-- Esperado: texto contendo MASTER-03.5 e retorno mínimo

-- ----------------------------------------------------------------------------
-- 4. Resposta mínima — inspeção do corpo (heurística, sem expor SQL completo)
-- ----------------------------------------------------------------------------
SELECT strpos(pg_get_functiondef(p.oid), 'commercial_kind') = 0 AS body_omits_commercial_kind,
       strpos(pg_get_functiondef(p.oid), 'subscription_id') > 0 AS still_checks_subscription_internally,
       strpos(pg_get_functiondef(p.oid), 'subscription_period_unknown') > 0 AS has_period_unknown_code,
       strpos(pg_get_functiondef(p.oid), '_user_may_query_company_operational_access') > 0 AS has_tenant_gate
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'check_company_operational_access';

-- Esperado: body_omits_commercial_kind = true; has_tenant_gate = true; has_period_unknown_code = true

-- ----------------------------------------------------------------------------
-- 5. Tabelas do pacote 055–057 (existência)
-- ----------------------------------------------------------------------------
SELECT to_regclass('public.company_payment_records') IS NOT NULL AS has_payment_records,
       to_regclass('public.company_contract_events') IS NOT NULL AS has_contract_events;

-- ----------------------------------------------------------------------------
-- 6. Amostra: empresa com subscription_id e período NULL (diagnóstico V-04)
--    Somente contagem; não alterar dados.
-- ----------------------------------------------------------------------------
SELECT count(*) AS companies_subscription_without_period_end
FROM public.companies c
JOIN public.user_subscriptions us ON us.id = c.subscription_id
WHERE c.subscription_id IS NOT NULL
  AND us.current_period_end IS NULL;

-- Se count > 0, usuários autorizados devem ver code subscription_period_unknown ao consultar RPC.

-- ----------------------------------------------------------------------------
-- 7. Teste funcional com JWT simulado (opcional — SQL Editor como postgres)
--    Substituir placeholders antes de executar.
-- ----------------------------------------------------------------------------
-- :test_uid     = UUID de usuário de teste (sem vínculo com :test_company_id)
-- :test_company = UUID de empresa existente
-- :linked_uid   = aluno ou staff vinculado à mesma empresa

/*
SELECT set_config('role', 'authenticated', true);
SELECT set_config('request.jwt.claim.role', 'authenticated', true);

-- 7a) Sem vínculo → forbidden
SELECT set_config('request.jwt.claim.sub', '<test_uid_sem_vinculo>', true);
SELECT public.check_company_operational_access('<test_company_id>'::uuid);

-- 7b) Com vínculo → operational_ok ou código operacional (não forbidden)
SELECT set_config('request.jwt.claim.sub', '<linked_uid>', true);
SELECT public.check_company_operational_access('<test_company_id>'::uuid);

-- 7c) UUID aleatório sem permissão → forbidden (anti-enumeração)
SELECT set_config('request.jwt.claim.sub', '<test_uid_sem_vinculo>', true);
SELECT public.check_company_operational_access('00000000-0000-4000-8000-000000000099'::uuid);

RESET ALL;
*/

-- ----------------------------------------------------------------------------
-- 8. Confirmar que helper não é invocável pelo role authenticated
-- ----------------------------------------------------------------------------
-- Executar separadamente se tiver role authenticated no ambiente local:
-- SET ROLE authenticated;
-- SELECT public._user_may_query_company_operational_access(auth.uid(), '<uuid>'::uuid);
-- (deve falhar com permission denied)