-- DOCUMENTO DE PLANEJAMENTO. NÃO EXECUTAR NO SUPABASE HOSTED.
-- FitCoach.IA — FASE A43.2 — SQL proposto (staging primeiro; produção só com GO explícito)
-- Ref Hosted: dbugchiwqwnrnnnsszel
-- Origem lógica: supabase/migrations/017_*, 018_user_insert_privilege_hardening.sql, 032/046 (protect)
--
-- IMPORTANTE:
-- 1) Validar assinaturas exatas (overload) antes de REVOKE/GRANT.
-- 2) Não aplicar Onda 2.3 (trigger INSERT) antes de assert + handle_new_user (2.1 + 2.2).
-- 3) Ajustar assert subscription_status para Hosted (sem valor 'trial' no CHECK).
-- 4) Este arquivo NÃO substitui migrations versionadas; use como roteiro de apply/rollback.


-- =============================================================================
-- PARTE A — CONSULTAS READ-ONLY DE VALIDAÇÃO (permitidas em análise; rodar 1 bloco)
-- =============================================================================

-- A43.2-VAL-01 — Assinaturas das funções P0
SELECT p.oid::regprocedure AS signature,
       p.prosecdef AS security_definer,
       r.rolname AS owner
FROM pg_proc p
JOIN pg_roles r ON r.oid = p.proowner
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN ('create_auth_user', 'insert_user_profile_after_signup')
ORDER BY p.proname, signature;

-- A43.2-VAL-02 — Privilégios EXECUTE efetivos
SELECT grantee, privilege_type, routine_name,
       string_agg(DISTINCT specific_name, ', ') AS specific_names
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN ('create_auth_user', 'insert_user_profile_after_signup')
GROUP BY grantee, privilege_type, routine_name
ORDER BY routine_name, grantee;

-- A43.2-VAL-03 — has_function_privilege (exemplo: trocar assinatura após VAL-01)
-- SELECT has_function_privilege('anon', 'public.create_auth_user(text,text,jsonb)', 'EXECUTE');

-- A43.2-VAL-04 — Trigger em public.users
SELECT tgname, pg_get_triggerdef(t.oid, true) AS def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users' AND NOT t.tgisinternal;

-- A43.2-VAL-05 — Policies INSERT users
SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users' AND cmd = 'INSERT';

-- A43.2-VAL-06 — Existência assert
SELECT p.oid::regprocedure
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'assert_users_self_service_insert';

-- A43.2-VAL-07 — CHECK subscription_status
SELECT conname, pg_get_constraintdef(oid)
FROM pg_constraint
WHERE conrelid = 'public.users'::regclass AND contype = 'c'
  AND pg_get_constraintdef(oid) ILIKE '%subscription_status%';


-- =============================================================================
-- ONDA 1 — NEUTRALIZAÇÃO (REVOKE EXECUTE) — NÃO EXECUTAR SEM STAGING
-- =============================================================================

-- Passo 1: copiar assinatura exata de A43.2-VAL-01.
-- Passo 2: para CADA oid retornado, revogar de PUBLIC, anon, authenticated.

/*
-- Exemplo (ajustar assinatura conforme VAL-01):

REVOKE ALL ON FUNCTION public.create_auth_user(text, text, jsonb) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_auth_user(text, text, jsonb) FROM anon;
REVOKE ALL ON FUNCTION public.create_auth_user(text, text, jsonb) FROM authenticated;

REVOKE ALL ON FUNCTION public.insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone) FROM anon;
REVOKE ALL ON FUNCTION public.insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone) FROM authenticated;

-- Opcional endurecimento superfície (não executar trigger via PostgREST):
-- REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;

-- Manter EXECUTE para postgres / service_role conforme dependências de seed e Edge.
*/

-- Pós-condição Onda 1: reexecutar A43.2-VAL-02 e testes PostgREST T-12/T-13 (plano A43.2).


-- =============================================================================
-- ONDA 2.1 — assert_users_self_service_insert
-- Fonte: supabase/migrations/018_user_insert_privilege_hardening.sql
-- AJUSTE HOSTED: na linha subscription_status, usar apenas ('active') ou ('active','inactive')
--                 — não incluir 'trial' até migration CHECK comercial aprovada.
-- =============================================================================

/*
-- Copiar CREATE OR REPLACE FUNCTION public.assert_users_self_service_insert(...)
-- integralmente de 018 com o ajuste subscription_status acima.
-- Não GRANT EXECUTE a anon/authenticated.
*/


-- =============================================================================
-- ONDA 2.2 — handle_new_user com GUC auth_profile_provision
-- Fonte: trecho handle_new_user em 018 (set_config + INSERT free/active/user)
-- =============================================================================

/*
-- CREATE OR REPLACE FUNCTION public.handle_new_user() ... SECURITY DEFINER ...
--   PERFORM set_config('app.trusted_billing_mutation', 'auth_profile_provision', true);
--   PERFORM set_config('app.billing_trusted_uid', NEW.id::text, true);
--   INSERT INTO public.users (...) VALUES (..., 'free', 'active', ..., 'user', ...);
-- Recriar trigger on_auth_user_created em auth.users se necessário (018).
*/


-- =============================================================================
-- ONDA 2.3 — protect_users_billing_columns + trigger INSERT OR UPDATE
-- Pré-requisito: assert existente (VAL-06) + handle_new_user com GUC deployado.
-- Corpo UPDATE: preferir baseline Hosted atual (046) fundindo ramo INSERT de 018.
-- =============================================================================

/*
-- CREATE OR REPLACE FUNCTION public.protect_users_billing_columns() ...
-- DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
-- CREATE TRIGGER trg_protect_users_billing_columns
--     BEFORE INSERT OR UPDATE ON public.users
--     FOR EACH ROW
--     EXECUTE FUNCTION public.protect_users_billing_columns();
*/


-- =============================================================================
-- ONDA 2.4 — Policy INSERT restritiva
-- =============================================================================

/*
DROP POLICY IF EXISTS "Allow insert via auth trigger" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;

CREATE POLICY "Users can insert own profile"
    ON public.users
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = id);
*/


-- =============================================================================
-- ONDA 3 (OPCIONAL PÓS-INSERT) — ACL join / preview
-- Não misturar com Onda 2; tratar após cadastro estável.
-- =============================================================================

/*
REVOKE ALL ON FUNCTION public.preview_company_join_code(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.redeem_company_join_code(text) FROM PUBLIC, anon;
-- GRANT EXECUTE ... TO authenticated;  -- somente se corpo RPC exigir auth
*/


-- =============================================================================
-- ONDA 4 (OPCIONAL) — Remover RPC legada após período de monitoramento
-- =============================================================================

/*
DROP FUNCTION IF EXISTS public.insert_user_profile_after_signup(
    uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone
);
-- create_auth_user: preferir DROP após confirmar zero dependência operacional;
-- alternativa manter só para postgres com REVOKE já aplicado na Onda 1.
*/


-- =============================================================================
-- GRANTS / COLUNA (PENDENTE EVIDÊNCIA A41.1-C) — NÃO INVENTAR REVOKE
-- =============================================================================

-- Após paste A41.1-C1/C2, gerar REVOKE COLUMN específicos para:
-- role, tenant_role, gym_role, plan_type, subscription_status,
-- data_permissions, security_settings, access_blocked, ...
-- Reconciliar com RLS UPDATE e trigger protect_*.


-- =============================================================================
-- ROLLBACK — usar só em staging ou emergência documentada
-- =============================================================================

/*
-- RB-O1 — Reverter Onda 1 (REABRE RISCO P0 — requer aprovação explícita):

GRANT EXECUTE ON FUNCTION public.create_auth_user(text, text, jsonb) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.insert_user_profile_after_signup(...) TO anon, authenticated;

-- RB-O2 — Reverter trigger para só UPDATE (estado Hosted A43.1):

DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
CREATE TRIGGER trg_protect_users_billing_columns
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_users_billing_columns();

-- RB-O3 — Reverter policy INSERT permissiva (REABRE P0):

DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
CREATE POLICY "Allow insert via auth trigger"
    ON public.users FOR INSERT
    WITH CHECK (true);

-- RB-O4 — Remover assert (somente se trigger INSERT removido antes):

DROP FUNCTION IF EXISTS public.assert_users_self_service_insert(public.users);

-- RB-O5 — handle_new_user versão 007 (sem GUC): restaurar de backup pg_get_functiondef
*/


-- =============================================================================
-- FIM — Documento de planejamento A43.2
-- =============================================================================