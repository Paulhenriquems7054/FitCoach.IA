-- ============================================================================
-- FitCoach.IA — Fase 021-A.3: proteção de INSERT em public.users
-- Depende de: 017. Estende trigger BEFORE INSERT OR UPDATE.
-- LOCAL ONLY — não aplicar no Hosted sem homologação.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Validação de INSERT com perfil mínimo (sem privilégios / billing)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.assert_users_self_service_insert(p_row public.users)
RETURNS void
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
    IF p_row.id IS NULL THEN
        RAISE EXCEPTION 'INSERT inválido: id obrigatório';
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
       AND p_row.subscription_status NOT IN ('trial', 'active') THEN
        RAISE EXCEPTION 'INSERT: subscription_status não permitido no autocadastro';
    END IF;

    IF COALESCE(p_row.voice_daily_limit_seconds, 900) > 900 THEN
        RAISE EXCEPTION 'INSERT: limite de voz elevado não permitido';
    END IF;

    IF COALESCE(p_row.voice_balance_upsell, 0) <> 0
       OR COALESCE(p_row.saldo_voz_extra, 0) <> 0
       OR COALESCE(p_row.boost_minutes_balance, 0) <> 0 THEN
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

-- ---------------------------------------------------------------------------
-- Trigger UPDATE (017) + INSERT (021-A.3)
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

  -- ------------------------- INSERT -----------------------------------------
    IF TG_OP = 'INSERT' THEN
        IF trusted_kind IN (
            'redeem_master', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply',
            'trial_server', 'trusted_user_provision'
        )
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            RETURN NEW;
        END IF;

        IF trusted_kind = 'auth_profile_provision'
            AND trusted_uid IS NOT NULL
            AND trusted_uid = NEW.id::text
        THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        IF auth.uid() IS NOT NULL AND NEW.id = auth.uid() THEN
            PERFORM public.assert_users_self_service_insert(NEW);
            RETURN NEW;
        END IF;

        RAISE EXCEPTION 'INSERT em public.users não autorizado';
    END IF;

  -- ------------------------- UPDATE (corpo 017) -------------------------------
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

DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
CREATE TRIGGER trg_protect_users_billing_columns
    BEFORE INSERT OR UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_users_billing_columns();

-- ---------------------------------------------------------------------------
-- Cadastro Auth: provisionamento confiável + metadados mínimos
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    user_nome TEXT;
    user_username TEXT;
BEGIN
    user_nome := COALESCE(
        NEW.raw_user_meta_data->>'nome',
        NEW.raw_user_meta_data->>'name',
        SPLIT_PART(COALESCE(NEW.email, ''), '@', 1)
    );

    user_username := COALESCE(
        NEW.raw_user_meta_data->>'username',
        LOWER(REGEXP_REPLACE(user_nome, '[^a-zA-Z0-9]', '_', 'g'))
    );

    WHILE EXISTS (SELECT 1 FROM public.users WHERE username = user_username) LOOP
        user_username := user_username || '_' || FLOOR(RANDOM() * 1000)::TEXT;
    END LOOP;

    PERFORM set_config('app.trusted_billing_mutation', 'auth_profile_provision', true);
    PERFORM set_config('app.billing_trusted_uid', NEW.id::text, true);

    INSERT INTO public.users (
        id, nome, username, email,
        plan_type, subscription_status,
        idade, genero, peso, altura, objetivo,
        points, discipline_score, completed_challenge_ids, is_anonymized,
        role,
        voice_daily_limit_seconds, voice_used_today_seconds, voice_balance_upsell, text_msg_count_today,
        created_at, updated_at
    ) VALUES (
        NEW.id, user_nome, user_username, NEW.email,
        'free', 'active',
        0, 'Masculino', 0, 0, 'perder peso',
        0, 0, ARRAY[]::TEXT[], false,
        'user',
        900, 0, 0, 0,
        NOW(), NOW()
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
EXCEPTION
    WHEN OTHERS THEN
        RAISE WARNING 'handle_new_user: %', SQLERRM;
        RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_new_user();

-- ---------------------------------------------------------------------------
-- RLS INSERT: identidade própria (substitui WITH CHECK true)
-- ---------------------------------------------------------------------------
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow insert via auth trigger" ON public.users;
DROP POLICY IF EXISTS "Allow insert via trigger or own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;

CREATE POLICY "Users can insert own profile"
    ON public.users
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = id);

COMMENT ON FUNCTION public.assert_users_self_service_insert(public.users) IS
    'Valida INSERT de autocadastro sem privilégios — Fase 021-A.3';
COMMENT ON FUNCTION public.protect_users_billing_columns() IS
    'Protege billing, privilégio e INSERT em users — 010–017 + 018';
COMMENT ON FUNCTION public.handle_new_user() IS
    'Provisiona perfil mínimo pós-signup com trusted auth_profile_provision — 021-A.3';