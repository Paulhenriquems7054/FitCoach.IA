-- Diagnóstico: ativação administrativa (redeem_master_code / claim academia)
-- Execute no SQL Editor do Supabase (pode rodar como postgres / service role).

-- 1) Funções necessárias
SELECT
  to_regprocedure('public.redeem_master_code(text)') AS redeem_master_code,
  to_regprocedure('public._redeem_master_code_apply(uuid,public.companies)') AS apply_helper,
  to_regprocedure('public._master_claim_reserve_attempt(uuid,uuid,uuid)') AS reserve_029,
  to_regprocedure('public.get_pending_company_admin_claim_hint()') AS claim_hint_038;

-- 2) Tabelas auxiliares
SELECT to_regclass('public.master_claim_attempts') AS master_claim_attempts,
       to_regclass('public.company_memberships') AS company_memberships,
       to_regclass('public.join_code_events') AS join_code_events;

-- 3) Academia pendente (ajuste o e-mail)
SELECT id, name, email, owner_id, master_code, join_code, status, expires_at
FROM public.companies
WHERE lower(email) = lower('paulhenriquems7054@gmail.com');

-- 4) Usuário Auth (e-mail confirmado é obrigatório nas migrations 028+)
SELECT id, email, email_confirmed_at, created_at
FROM auth.users
WHERE lower(email) = lower('paulhenriquems7054@gmail.com');

-- 5) Perfil public.users
SELECT id, email, gym_role, tenant_role, gym_id, academy_id
FROM public.users
WHERE lower(email) = lower('paulhenriquems7054@gmail.com');

-- 6) Auditoria de tentativas (só existe após migration 028)
SELECT
  to_regclass('public.master_claim_attempts') IS NOT NULL AS tem_master_claim_attempts,
  CASE
    WHEN to_regclass('public.master_claim_attempts') IS NULL THEN
      'PENDENTE: aplicar 028_master_claim_p1_hardening.sql e depois 029_master_claim_staging_hardening.sql'
    ELSE
      'OK — execute o bloco opcional abaixo (Ctrl+A só nele) para ver tentativas'
  END AS status_auditoria_claim;

/*
-- OPCIONAL (após 028): últimas tentativas de claim — descomente ou rode só este bloco
SELECT outcome, company_id, created_at
FROM public.master_claim_attempts
WHERE actor_user_id = (
  SELECT id FROM auth.users WHERE lower(email) = lower('paulhenriquems7054@gmail.com') LIMIT 1
)
ORDER BY created_at DESC
LIMIT 10;
*/

-- Interpretação rápida:
-- master_claim_attempts NULL na query 2 + tem_master_claim_attempts false → aplicar 027, depois 028, depois 029.
-- redeem_master_code NULL na query 1 → começar em 027 (depende de 022/023b/026 já no banco).
-- reserve_029 NULL na query 1 → aplicar 029.
-- apply_helper NULL na query 1 → aplicar 028 (ou 027+028).
-- Atalho emergência: supabase/scripts/manual_bootstrap_gym_admin.sql (após usuário existir no Auth).