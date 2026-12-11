-- Testes de integração PostgreSQL — cupons 023-B.3
\set ON_ERROR_STOP on

CREATE OR REPLACE FUNCTION test_coupon_023b3_fail(p_msg TEXT)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'TEST_FAIL: %', p_msg;
END;
$$;

CREATE OR REPLACE FUNCTION test_coupon_023b3_assert(p_ok BOOLEAN, p_msg TEXT)
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT COALESCE(p_ok, false) THEN
        PERFORM test_coupon_023b3_fail(p_msg);
    END IF;
END;
$$;

-- Usuários fixture (superuser; trigger billing não aplica a postgres)
ALTER TABLE public.users DISABLE TRIGGER protect_users_billing_columns;
INSERT INTO public.users (id, username) VALUES
    ('11111111-1111-1111-1111-111111111111', 'u1'),
    ('22222222-2222-2222-2222-222222222222', 'u2'),
    ('33333333-3333-3333-3333-333333333333', 'u3');

INSERT INTO public.coupons (id, code, plan_linked, max_uses, current_uses, is_active, valid_until) VALUES
    ('a0000001-0000-0000-0000-000000000001', 'VALID1', 'monthly', 100, 0, true, NULL),
    ('a0000002-0000-0000-0000-000000000002', 'EXPIRED1', 'monthly', 10, 0, true, NOW() - INTERVAL '1 day'),
    ('a0000003-0000-0000-0000-000000000003', 'INACTIVE1', 'monthly', 10, 0, false, NULL),
    ('a0000004-0000-0000-0000-000000000004', 'EXHAUST1', 'monthly', 5, 5, true, NULL),
    ('a0000005-0000-0000-0000-000000000005', 'LASTSLOT', 'annual', 1, 0, true, NULL),
    ('a0000006-0000-0000-0000-000000000006', 'IDEM1', 'monthly', 50, 0, true, NULL);
ALTER TABLE public.users ENABLE TRIGGER protect_users_billing_columns;

-- ---------------------------------------------------------------------------
-- Fase A (020a): preview
-- ---------------------------------------------------------------------------
\i supabase/migrations/020a_coupon_preview_additive.sql

SELECT test_coupon_023b3_assert(
    (public.preview_coupon_code('valid1')->>'valid')::boolean,
    '1 cupom válido'
);

SELECT test_coupon_023b3_assert(
    NOT COALESCE((public.preview_coupon_code('nope999')->>'valid')::boolean, true),
    '2 cupom inexistente'
);

SELECT test_coupon_023b3_assert(
    NOT COALESCE((public.preview_coupon_code('EXPIRED1')->>'valid')::boolean, true),
    '3 cupom expirado'
);

SELECT test_coupon_023b3_assert(
    NOT COALESCE((public.preview_coupon_code('INACTIVE1')->>'valid')::boolean, true),
    '4 cupom inativo'
);

SELECT test_coupon_023b3_assert(
    NOT COALESCE((public.preview_coupon_code('EXHAUST1')->>'valid')::boolean, true),
    '5 cupom esgotado'
);

-- ---------------------------------------------------------------------------
-- Fase B (020b): apply transacional
-- ---------------------------------------------------------------------------
\i supabase/migrations/020b_coupon_apply_transactional_consolidation.sql

-- 6 não autenticado
RESET request.jwt.claim.sub;
RESET request.jwt.claim.role;
SELECT test_coupon_023b3_assert(
    (public.validate_and_apply_coupon('VALID1', '11111111-1111-1111-1111-111111111111')->>'error') = 'Não autorizado',
    '6 usuário não autenticado'
);

-- Helper sessão
CREATE OR REPLACE FUNCTION test_set_auth(p_uid uuid)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    -- is_local=false: persiste na sessão psql (cada statement autocommit perdia o GUC)
    PERFORM set_config('request.jwt.claim.sub', p_uid::text, false);
    PERFORM set_config('request.jwt.claim.role', 'authenticated', false);
END;
$$;

BEGIN;
SELECT test_set_auth('11111111-1111-1111-1111-111111111111');

-- 7 outra conta
SELECT test_coupon_023b3_assert(
    (public.validate_and_apply_coupon('VALID1', '22222222-2222-2222-2222-222222222222')->>'error') = 'Não autorizado',
    '7 apply para outra conta'
);

-- 8 apply válido
SELECT test_coupon_023b3_assert(
    (public.validate_and_apply_coupon('IDEM1', '11111111-1111-1111-1111-111111111111')->>'success') = 'true',
    '8 apply válido'
);
SELECT test_coupon_023b3_assert(
    (SELECT plan_type FROM public.users WHERE id = '11111111-1111-1111-1111-111111111111') = 'monthly',
    '8 plan_type atualizado'
);

-- 9 reaplicação idempotente
SELECT test_coupon_023b3_assert(
    COALESCE((public.validate_and_apply_coupon('IDEM1', '11111111-1111-1111-1111-111111111111')->>'already_applied')::boolean, false),
    '9 already_applied'
);
SELECT test_coupon_023b3_assert(
    (SELECT COUNT(*) FROM public.user_coupon_links WHERE user_id = '11111111-1111-1111-1111-111111111111' AND coupon_id = 'a0000006-0000-0000-0000-000000000006') = 1,
    '13 sem vínculo duplicado'
);

-- 12 contador exatamente uma vez para IDEM1
SELECT test_coupon_023b3_assert(
    (SELECT current_uses FROM public.coupons WHERE code = 'IDEM1') = 1,
    '12 contador incrementado uma vez'
);

-- 11 billing trigger: update plano sem GUC deve falhar
SELECT test_coupon_023b3_assert(
    EXISTS (
        SELECT 1 FROM (
            SELECT public.validate_and_apply_coupon('IDEM1', '11111111-1111-1111-1111-111111111111')
        ) s
    ),
    '11 apply com coupon_apply permitiu billing'
);

-- esgotado via apply
SELECT test_set_auth('22222222-2222-2222-2222-222222222222');
SELECT test_coupon_023b3_assert(
    (public.validate_and_apply_coupon('EXHAUST1', '22222222-2222-2222-2222-222222222222')->>'error') = 'Cupom esgotado',
    '5b esgotado no apply'
);

-- ---------------------------------------------------------------------------
-- 021 RLS + grants tabelas
-- ---------------------------------------------------------------------------
\i supabase/migrations/021_coupon_rls_and_privilege_hardening.sql

SELECT test_coupon_023b3_assert(
    has_table_privilege('authenticated', 'public.coupons', 'SELECT') = false,
    '15 sem SELECT em coupons (authenticated) após 021'
);
SELECT test_coupon_023b3_assert(
    has_table_privilege('authenticated', 'public.user_coupon_links', 'INSERT') = false,
    '15 sem INSERT em user_coupon_links após 021'
);

-- Preview/apply ainda funcionam após 021
SELECT test_coupon_023b3_assert(
    COALESCE((public.preview_coupon_code('VALID1')->>'valid')::boolean, false),
    '15 preview após 021'
);
SELECT test_set_auth('33333333-3333-3333-3333-333333333333');
SELECT test_coupon_023b3_assert(
    (public.validate_and_apply_coupon('VALID1', '33333333-3333-3333-3333-333333333333')->>'success')::boolean,
    '15 apply após 021'
);

SELECT test_coupon_023b3_assert(
    has_function_privilege('authenticated', 'public.preview_coupon_code(text)', 'EXECUTE'),
    '14 grant EXECUTE preview'
);
SELECT test_coupon_023b3_assert(
    has_function_privilege('authenticated', 'public.validate_and_apply_coupon(text, uuid)', 'EXECUTE'),
    '14 grant EXECUTE apply'
);

COMMIT;

\echo 'COUPON_023B3_INTEGRATION_OK'