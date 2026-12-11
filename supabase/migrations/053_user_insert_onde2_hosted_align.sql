-- ============================================================================
-- FitCoach.IA — Onda 2 (A43.5): INSERT seguro em public.users (alinhamento Hosted)
-- Depende de: 017, 046 (corpo protect ~046 já no Hosted; gatilho era só UPDATE)
-- Pré-requisito Hosted: Onda 1 REVOKE create_auth_user + insert_user_profile_after_signup
--
-- LOCAL ONLY — não aplicar no Hosted sem janela autorizada e smoke test pós-Onda 1.
-- CHECK Hosted users_subscription_status: active | inactive | expired (sem trial).
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1) assert_users_self_service_insert (sem trial)
-- ---------------------------------------------------------------------------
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

COMMENT ON FUNCTION public.assert_users_self_service_insert(public.users) IS
    'Onda 2 A43.5: valida INSERT autocadastro; subscription_status sem trial (Hosted CHECK).';

-- ---------------------------------------------------------------------------
-- 2) handle_new_user — GUC auth_profile_provision antes do INSERT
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

COMMENT ON FUNCTION public.handle_new_user() IS
    'Onda 2 A43.5: provisiona perfil pós-signup com trusted auth_profile_provision.';

-- ---------------------------------------------------------------------------
-- 3) protect_users_billing_columns — corpo 046 (INSERT + UPDATE JSONB-safe)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.users_row_columns_changed(
  p_old public.users,
  p_new public.users,
  p_columns text[]
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SET search_path = public
AS $$
DECLARE
  c text;
  old_j jsonb := to_jsonb(p_old);
  new_j jsonb := to_jsonb(p_new);
BEGIN
  FOREACH c IN ARRAY p_columns
  LOOP
    IF (old_j ? c) OR (new_j ? c) THEN
      IF (new_j -> c) IS DISTINCT FROM (old_j -> c) THEN
        RETURN true;
      END IF;
    END IF;
  END LOOP;
  RETURN false;
END;
$$;

CREATE OR REPLACE FUNCTION public.protect_users_billing_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
    trusted_kind TEXT := current_setting('app.trusted_billing_mutation', true);
    trusted_uid TEXT := current_setting('app.billing_trusted_uid', true);
    billing_changed BOOLEAN := FALSE;
    profile_billing_cols text[] := ARRAY[
        'subscription_status', 'plan_type', 'gym_role', 'tenant_role', 'role',
        'voice_daily_limit_seconds', 'voice_used_today_seconds', 'voice_balance_upsell'
    ];
    protected_cols text[] := ARRAY[
        'subscription_status', 'plan_type', 'expiry_date', 'gym_id', 'gym_role',
        'tenant_role', 'academy_id', 'is_gym_managed', 'ai_subscription_status',
        'ai_plan_type', 'ai_trial_start_at', 'ai_trial_end_at', 'subscription_active',
        'trial_active', 'trial_expires_at', 'role', 'voice_daily_limit_seconds',
        'voice_used_today_seconds', 'voice_balance_upsell', 'boost_minutes_balance',
        'boost_expires_at', 'saldo_voz_extra', 'text_msg_count_today', 'last_usage_date',
        'last_msg_date', 'trial_voice_total_seconds', 'uso_texto', 'uso_imagem',
        'uso_voz_minutos', 'periodo_uso_mes', 'interacoes_demo_usadas', 'modo_demo'
    ];
BEGIN
    IF auth.role() = 'service_role' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF trusted_kind = 'trusted_user_provision'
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

    IF trusted_kind IN (
        'redeem_master', 'redeem_join', 'b2b_code', 'webhook', 'recharge_apply', 'coupon_apply', 'trial_server',
        'usage_consume'
    )
        AND trusted_uid IS NOT NULL
        AND trusted_uid = NEW.id::text
    THEN
        IF trusted_kind = 'redeem_join' THEN
            IF public.users_row_columns_changed(
                OLD, NEW, ARRAY['gym_id', 'academy_id', 'gym_role', 'tenant_role']
            ) THEN
                RAISE EXCEPTION 'Alteração de privilégio não permitida via redeem_join';
            END IF;
            RETURN NEW;
        END IF;
        RETURN NEW;
    END IF;

    IF trusted_kind = 'profile_update'
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        billing_changed := public.users_row_columns_changed(OLD, NEW, profile_billing_cols);
        IF billing_changed THEN
            RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
        END IF;
        RETURN NEW;
    END IF;

    IF public.users_row_columns_changed(OLD, NEW, ARRAY['username']) THEN
        RAISE EXCEPTION 'Alteração de username não permitida diretamente; use update_own_profile';
    END IF;

    billing_changed := public.users_row_columns_changed(OLD, NEW, protected_cols);

    IF billing_changed THEN
        RAISE EXCEPTION 'Alteração de campos comerciais ou de crédito não permitida pelo cliente';
    END IF;

    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.protect_users_billing_columns() IS
    '053/Onda2: 046 JSONB-safe + ramo INSERT com assert (A43.5).';

-- ---------------------------------------------------------------------------
-- 4) Gatilho BEFORE INSERT OR UPDATE (era só UPDATE no Hosted)
-- ---------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_protect_users_billing_columns ON public.users;
CREATE TRIGGER trg_protect_users_billing_columns
    BEFORE INSERT OR UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_users_billing_columns();

-- ---------------------------------------------------------------------------
-- 5) RLS INSERT restritiva
-- ---------------------------------------------------------------------------
DROP POLICY IF EXISTS "Allow insert via auth trigger" ON public.users;
DROP POLICY IF EXISTS "Allow insert via trigger or own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;

CREATE POLICY "Users can insert own profile"
    ON public.users
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = id);

COMMENT ON POLICY "Users can insert own profile" ON public.users IS
    'Onda 2 A43.5: substitui WITH CHECK (true); trigger valida campos sensíveis.';