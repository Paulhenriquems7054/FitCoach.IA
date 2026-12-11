-- Por que o claim retorna "código inválido" (029 mascara detalhes)?
-- SQL Editor Supabase: ajuste os literais abaixo se precisar.

-- Academia + códigos (copie master_code EXATO da coluna Admin do Painel Master)
SELECT
  c.id,
  c.name,
  lower(trim(c.email)) AS email_admin,
  c.owner_id,
  c.status,
  c.master_code,
  upper(trim(c.master_code)) AS master_norm,
  c.join_code,
  (c.expires_at IS NOT NULL AND c.expires_at <= now()) AS expirada
FROM public.companies c
WHERE lower(trim(c.email)) = lower('paulhenriquems7054@gmail.com')
ORDER BY c.created_at DESC;

-- O código ACADEMIA-E9C bate com alguma academia ativa? (troque se usou outro no formulário)
SELECT id, name, master_code, email
FROM public.companies
WHERE master_code = upper(trim('ACADEMIA-E9C'))
  AND status = 'active';

-- Auth vs companies (mesma regra do hint e do redeem)
SELECT
  au.id AS auth_id,
  lower(trim(au.email)) AS auth_email,
  au.email_confirmed_at IS NOT NULL AS email_ok,
  c.id AS company_id,
  lower(trim(c.email)) AS company_email,
  lower(trim(au.email)) = lower(trim(c.email)) AS emails_batem,
  c.owner_id
FROM auth.users au
LEFT JOIN public.companies c
  ON lower(trim(c.email)) = lower(trim(au.email)) AND c.status = 'active'
WHERE lower(trim(au.email)) = lower('paulhenriquems7054@gmail.com');

-- Perfil public.users (obrigatório para company_memberships FK)
SELECT
  au.id AS auth_id,
  (pu.id IS NOT NULL) AS tem_public_users,
  pu.email AS public_email
FROM auth.users au
LEFT JOIN public.users pu ON pu.id = au.id
WHERE lower(trim(au.email)) = lower('paulhenriquems7054@gmail.com');

-- Pré-requisitos técnicos
SELECT
  to_regclass('public.join_code_events')::text AS join_code_events,
  to_regclass('public.company_memberships')::text AS company_memberships,
  to_regprocedure('public.ensure_public_user_profile_from_auth(uuid)')::text AS ensure_profile_041,
  EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'academias_id'
  ) AS users_tem_academias_id;

-- Últimas tentativas (outcome = causa real)
SELECT a.outcome, a.company_id, a.created_at
FROM public.master_claim_attempts a
WHERE a.actor_user_id = '4af9a6d9-2bdc-4bf4-bf2a-2e523a14f83a'
ORDER BY a.created_at DESC
LIMIT 10;

-- outcome:
-- master_invalid_code      → master errado (muito comum: código de alunos join_code)
-- master_email_mismatch    → e-mail do login ≠ companies.email
-- master_claim_failed      → erro SQL: company_memberships null → 040; senão 039
-- master_claim_ok          → sucesso