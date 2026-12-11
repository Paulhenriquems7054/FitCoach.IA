-- =============================================================================
-- ONDA 2 — APLICAÇÃO NO HOSTED (somente com janela autorizada)
-- Project Ref: dbugchiwqwnrnnnsszel
--
-- Conteúdo canônico: supabase/migrations/053_user_insert_onde2_hosted_align.sql
-- Pré-requisito: Onda 1 REVOKE aplicado (A43.4 evidência PÓS = false)
--
-- ORDEM: executar o arquivo 053 INTEIRO de uma vez (transação implícita por script)
--        ou copiar seções 1→5 na mesma sessão SQL Editor sem intercalar outros DDL.
-- =============================================================================

-- ========== ONDA2-PRE (READ-ONLY) ==========
SELECT p.oid::regprocedure
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'assert_users_self_service_insert';

SELECT tgname, pg_get_triggerdef(t.oid, true) AS def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users'
  AND NOT t.tgisinternal
  AND t.tgname = 'trg_protect_users_billing_columns';

SELECT policyname, cmd, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users' AND cmd = 'INSERT';


-- ========== ONDA2-APPLY ==========
-- Cole aqui o conteúdo completo de:
--   supabase/migrations/053_user_insert_onde2_hosted_align.sql
-- (evita duplicar 300+ linhas neste roteiro)


-- ========== ONDA2-POST (READ-ONLY) ==========
SELECT EXISTS (
    SELECT 1 FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND p.proname = 'assert_users_self_service_insert'
) AS assert_exists;

SELECT pg_get_triggerdef(t.oid, true) AS protect_trigger_def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users'
  AND t.tgname = 'trg_protect_users_billing_columns'
  AND NOT t.tgisinternal;

SELECT policyname, roles, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'users' AND cmd = 'INSERT';

-- Smoke: cadastro B2C + redeem join (se aplicável) + update_own_profile


-- ========== ONDA2-ROLLBACK (emergência — reabre P0 parcial) ==========
/*
DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
CREATE TRIGGER trg_protect_users_billing_columns
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_users_billing_columns();

DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
CREATE POLICY "Allow insert via auth trigger"
    ON public.users FOR INSERT
    WITH CHECK (true);

-- Restaurar handle_new_user sem GUC: backup pg_get_functiondef anterior
-- DROP FUNCTION assert...
*/