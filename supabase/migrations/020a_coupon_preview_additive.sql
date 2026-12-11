-- ============================================================================
-- FitCoach.IA — Fase 023-B.3: 020-A cupons (ADITIVA, LOCAL ONLY)
-- NÃO aplicar no Supabase Hosted sem staging/aprovação.
--
-- Objetivo: preview e compatibilidade sem alterar apply legado nem triggers
--   de contagem em user_coupon_links.
--
-- Dependências: public.coupons, public.user_coupon_links (baseline cupons);
--   validate_and_apply_coupon da 012 (ou Hosted equivalente) permanece inalterada.
--
-- Seguro aplicar antes do deploy do frontend que usa preview_coupon_code.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 0. Constraint de idempotência (idempotente; prepara 020-B)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF to_regclass('public.user_coupon_links') IS NULL THEN
        RAISE EXCEPTION '020a: public.user_coupon_links ausente — aplicar baseline de cupons antes desta migration';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'unique_user_coupon_link'
          AND conrelid = 'public.user_coupon_links'::regclass
    ) THEN
        ALTER TABLE public.user_coupon_links
            ADD CONSTRAINT unique_user_coupon_link UNIQUE (user_id, coupon_id);
    END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. preview_coupon_code — consulta sem expor campos internos
--    NÃO altera validate_and_apply_coupon nem triggers legados.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.preview_coupon_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    v_code TEXT := upper(trim(COALESCE(p_code, '')));
    v_plan TEXT;
    v_active BOOLEAN;
    v_max INTEGER;
    v_current INTEGER;
    v_from TIMESTAMPTZ;
    v_until TIMESTAMPTZ;
    v_uniform TEXT := 'Código de convite inválido ou indisponível';
BEGIN
    IF v_code = '' THEN
        RETURN jsonb_build_object('valid', false, 'message', v_uniform);
    END IF;

    SELECT c.plan_linked, c.is_active, c.max_uses, c.current_uses, c.valid_from, c.valid_until
    INTO v_plan, v_active, v_max, v_current, v_from, v_until
    FROM public.coupons c
    WHERE c.code = v_code;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('valid', false, 'message', v_uniform);
    END IF;

    IF NOT COALESCE(v_active, false)
        OR v_current >= v_max
        OR (v_from IS NOT NULL AND v_from > NOW())
        OR (v_until IS NOT NULL AND v_until < NOW())
    THEN
        RETURN jsonb_build_object('valid', false, 'message', v_uniform);
    END IF;

    RETURN jsonb_build_object(
        'valid', true,
        'message', 'Código válido',
        'plan', v_plan
    );
END;
$$;

COMMENT ON FUNCTION public.preview_coupon_code(TEXT) IS
  'Preview público controlado de cupom. Não comprova pagamento externo. Não expõe UUID/contadores/Cakto.';

REVOKE ALL ON FUNCTION public.preview_coupon_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.preview_coupon_code(TEXT) TO anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. check_coupon_payment_access — shim legado → preview (sem PII interna)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_coupon_payment_access(coupon_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    preview JSONB;
BEGIN
    preview := public.preview_coupon_code(coupon_code);

    IF COALESCE((preview->>'valid')::boolean, false) THEN
        RETURN jsonb_build_object(
            'success', true,
            'plan_linked', preview->>'plan',
            'message', COALESCE(preview->>'message', 'Código válido')
        );
    END IF;

    RETURN jsonb_build_object(
        'success', false,
        'error', 'CUPOM_INVALIDO',
        'message', COALESCE(preview->>'message', 'Código de convite inválido ou indisponível')
    );
END;
$$;

COMMENT ON FUNCTION public.check_coupon_payment_access(TEXT) IS
  'Compatibilidade legada. Delega a preview_coupon_code; não expõe UUID/Cakto/contadores.';

REVOKE ALL ON FUNCTION public.check_coupon_payment_access(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_coupon_payment_access(TEXT) TO anon, authenticated;