-- ============================================================================
-- FitCoach.IA — Fase 021-A: fundação de autorização de plataforma
-- Depende de: 016 (trigger users). Não altera policies companies/audit_logs (021-B).
-- LOCAL ONLY — não aplicar no Hosted sem homologação.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Papéis globais de plataforma (separados de gym_role / tenant_role)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.platform_admin_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role TEXT NOT NULL CHECK (role IN ('platform_super_admin', 'platform_developer')),
    granted_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    revoked_at TIMESTAMPTZ,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_platform_admin_roles_one_active
    ON public.platform_admin_roles (user_id, role)
    WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_platform_admin_roles_user_active
    ON public.platform_admin_roles (user_id)
    WHERE status = 'active';

ALTER TABLE public.platform_admin_roles ENABLE ROW LEVEL SECURITY;
-- Sem policies para authenticated: leitura via RPC SECURITY DEFINER apenas.

REVOKE ALL ON TABLE public.platform_admin_roles FROM PUBLIC;
REVOKE ALL ON TABLE public.platform_admin_roles FROM anon;
REVOKE ALL ON TABLE public.platform_admin_roles FROM authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.platform_admin_roles TO service_role;

COMMENT ON TABLE public.platform_admin_roles IS
    'Papéis globais da plataforma; escrita somente service_role; leitura do titular via get_platform_authorization_context';

-- ---------------------------------------------------------------------------
-- Consulta de autorização (fail-closed no cliente se RPC falhar)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_platform_authorization_context()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    v_roles TEXT[];
    v_gym_role TEXT;
    v_tenant_role TEXT;
    v_gym_id TEXT;
    v_academy_id UUID;
BEGIN
    IF uid IS NULL THEN
        RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED');
    END IF;

    SELECT COALESCE(array_agg(par.role ORDER BY par.role), ARRAY[]::TEXT[])
    INTO v_roles
    FROM public.platform_admin_roles par
    WHERE par.user_id = uid AND par.status = 'active' AND par.revoked_at IS NULL;

    SELECT u.gym_role, u.tenant_role, u.gym_id, u.academy_id
    INTO v_gym_role, v_tenant_role, v_gym_id, v_academy_id
    FROM public.users u
    WHERE u.id = uid;

    RETURN jsonb_build_object(
        'ok', true,
        'user_id', uid,
        'platform_roles', to_jsonb(v_roles),
        'is_platform_super_admin', 'platform_super_admin' = ANY(v_roles),
        'is_platform_developer', 'platform_developer' = ANY(v_roles),
        'gym_role', v_gym_role,
        'tenant_role', v_tenant_role,
        'gym_id', v_gym_id,
        'academy_id', v_academy_id
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_platform_authorization_context() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_platform_authorization_context() TO authenticated;

-- Para policies na Fase 021-B (não usa parâmetro de user_id do cliente)
CREATE OR REPLACE FUNCTION public.current_user_has_platform_role(p_role TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.platform_admin_roles par
        WHERE par.user_id = auth.uid()
          AND par.role = p_role
          AND par.status = 'active'
          AND par.revoked_at IS NULL
    );
$$;

REVOKE ALL ON FUNCTION public.current_user_has_platform_role(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.current_user_has_platform_role(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- Atribuição / revogação — somente service_role (bootstrap operacional)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.grant_platform_role_service(
    p_user_id UUID,
    p_role TEXT,
    p_granted_by UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    IF p_user_id IS NULL OR p_role NOT IN ('platform_super_admin', 'platform_developer') THEN
        RAISE EXCEPTION 'invalid_arguments';
    END IF;

    UPDATE public.platform_admin_roles
    SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
    WHERE user_id = p_user_id AND role = p_role AND status = 'active';

    INSERT INTO public.platform_admin_roles (user_id, role, granted_by, status)
    VALUES (p_user_id, p_role, p_granted_by, 'active');

    RETURN jsonb_build_object('ok', true, 'user_id', p_user_id, 'role', p_role);
END;
$$;

CREATE OR REPLACE FUNCTION public.revoke_platform_role_service(p_user_id UUID, p_role TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_count INTEGER;
BEGIN
    IF auth.role() IS DISTINCT FROM 'service_role' THEN
        RAISE EXCEPTION 'forbidden';
    END IF;

    UPDATE public.platform_admin_roles
    SET status = 'revoked', revoked_at = NOW(), updated_at = NOW()
    WHERE user_id = p_user_id AND role = p_role AND status = 'active';

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN jsonb_build_object('ok', true, 'revoked', v_count > 0);
END;
$$;

REVOKE ALL ON FUNCTION public.grant_platform_role_service(UUID, TEXT, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.grant_platform_role_service(UUID, TEXT, UUID) TO service_role;

REVOKE ALL ON FUNCTION public.revoke_platform_role_service(UUID, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.revoke_platform_role_service(UUID, TEXT) TO service_role;

-- ---------------------------------------------------------------------------
-- Perfil allowlist — sem colunas de autorização/billing
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_own_profile(p_fields JSONB)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    PERFORM set_config('app.trusted_billing_mutation', 'profile_update', true);
    PERFORM set_config('app.billing_trusted_uid', uid::text, true);

    UPDATE public.users
    SET
        nome = COALESCE(NULLIF(trim(p_fields->>'nome'), ''), nome),
        username = CASE
            WHEN p_fields ? 'username' THEN NULLIF(trim(p_fields->>'username'), '')
            ELSE username
        END,
        photo_url = CASE WHEN p_fields ? 'photo_url' THEN p_fields->>'photo_url' ELSE photo_url END,
        idade = CASE WHEN p_fields ? 'idade' THEN (p_fields->>'idade')::INTEGER ELSE idade END,
        genero = CASE WHEN p_fields ? 'genero' THEN p_fields->>'genero' ELSE genero END,
        peso = CASE WHEN p_fields ? 'peso' THEN (p_fields->>'peso')::NUMERIC ELSE peso END,
        altura = CASE WHEN p_fields ? 'altura' THEN (p_fields->>'altura')::NUMERIC ELSE altura END,
        objetivo = CASE WHEN p_fields ? 'objetivo' THEN p_fields->>'objetivo' ELSE objetivo END,
        data_permissions = CASE WHEN p_fields ? 'data_permissions' THEN p_fields->'data_permissions' ELSE data_permissions END,
        security_settings = CASE WHEN p_fields ? 'security_settings' THEN p_fields->'security_settings' ELSE security_settings END,
        updated_at = NOW()
    WHERE id = uid;

    RETURN jsonb_build_object('ok', true);
EXCEPTION
    WHEN OTHERS THEN
        RETURN jsonb_build_object('ok', false, 'code', 'OPERATIONAL_ERROR');
END;
$$;

REVOKE ALL ON FUNCTION public.update_own_profile(JSONB) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_own_profile(JSONB) TO authenticated;

-- ---------------------------------------------------------------------------
-- Trigger: username só via profile_update trusted ou service_role
-- (recria corpo 016 + username)
-- ---------------------------------------------------------------------------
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

    IF trusted_kind IN (
        'redeem_master', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server',
        'usage_consume', 'profile_update'
    )
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        IF trusted_kind = 'profile_update' THEN
            billing_changed := (
                NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
                OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
                OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
                OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
                OR NEW.role IS DISTINCT FROM OLD.role
                OR NEW.voice_daily_limit_seconds IS DISTINCT FROM OLD.voice_daily_limit_seconds
                OR NEW.voice_used_today_seconds IS DISTINCT FROM OLD.voice_used_today_seconds
                OR NEW.voice_balance_upsell IS DISTINCT FROM OLD.voice_balance_upsell
            );
            IF billing_changed THEN
                RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
            END IF;
            RETURN NEW;
        END IF;
        RETURN NEW;
    END IF;

    IF NEW.username IS DISTINCT FROM OLD.username THEN
        RAISE EXCEPTION 'Alteração de username não permitida diretamente; use update_own_profile';
    END IF;

    billing_changed := (
        NEW.subscription_status IS DISTINCT FROM OLD.subscription_status
        OR NEW.plan_type IS DISTINCT FROM OLD.plan_type
        OR NEW.expiry_date IS DISTINCT FROM OLD.expiry_date
        OR NEW.gym_id IS DISTINCT FROM OLD.gym_id
        OR NEW.gym_role IS DISTINCT FROM OLD.gym_role
        OR NEW.tenant_role IS DISTINCT FROM OLD.tenant_role
        OR NEW.academy_id IS DISTINCT FROM OLD.academy_id
        OR NEW.is_gym_managed IS DISTINCT FROM OLD.is_gym_managed
        OR NEW.ai_subscription_status IS DISTINCT FROM OLD.ai_subscription_status
        OR NEW.ai_plan_type IS DISTINCT FROM OLD.ai_plan_type
        OR NEW.ai_trial_start_at IS DISTINCT FROM OLD.ai_trial_start_at
        OR NEW.ai_trial_end_at IS DISTINCT FROM OLD.ai_trial_end_at
        OR NEW.subscription_active IS DISTINCT FROM OLD.subscription_active
        OR NEW.trial_active IS DISTINCT FROM OLD.trial_active
        OR NEW.trial_expires_at IS DISTINCT FROM OLD.trial_expires_at
        OR NEW.role IS DISTINCT FROM OLD.role
        OR NEW.voice_daily_limit_seconds IS DISTINCT FROM OLD.voice_daily_limit_seconds
        OR NEW.voice_used_today_seconds IS DISTINCT FROM OLD.voice_used_today_seconds
        OR NEW.voice_balance_upsell IS DISTINCT FROM OLD.voice_balance_upsell
        OR NEW.boost_minutes_balance IS DISTINCT FROM OLD.boost_minutes_balance
        OR NEW.boost_expires_at IS DISTINCT FROM OLD.boost_expires_at
        OR NEW.saldo_voz_extra IS DISTINCT FROM OLD.saldo_voz_extra
        OR NEW.text_msg_count_today IS DISTINCT FROM OLD.text_msg_count_today
        OR NEW.last_usage_date IS DISTINCT FROM OLD.last_usage_date
        OR NEW.last_msg_date IS DISTINCT FROM OLD.last_msg_date
        OR NEW.trial_voice_total_seconds IS DISTINCT FROM OLD.trial_voice_total_seconds
        OR NEW.uso_texto IS DISTINCT FROM OLD.uso_texto
        OR NEW.uso_imagem IS DISTINCT FROM OLD.uso_imagem
        OR NEW.uso_voz_minutos IS DISTINCT FROM OLD.uso_voz_minutos
        OR NEW.periodo_uso_mes IS DISTINCT FROM OLD.periodo_uso_mes
        OR NEW.interacoes_demo_usadas IS DISTINCT FROM OLD.interacoes_demo_usadas
        OR NEW.modo_demo IS DISTINCT FROM OLD.modo_demo
    );

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.get_platform_authorization_context() IS
    'Retorna papéis globais (platform_admin_roles) e cópia informativa de gym/tenant — Fase 021-A';