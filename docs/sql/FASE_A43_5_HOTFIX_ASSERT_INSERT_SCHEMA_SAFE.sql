-- ============================================================================
-- FitCoach.IA — Hotfix Hosted: assert_users_self_service_insert schema-safe
-- Sintoma: 42703 record "p_row" has no field "boost_minutes_balance"
-- Causa: Onda 2 (053) referencia colunas que não existem em public.users no Hosted.
-- Efeito: handle_new_user falha no INSERT → órfãos em auth.users sem public.users.
-- Execução: SQL Editor (Hosted) — depois reexecutar bloco DO de reparo do aluno.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.assert_users_self_service_insert(p_row public.users)
RETURNS void
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
    row_j jsonb := to_jsonb(p_row);
BEGIN
    IF p_row.id IS NULL THEN
        RAISE EXCEPTION 'INSERT inválido: id obrigatório';
    END IF;

    IF (row_j ? 'access_blocked')
       AND COALESCE((row_j ->> 'access_blocked')::boolean, false) = true THEN
        RAISE EXCEPTION 'INSERT: access_blocked não permitido no autocadastro';
    END IF;

    IF p_row.gym_role IS NOT NULL AND p_row.gym_role NOT IN ('student') THEN
        RAISE EXCEPTION 'INSERT: gym_role privilegiado não permitido';
    END IF;

    IF p_row.tenant_role IS NOT NULL AND p_row.tenant_role NOT IN ('student') THEN
        RAISE EXCEPTION 'INSERT: tenant_role privilegiado não permitido';
    END IF;

    IF p_row.role IS NOT NULL AND p_row.role NOT IN ('user', 'professional') THEN
        RAISE EXCEPTION 'INSERT: role privilegiada não permitida';
    END IF;

    IF p_row.plan_type IS NOT NULL AND p_row.plan_type <> 'free' THEN
        RAISE EXCEPTION 'INSERT: plan_type deve ser free no autocadastro';
    END IF;

    IF p_row.subscription_status IS NOT NULL
       AND p_row.subscription_status NOT IN ('active', 'inactive') THEN
        RAISE EXCEPTION 'INSERT: subscription_status não permitido no autocadastro';
    END IF;

    IF COALESCE(p_row.voice_daily_limit_seconds, 900) > 900 THEN
        RAISE EXCEPTION 'INSERT: limite de voz elevado não permitido';
    END IF;

    IF COALESCE(p_row.voice_balance_upsell, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;
    IF (row_j ? 'saldo_voz_extra')
       AND COALESCE((row_j ->> 'saldo_voz_extra')::numeric, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;
    IF (row_j ? 'boost_minutes_balance')
       AND COALESCE((row_j ->> 'boost_minutes_balance')::numeric, 0) <> 0 THEN
        RAISE EXCEPTION 'INSERT: créditos não podem ser definidos pelo cliente';
    END IF;

    IF p_row.gym_id IS NOT NULL OR p_row.academy_id IS NOT NULL THEN
        RAISE EXCEPTION 'INSERT: vínculo academia/tenant apenas via RPC confiável';
    END IF;

    IF COALESCE(p_row.is_gym_managed, false) = true THEN
        RAISE EXCEPTION 'INSERT: is_gym_managed não permitido no autocadastro';
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.assert_users_self_service_insert(public.users) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.assert_users_self_service_insert(public.users) FROM anon;
REVOKE ALL ON FUNCTION public.assert_users_self_service_insert(public.users) FROM authenticated;