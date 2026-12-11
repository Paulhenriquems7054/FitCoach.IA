-- ============================================================================
-- FitCoach.IA — Fase 021-A.4.1: restringir INSERT trusted (após 018)
-- INSERT confiável: auth_profile_provision e trusted_user_provision (RPC futura).
-- Kinds de billing (redeem_master, …) permanecem só no ramo UPDATE.
-- ============================================================================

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

COMMENT ON FUNCTION public.protect_users_billing_columns() IS
    'Protege billing/privilégio; INSERT trusted restrito (021-A.4.1)';