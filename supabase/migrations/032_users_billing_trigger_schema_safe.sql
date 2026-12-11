-- ============================================================================
-- FitCoach.IA — Trigger protect_users_billing_columns tolerante a colunas ausentes
-- Corrige 42703 (ex.: subscription_active) quando o schema users está atrás do trigger 022.
-- Depende de: 022 (corpo atual da função). LOCAL — aplicar no SQL Editor se 032 ainda não estiver no Hosted.
-- ============================================================================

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

COMMENT ON FUNCTION public.users_row_columns_changed(public.users, public.users, text[]) IS
  'Compara colunas protegidas via to_jsonb; ignora colunas que não existem na tabela users.';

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
        'usage_consume', 'profile_update'
    )
        AND auth.uid() IS NOT NULL
        AND trusted_uid IS NOT NULL
        AND trusted_uid = auth.uid()::text
    THEN
        IF trusted_kind = 'profile_update' THEN
            billing_changed := public.users_row_columns_changed(OLD, NEW, profile_billing_cols);
            IF billing_changed THEN
                RAISE EXCEPTION 'Alteração de campos comerciais ou de privilégio não permitida pelo cliente';
            END IF;
            RETURN NEW;
        END IF;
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

    IF NEW.username IS DISTINCT FROM OLD.username THEN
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
  '032: comparação de colunas protegidas via JSONB (sem 42703 em colunas legadas ausentes).';