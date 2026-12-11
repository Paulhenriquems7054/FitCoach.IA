-- ============================================================================
-- FitCoach.IA — Fase 023-B.3: 020-B cupons (CONSOLIDAÇÃO, LOCAL ONLY)
-- NÃO aplicar no Supabase Hosted sem staging/aprovação.
--
-- Pré-requisito: 020a_coupon_preview_additive.sql (+ baseline cupons / 012 apply legada)
-- Pré-requisito de app: frontend que chama validate_and_apply_coupon (couponService).
--
-- Objetivo: apply transacional; único incrementador de current_uses; remove triggers
--   increment_coupon_usage / decrement_coupon_usage após migração do apply.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Remover triggers/funções legadas de contagem (contador só na RPC apply)
-- ---------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trigger_increment_coupon_usage ON public.user_coupon_links;
DROP TRIGGER IF EXISTS trigger_decrement_coupon_usage ON public.user_coupon_links;

DROP FUNCTION IF EXISTS public.increment_coupon_usage();
DROP FUNCTION IF EXISTS public.decrement_coupon_usage();

-- ---------------------------------------------------------------------------
-- 2. validate_and_apply_coupon — transacional, idempotente, contador na RPC
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.validate_and_apply_coupon(
    coupon_code TEXT,
    user_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    caller UUID := auth.uid();
    v_code TEXT := upper(trim(COALESCE(coupon_code, '')));
    coupon_record public.coupons%ROWTYPE;
    link_id UUID;
    updated_rows INTEGER;
    user_plan TEXT;
BEGIN
    IF caller IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Não autorizado');
    END IF;

    IF user_id IS NULL OR caller <> user_id THEN
        RETURN jsonb_build_object('success', false, 'error', 'Não autorizado');
    END IF;

    IF v_code = '' THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom inválido');
    END IF;

    SELECT *
    INTO coupon_record
    FROM public.coupons
    WHERE code = v_code
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não encontrado');
    END IF;

    IF NOT COALESCE(coupon_record.is_active, false) THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não está ativo');
    END IF;

    IF coupon_record.valid_from IS NOT NULL AND coupon_record.valid_from > NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom ainda não está válido');
    END IF;

    IF coupon_record.valid_until IS NOT NULL AND coupon_record.valid_until < NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom expirado');
    END IF;

    -- Idempotência via constraint unique_user_coupon_link
    INSERT INTO public.user_coupon_links (user_id, coupon_id)
    VALUES (caller, coupon_record.id)
    ON CONFLICT ON CONSTRAINT unique_user_coupon_link DO NOTHING
    RETURNING id INTO link_id;

    IF link_id IS NULL THEN
        SELECT u.plan_type INTO user_plan
        FROM public.users u
        WHERE u.id = caller;

        RETURN jsonb_build_object(
            'success', true,
            'already_applied', true,
            'plan', coupon_record.plan_linked,
            'current_plan', user_plan,
            'plan_divergence', (user_plan IS DISTINCT FROM coupon_record.plan_linked),
            'message', 'Cupom já aplicado anteriormente'
        );
    END IF;

    IF coupon_record.current_uses >= coupon_record.max_uses THEN
        RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'Cupom esgotado';
    END IF;

    UPDATE public.coupons
    SET current_uses = current_uses + 1,
        updated_at = NOW()
    WHERE id = coupon_record.id
      AND current_uses < max_uses;

    GET DIAGNOSTICS updated_rows = ROW_COUNT;
    IF updated_rows <> 1 THEN
        RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'Cupom esgotado';
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'coupon_apply', true);
    PERFORM set_config('app.billing_trusted_uid', caller::text, true);

    UPDATE public.users
    SET plan_type = coupon_record.plan_linked,
        subscription_status = 'active',
        updated_at = NOW()
    WHERE id = caller;

    GET DIAGNOSTICS updated_rows = ROW_COUNT;
    IF updated_rows <> 1 THEN
        RAISE EXCEPTION USING ERRCODE = 'P0001', MESSAGE = 'Falha ao atualizar usuário';
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'already_applied', false,
        'plan', coupon_record.plan_linked,
        'message', 'Cupom aplicado com sucesso'
    );
EXCEPTION
    WHEN SQLSTATE 'P0001' THEN
        RETURN jsonb_build_object(
            'success', false,
            'error', SQLERRM
        );
END;
$$;

COMMENT ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) IS
  'Aplica cupom de forma transacional e idempotente. Incrementa current_uses somente em novo vínculo. Respeita GUCs coupon_apply.';

REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM anon;
REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM service_role;
GRANT EXECUTE ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) TO authenticated;