-- ============================================================================
-- FitCoach.IA — Fase 018: consumo atômico voz/texto/academia + proteção contadores
-- Depende de: 010–015 (especialmente 012 protect_users_billing_columns)
-- LOCAL ONLY — não aplicar no Hosted até homologação em staging.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Trigger: colunas de uso academia + trial voz; trusted kind usage_consume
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
        'usage_consume'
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

-- ---------------------------------------------------------------------------
-- verificar_limite_antes_uso: titularidade auth.uid() + reset mensal confiável
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.verificar_limite_antes_uso(
  p_user_id UUID,
  p_tipo_uso TEXT,
  p_quantidade INTEGER DEFAULT 1
)
RETURNS TABLE(
  pode_usar BOOLEAN,
  limite_atual INTEGER,
  usado_atual INTEGER,
  restante INTEGER,
  mensagem TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_academias_id UUID;
  v_plano TEXT;
  v_limite_texto INTEGER;
  v_limite_imagem INTEGER;
  v_limite_voz INTEGER;
  v_uso_texto INTEGER;
  v_uso_imagem INTEGER;
  v_uso_voz_minutos INTEGER;
  v_saldo_voz_extra INTEGER;
  v_periodo_uso_mes TEXT;
  v_modo_demo BOOLEAN;
  v_interacoes_demo_usadas INTEGER;
  v_current_month TEXT;
  v_caller UUID := auth.uid();
BEGIN
  IF v_caller IS NULL THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Não autenticado'::TEXT;
    RETURN;
  END IF;

  IF p_user_id IS DISTINCT FROM v_caller AND auth.role() IS DISTINCT FROM 'service_role' THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Não autorizado'::TEXT;
    RETURN;
  END IF;

  v_current_month := TO_CHAR(NOW(), 'YYYY-MM');

  SELECT
    u.academias_id,
    u.uso_texto,
    u.uso_imagem,
    u.uso_voz_minutos,
    u.saldo_voz_extra,
    u.periodo_uso_mes,
    u.modo_demo,
    u.interacoes_demo_usadas,
    c.plano,
    c.limite_texto,
    c.limite_imagem,
    c.limite_voz,
    c.status
  INTO
    v_academias_id,
    v_uso_texto,
    v_uso_imagem,
    v_uso_voz_minutos,
    v_saldo_voz_extra,
    v_periodo_uso_mes,
    v_modo_demo,
    v_interacoes_demo_usadas,
    v_plano,
    v_limite_texto,
    v_limite_imagem,
    v_limite_voz
  FROM public.users u
  LEFT JOIN public.companies c ON u.academias_id = c.id
  WHERE u.id = p_user_id;

  IF NOT FOUND THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Usuário não encontrado'::TEXT;
    RETURN;
  END IF;

  IF v_periodo_uso_mes IS NULL OR v_periodo_uso_mes <> v_current_month THEN
    PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
    PERFORM set_config('app.billing_trusted_uid', p_user_id::text, true);
    UPDATE public.users
    SET
      uso_texto = 0,
      uso_imagem = 0,
      uso_voz_minutos = 0,
      periodo_uso_mes = v_current_month
    WHERE id = p_user_id;

    v_uso_texto := 0;
    v_uso_imagem := 0;
    v_uso_voz_minutos := 0;
  END IF;

  IF v_academias_id IS NULL THEN
    IF v_modo_demo AND v_interacoes_demo_usadas < 3 THEN
      RETURN QUERY SELECT true, 3, v_interacoes_demo_usadas, 3 - v_interacoes_demo_usadas, 'Modo demo ativo'::TEXT;
      RETURN;
    ELSIF v_modo_demo AND v_interacoes_demo_usadas >= 3 THEN
      RETURN QUERY SELECT false, 3, 3, 0, 'Você atingiu o limite da sua conta. Adquira recarga FitVoice ou vincule-se a uma academia.'::TEXT;
      RETURN;
    ELSE
      RETURN QUERY SELECT false, 0, 0, 0, 'Você não está vinculado a uma academia ativa. Adquira recarga FitVoice ou vincule-se a uma academia.'::TEXT;
      RETURN;
    END IF;
  END IF;

  CASE p_tipo_uso
    WHEN 'texto' THEN
      IF v_uso_texto + p_quantidade > COALESCE(v_limite_texto, 0) THEN
        RETURN QUERY SELECT false, COALESCE(v_limite_texto, 0), v_uso_texto, GREATEST(0, COALESCE(v_limite_texto, 0) - v_uso_texto),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT true, COALESCE(v_limite_texto, 0), v_uso_texto, COALESCE(v_limite_texto, 0) - v_uso_texto, ''::TEXT;
      END IF;
    WHEN 'imagem' THEN
      IF v_uso_imagem + p_quantidade > COALESCE(v_limite_imagem, 0) THEN
        RETURN QUERY SELECT false, COALESCE(v_limite_imagem, 0), v_uso_imagem, GREATEST(0, COALESCE(v_limite_imagem, 0) - v_uso_imagem),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT true, COALESCE(v_limite_imagem, 0), v_uso_imagem, COALESCE(v_limite_imagem, 0) - v_uso_imagem, ''::TEXT;
      END IF;
    WHEN 'voz' THEN
      DECLARE
        v_total_disponivel INTEGER;
        v_usado_total INTEGER;
      BEGIN
        v_total_disponivel := COALESCE(v_limite_voz, 0) + COALESCE(v_saldo_voz_extra, 0);
        v_usado_total := v_uso_voz_minutos;
        IF v_usado_total + p_quantidade > v_total_disponivel THEN
          RETURN QUERY SELECT false, v_total_disponivel, v_usado_total, GREATEST(0, v_total_disponivel - v_usado_total),
            'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
        ELSE
          RETURN QUERY SELECT true, v_total_disponivel, v_usado_total, v_total_disponivel - v_usado_total, ''::TEXT;
        END IF;
      END;
    ELSE
      RETURN QUERY SELECT false, 0, 0, 0, 'Tipo de uso inválido'::TEXT;
  END CASE;
END;
$$;

-- ---------------------------------------------------------------------------
-- academy_consume_usage — débito atômico; identidade somente auth.uid()
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.academy_consume_usage(
  p_tipo_uso TEXT,
  p_quantidade INTEGER DEFAULT 1
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.users%ROWTYPE;
  v_limite_voz INTEGER;
  v_check RECORD;
  v_current_month TEXT;
  v_new_uso_texto INTEGER;
  v_new_uso_imagem INTEGER;
  v_new_uso_voz INTEGER;
  v_new_saldo_extra INTEGER;
  v_usado_mensal INTEGER;
  v_usar_extra INTEGER;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED', 'message', 'Não autenticado');
  END IF;

  IF p_quantidade IS NULL OR p_quantidade < 1 THEN
    RETURN jsonb_build_object('ok', false, 'code', 'INVALID_QUANTITY', 'message', 'Quantidade inválida');
  END IF;

  IF p_tipo_uso NOT IN ('texto', 'imagem', 'voz') THEN
    RETURN jsonb_build_object('ok', false, 'code', 'INVALID_TYPE', 'message', 'Tipo de uso inválido');
  END IF;

  SELECT * INTO v_row FROM public.users WHERE id = uid FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'code', 'USER_NOT_FOUND', 'message', 'Usuário não encontrado');
  END IF;

  SELECT * INTO v_check FROM public.verificar_limite_antes_uso(uid, p_tipo_uso, p_quantidade) LIMIT 1;
  IF NOT COALESCE(v_check.pode_usar, false) THEN
    RETURN jsonb_build_object(
      'ok', false,
      'code', 'LIMIT_EXCEEDED',
      'message', COALESCE(v_check.mensagem, 'Limite excedido')
    );
  END IF;

  v_current_month := TO_CHAR(NOW(), 'YYYY-MM');

  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  IF p_tipo_uso = 'texto' THEN
    v_new_uso_texto := COALESCE(v_row.uso_texto, 0) + p_quantidade;
    UPDATE public.users SET uso_texto = v_new_uso_texto, periodo_uso_mes = COALESCE(periodo_uso_mes, v_current_month)
    WHERE id = uid;
    IF v_row.modo_demo AND v_row.academias_id IS NULL THEN
      UPDATE public.users
      SET interacoes_demo_usadas = COALESCE(interacoes_demo_usadas, 0) + p_quantidade
      WHERE id = uid;
    END IF;
  ELSIF p_tipo_uso = 'imagem' THEN
    v_new_uso_imagem := COALESCE(v_row.uso_imagem, 0) + p_quantidade;
    UPDATE public.users SET uso_imagem = v_new_uso_imagem, periodo_uso_mes = COALESCE(periodo_uso_mes, v_current_month)
    WHERE id = uid;
    IF v_row.modo_demo AND v_row.academias_id IS NULL THEN
      UPDATE public.users
      SET interacoes_demo_usadas = COALESCE(interacoes_demo_usadas, 0) + p_quantidade
      WHERE id = uid;
    END IF;
  ELSIF p_tipo_uso = 'voz' THEN
  SELECT COALESCE(c.limite_voz, 0) INTO v_limite_voz
  FROM public.companies c WHERE c.id = v_row.academias_id;

    v_usado_mensal := COALESCE(v_row.uso_voz_minutos, 0);
    IF v_usado_mensal + p_quantidade <= v_limite_voz THEN
      v_new_uso_voz := v_usado_mensal + p_quantidade;
      v_new_saldo_extra := COALESCE(v_row.saldo_voz_extra, 0);
    ELSE
      v_usar_extra := p_quantidade - GREATEST(0, v_limite_voz - v_usado_mensal);
      v_new_uso_voz := v_limite_voz;
      v_new_saldo_extra := GREATEST(0, COALESCE(v_row.saldo_voz_extra, 0) - v_usar_extra);
    END IF;
    UPDATE public.users
    SET uso_voz_minutos = v_new_uso_voz, saldo_voz_extra = v_new_saldo_extra, periodo_uso_mes = COALESCE(periodo_uso_mes, v_current_month)
    WHERE id = uid;
  END IF;

  RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED');
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'code', 'OPERATIONAL_ERROR', 'message', 'Erro ao registrar consumo');
END;
$$;

-- ---------------------------------------------------------------------------
-- consume_b2c_voice_seconds — voz B2C / trial com passe livre
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.consume_b2c_voice_seconds(p_seconds INTEGER)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.users%ROWTYPE;
  v_today DATE := (NOW() AT TIME ZONE 'UTC')::DATE;
  v_used INTEGER;
  v_daily_limit INTEGER;
  v_remaining_daily INTEGER;
  v_to_consume INTEGER;
  v_boost_minutes INTEGER;
  v_boost_seconds INTEGER;
  v_reserve INTEGER;
  v_pass_libre BOOLEAN := false;
  v_turbo_extra_minutes INTEGER := 0;
  v_in_trial BOOLEAN;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED');
  END IF;

  IF p_seconds IS NULL OR p_seconds < 1 OR p_seconds > 86400 THEN
    RETURN jsonb_build_object('ok', false, 'code', 'INVALID_AMOUNT');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.recharges r
    WHERE r.user_id = uid AND r.recharge_type = 'pass_libre' AND r.status = 'active'
      AND r.expires_at IS NOT NULL AND r.expires_at > NOW()
  ) INTO v_pass_libre;

  IF v_pass_libre THEN
    RETURN jsonb_build_object('ok', true, 'code', 'UNLIMITED_PASS');
  END IF;

  SELECT * INTO v_row FROM public.users WHERE id = uid FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'code', 'USER_NOT_FOUND');
  END IF;

  v_daily_limit := COALESCE(v_row.voice_daily_limit_seconds, 900);
  v_used := COALESCE(v_row.voice_used_today_seconds, 0);

  IF v_row.last_usage_date IS NULL OR (v_row.last_usage_date AT TIME ZONE 'UTC')::DATE <> v_today THEN
    v_used := 0;
  END IF;

  SELECT COALESCE(SUM(r.quantity), 0) INTO v_turbo_extra_minutes
  FROM public.recharges r
  WHERE r.user_id = uid AND r.recharge_type = 'turbo' AND r.status = 'active'
    AND COALESCE(r.valid_until, r.expires_at) > NOW();

  v_boost_minutes := COALESCE(v_row.boost_minutes_balance, 0) + v_turbo_extra_minutes;
  IF v_row.boost_expires_at IS NOT NULL AND v_row.boost_expires_at <= NOW() THEN
    v_boost_minutes := v_turbo_extra_minutes;
  END IF;

  v_reserve := COALESCE(v_row.voice_balance_upsell, 0);
  v_to_consume := p_seconds;
  v_remaining_daily := GREATEST(0, v_daily_limit - v_used);

  IF v_remaining_daily >= v_to_consume THEN
    v_used := v_used + v_to_consume;
    v_to_consume := 0;
  ELSE
    v_used := v_daily_limit;
    v_to_consume := v_to_consume - v_remaining_daily;
  END IF;

  IF v_to_consume > 0 THEN
    v_boost_seconds := v_boost_minutes * 60;
    IF v_boost_seconds >= v_to_consume THEN
      v_boost_minutes := FLOOR((v_boost_seconds - v_to_consume)::NUMERIC / 60);
      v_to_consume := 0;
    ELSE
      v_to_consume := v_to_consume - v_boost_seconds;
      v_boost_minutes := 0;
    END IF;
  END IF;

  IF v_to_consume > 0 THEN
    IF v_reserve >= v_to_consume THEN
      v_reserve := v_reserve - v_to_consume;
      v_to_consume := 0;
    ELSE
      RETURN jsonb_build_object('ok', false, 'code', 'LIMIT_REACHED', 'message', 'Saldo de voz insuficiente');
    END IF;
  END IF;

  v_in_trial := COALESCE(v_row.trial_active, false)
    AND v_row.trial_expires_at IS NOT NULL AND v_row.trial_expires_at > NOW();

  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users
  SET
    voice_used_today_seconds = v_used,
    voice_balance_upsell = v_reserve,
    boost_minutes_balance = v_boost_minutes,
    boost_expires_at = CASE WHEN v_boost_minutes <= 0 THEN NULL ELSE boost_expires_at END,
    last_usage_date = v_today,
    trial_voice_total_seconds = CASE
      WHEN v_in_trial THEN COALESCE(trial_voice_total_seconds, 0) + p_seconds
      ELSE trial_voice_total_seconds
    END
  WHERE id = uid;

  RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED');
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'code', 'OPERATIONAL_ERROR', 'message', 'Erro ao registrar consumo de voz');
END;
$$;

-- ---------------------------------------------------------------------------
-- consume_b2c_text_message — texto B2C
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.consume_b2c_text_message()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.users%ROWTYPE;
  v_today DATE := (NOW() AT TIME ZONE 'UTC')::DATE;
  v_count INTEGER;
  v_limit INTEGER := 600;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED');
  END IF;

  SELECT * INTO v_row FROM public.users WHERE id = uid FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'code', 'USER_NOT_FOUND');
  END IF;

  IF v_row.trial_active IS NOT TRUE OR (v_row.trial_expires_at IS NOT NULL AND v_row.trial_expires_at <= NOW()) THEN
    IF v_row.subscription_status = 'expired' OR (
      v_row.trial_expires_at IS NOT NULL AND v_row.trial_expires_at <= NOW()
    ) THEN
      RETURN jsonb_build_object('ok', false, 'code', 'LIMIT_EXCEEDED', 'message', 'Trial expirado');
    END IF;
  END IF;

  v_count := COALESCE(v_row.text_msg_count_today, 0);
  IF v_row.last_msg_date IS NULL OR (v_row.last_msg_date AT TIME ZONE 'UTC')::DATE <> v_today THEN
    v_count := 0;
  END IF;

  IF v_count >= v_limit THEN
    RETURN jsonb_build_object('ok', false, 'code', 'LIMIT_REACHED', 'message', 'Limite diário de mensagens atingido');
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  UPDATE public.users
  SET text_msg_count_today = v_count + 1, last_msg_date = v_today
  WHERE id = uid;

  RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED', 'remaining', v_limit - v_count - 1);
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object('ok', false, 'code', 'OPERATIONAL_ERROR', 'message', 'Erro ao registrar mensagem');
END;
$$;

-- ---------------------------------------------------------------------------
-- reset_b2c_daily_counters_if_needed — reset diário via RPC (sem UPDATE cliente)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.reset_b2c_daily_counters_if_needed()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_row public.users%ROWTYPE;
  v_today DATE := (NOW() AT TIME ZONE 'UTC')::DATE;
  v_changed BOOLEAN := false;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NOT_AUTHENTICATED');
  END IF;

  SELECT * INTO v_row FROM public.users WHERE id = uid FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'code', 'USER_NOT_FOUND');
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  IF v_row.last_usage_date IS NULL OR (v_row.last_usage_date AT TIME ZONE 'UTC')::DATE <> v_today THEN
    UPDATE public.users SET voice_used_today_seconds = 0, last_usage_date = v_today WHERE id = uid;
    v_changed := true;
  END IF;

  IF v_row.last_msg_date IS NULL OR (v_row.last_msg_date AT TIME ZONE 'UTC')::DATE <> v_today THEN
    UPDATE public.users SET text_msg_count_today = 0, last_msg_date = v_today WHERE id = uid;
    v_changed := true;
  END IF;

  RETURN jsonb_build_object('ok', true, 'reset', v_changed);
END;
$$;

REVOKE ALL ON FUNCTION public.academy_consume_usage(TEXT, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.academy_consume_usage(TEXT, INTEGER) TO authenticated;

REVOKE ALL ON FUNCTION public.consume_b2c_voice_seconds(INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.consume_b2c_voice_seconds(INTEGER) TO authenticated;

REVOKE ALL ON FUNCTION public.consume_b2c_text_message() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.consume_b2c_text_message() TO authenticated;

REVOKE ALL ON FUNCTION public.reset_b2c_daily_counters_if_needed() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.reset_b2c_daily_counters_if_needed() TO authenticated;

COMMENT ON FUNCTION public.academy_consume_usage(TEXT, INTEGER) IS
  'Fase 018: débito atômico de uso academia; identity auth.uid(); bypassa trigger via usage_consume trusted.';
COMMENT ON FUNCTION public.consume_b2c_voice_seconds(INTEGER) IS
  'Fase 018: débito atômico voz B2C; respeita passe livre; concurrency via FOR UPDATE.';
COMMENT ON FUNCTION public.consume_b2c_text_message() IS
  'Fase 018: incremento atômico contador texto B2C.';
