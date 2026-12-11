-- Harness isolado FitCoach.IA — cupons 023-B.3 (NÃO usar em produção)
-- Recria schema public mínimo + auth.uid() stub + trigger billing + baseline legado.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;
GRANT ALL ON SCHEMA public TO PUBLIC;

CREATE SCHEMA IF NOT EXISTS auth;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

CREATE OR REPLACE FUNCTION auth.role()
RETURNS text
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT COALESCE(NULLIF(current_setting('request.jwt.claim.role', true), ''), 'none');
$$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
        CREATE ROLE anon NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
        CREATE ROLE authenticated NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN
        CREATE ROLE service_role NOLOGIN BYPASSRLS;
    END IF;
END;
$$;

GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;

CREATE TABLE public.users (
    id UUID PRIMARY KEY,
    username TEXT,
    plan_type TEXT NOT NULL DEFAULT 'free',
    subscription_status TEXT NOT NULL DEFAULT 'trial',
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.coupons (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    plan_linked TEXT NOT NULL DEFAULT 'monthly',
    max_uses INTEGER NOT NULL DEFAULT 1 CHECK (max_uses > 0),
    current_uses INTEGER NOT NULL DEFAULT 0 CHECK (current_uses >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    valid_from TIMESTAMPTZ DEFAULT NOW(),
    valid_until TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE public.user_coupon_links (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    coupon_id UUID NOT NULL REFERENCES public.coupons(id) ON DELETE CASCADE,
    linked_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_user_coupon_link UNIQUE (user_id, coupon_id)
);

-- Trigger billing (subconjunto funcional de 019)
CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
    trusted_kind TEXT := current_setting('app.trusted_billing_mutation', true);
    trusted_uid TEXT := current_setting('app.billing_trusted_uid', true);
    billing_changed BOOLEAN := FALSE;
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF auth.uid() IS NOT NULL AND NEW.id = auth.uid() THEN
            RETURN NEW;
        END IF;
        RAISE EXCEPTION 'INSERT em public.users não autorizado';
    END IF;

    IF trusted_kind IN (
        'redeem_master', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server',
        'usage_consume', 'profile_update'
    )
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        RETURN NEW;
    END IF;

    billing_changed := (
        NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
        OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
    );

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS protect_users_billing_columns ON public.users;
CREATE TRIGGER protect_users_billing_columns
    BEFORE INSERT OR UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION public.protect_users_billing_columns();

-- Legado: triggers de contagem (removidos em 020b)
CREATE OR REPLACE FUNCTION public.increment_coupon_usage()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
    UPDATE public.coupons
    SET current_uses = current_uses + 1
    WHERE id = NEW.coupon_id;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.decrement_coupon_usage()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
    UPDATE public.coupons
    SET current_uses = GREATEST(0, current_uses - 1)
    WHERE id = OLD.coupon_id;
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trigger_increment_coupon_usage ON public.user_coupon_links;
CREATE TRIGGER trigger_increment_coupon_usage
    AFTER INSERT ON public.user_coupon_links
    FOR EACH ROW
    EXECUTE FUNCTION public.increment_coupon_usage();

DROP TRIGGER IF EXISTS trigger_decrement_coupon_usage ON public.user_coupon_links;
CREATE TRIGGER trigger_decrement_coupon_usage
    AFTER DELETE ON public.user_coupon_links
    FOR EACH ROW
    EXECUTE FUNCTION public.decrement_coupon_usage();

-- Apply legado (012) até 020b substituir
CREATE OR REPLACE FUNCTION public.validate_and_apply_coupon(coupon_code TEXT, user_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    coupon_record public.coupons%ROWTYPE;
    caller UUID := auth.uid();
BEGIN
    IF caller IS NULL OR caller <> user_id THEN
        RETURN jsonb_build_object('success', false, 'error', 'Não autorizado');
    END IF;

    SELECT * INTO coupon_record
    FROM public.coupons
    WHERE code = upper(trim(coupon_code));

    IF NOT FOUND THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não encontrado');
    END IF;

    IF NOT coupon_record.is_active THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom não está ativo');
    END IF;

    IF coupon_record.current_uses >= coupon_record.max_uses THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom esgotado');
    END IF;

    IF coupon_record.valid_until IS NOT NULL AND coupon_record.valid_until < NOW() THEN
        RETURN jsonb_build_object('success', false, 'error', 'Cupom expirado');
    END IF;

    UPDATE public.coupons SET current_uses = current_uses + 1 WHERE id = coupon_record.id;

    PERFORM set_config('app.trusted_billing_mutation', 'coupon_apply', true);
    PERFORM set_config('app.billing_trusted_uid', caller::text, true);

    UPDATE public.users
    SET plan_type = coupon_record.plan_linked, subscription_status = 'active'
    WHERE id = user_id;

    RETURN jsonb_build_object('success', true, 'plan', coupon_record.plan_linked);
END;
$$;

REVOKE ALL ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.validate_and_apply_coupon(TEXT, UUID) TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated, anon;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated, anon;