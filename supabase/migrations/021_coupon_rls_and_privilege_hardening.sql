-- ============================================================================
-- FitCoach.IA — Fase 023-B.3: RLS e privilégios mínimos de cupons (LOCAL ONLY)
-- NÃO aplicar no Supabase Hosted sem staging/aprovação.
--
-- Pré-requisitos: 020a_coupon_preview_additive.sql + 020b_coupon_apply_transactional_consolidation.sql
-- Pré-requisito de app: frontend sem SELECT/INSERT direto em coupons / user_coupon_links
--   (services/couponService.ts + authFlowService migrados).
-- Aplicar 021 somente após 020-B e smoke de apply/preview em staging.
--
-- NÃO habilita FORCE ROW LEVEL SECURITY (owner/SECURITY DEFINER continua
--   operando sem FORCE; análise específica pendente se necessário).
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Tabelas: revogar acesso direto de clientes + habilitar RLS sem policy pública
-- ---------------------------------------------------------------------------

-- coupons: sem policy de leitura pública; acesso via preview_coupon_code / apply RPC
ALTER TABLE public.coupons ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.coupons FROM PUBLIC;
REVOKE ALL ON TABLE public.coupons FROM anon;
REVOKE ALL ON TABLE public.coupons FROM authenticated;

-- user_coupon_links: sem SELECT/INSERT/UPDATE/DELETE para clientes na v1
ALTER TABLE public.user_coupon_links ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.user_coupon_links FROM PUBLIC;
REVOKE ALL ON TABLE public.user_coupon_links FROM anon;
REVOKE ALL ON TABLE public.user_coupon_links FROM authenticated;

-- Nenhuma policy criada de propósito: clientes não leem/escrevem diretamente.
-- RPCs SECURITY DEFINER (owner) executam as operações necessárias.

-- ---------------------------------------------------------------------------
-- 2. Revisão de grants das seis RPCs privilegiadas (Hosted tinha EXECUTE amplo)
--    Migrations 011/012 já restringiam localmente; reforço idempotente aqui.
-- ---------------------------------------------------------------------------

-- activate_b2b_code: usuário autenticado
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'activate_b2b_code'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.activate_b2b_code(TEXT) FROM PUBLIC';
        EXECUTE 'REVOKE ALL ON FUNCTION public.activate_b2b_code(TEXT) FROM anon';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.activate_b2b_code(TEXT) TO authenticated';
    END IF;
END;
$$;

-- apply_paid_recharge: usuário autenticado
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'apply_paid_recharge'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.apply_paid_recharge(UUID) FROM PUBLIC';
        EXECUTE 'REVOKE ALL ON FUNCTION public.apply_paid_recharge(UUID) FROM anon';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.apply_paid_recharge(UUID) TO authenticated';
    END IF;
END;
$$;

-- apply_paid_recharge_service: somente service_role
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'apply_paid_recharge_service'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.apply_paid_recharge_service(UUID) FROM PUBLIC';
        EXECUTE 'REVOKE ALL ON FUNCTION public.apply_paid_recharge_service(UUID) FROM anon';
        EXECUTE 'REVOKE ALL ON FUNCTION public.apply_paid_recharge_service(UUID) FROM authenticated';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.apply_paid_recharge_service(UUID) TO service_role';
    END IF;
END;
$$;

-- processar_recarga_paga: somente service_role
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'processar_recarga_paga'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.processar_recarga_paga(UUID, TEXT) FROM PUBLIC';
        EXECUTE 'REVOKE ALL ON FUNCTION public.processar_recarga_paga(UUID, TEXT) FROM anon';
        EXECUTE 'REVOKE ALL ON FUNCTION public.processar_recarga_paga(UUID, TEXT) FROM authenticated';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.processar_recarga_paga(UUID, TEXT) TO service_role';
    END IF;
END;
$$;

-- redeem_master_code: usuário autenticado
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'redeem_master_code'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM PUBLIC';
        EXECUTE 'REVOKE ALL ON FUNCTION public.redeem_master_code(TEXT) FROM anon';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.redeem_master_code(TEXT) TO authenticated';
    END IF;
END;
$$;

-- validate_and_apply_coupon: reforço (também em 020)
REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM anon;
REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM service_role;
GRANT EXECUTE ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) TO authenticated;

-- preview + shim legado check_coupon_payment_access (020a)
REVOKE ALL ON FUNCTION public.preview_coupon_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.preview_coupon_code(TEXT) TO anon, authenticated;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'check_coupon_payment_access'
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.check_coupon_payment_access(TEXT) FROM PUBLIC';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.check_coupon_payment_access(TEXT) TO anon, authenticated';
    END IF;
END;
$$;
