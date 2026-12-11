-- ============================================================================
-- FitCoach.IA — 025b: remediação 024.8.4 (local only)
-- Depende de: 025_multi_tenant_usage_and_platform_links.sql
-- Corrige: link_staff (convite obrigatório), voz + saldo_voz_extra, TOCTOU consumo
-- ============================================================================

-- ---------------------------------------------------------------------------
-- A) link_staff_company_membership — exige convite pendente válido
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.link_staff_company_membership(UUID, TEXT);

CREATE OR REPLACE FUNCTION public.link_staff_company_membership(
  p_company_id UUID,
  p_role TEXT,
  p_invite_code TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_role TEXT := lower(trim(COALESCE(p_role, '')));
  v_code TEXT := upper(trim(COALESCE(p_invite_code, '')));
  v_invite public.invites%ROWTYPE;
  v_invite_role TEXT;
  v_effective_role TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;

  IF p_company_id IS NULL OR v_code = '' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_required');
  END IF;

  IF v_role IN ('student', '') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'use_join_code');
  END IF;

  SELECT * INTO v_invite
  FROM public.invites i
  WHERE i.code = v_code
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_not_found');
  END IF;

  IF v_invite.status IS DISTINCT FROM 'pending' THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_used_or_revoked');
  END IF;

  IF v_invite.expires_at IS NOT NULL AND v_invite.expires_at <= NOW() THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_expired');
  END IF;

  IF trim(v_invite.academy_id::text) <> trim(p_company_id::text) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_company_mismatch');
  END IF;

  v_invite_role := lower(trim(COALESCE(v_invite.invited_role::text, '')));
  v_effective_role := v_role;
  IF v_invite_role = 'personal' THEN
    v_invite_role := 'personal_trainer';
  END IF;
  IF v_effective_role = 'personal' THEN
    v_effective_role := 'personal_trainer';
  END IF;

  IF v_invite_role IN ('student', '') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'use_join_code');
  END IF;

  IF v_invite_role <> v_effective_role THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invite_role_mismatch');
  END IF;

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (p_company_id, uid, v_effective_role, 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET status = 'active',
      role = EXCLUDED.role,
      updated_at = NOW();

  UPDATE public.invites
  SET status = 'accepted'
  WHERE id = v_invite.id
    AND status = 'pending';

  RETURN jsonb_build_object(
    'ok', true,
    'company_id', p_company_id,
    'role', v_effective_role,
    'invite_code', v_code
  );
END;
$$;

REVOKE ALL ON FUNCTION public.link_staff_company_membership(UUID, TEXT, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.link_staff_company_membership(UUID, TEXT, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.link_staff_company_membership(UUID, TEXT, TEXT) TO authenticated;

COMMENT ON FUNCTION public.link_staff_company_membership(UUID, TEXT, TEXT) IS
  '025b — staff só com convite pending válido; marca convite accepted de forma atômica.';

-- ---------------------------------------------------------------------------
-- B + C) Consumo com lock transacional e saldo_voz_extra (regra comercial)
-- Limite mensal por (user, company); excedente de voz debita users.saldo_voz_extra (titular).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.academy_consume_usage(
  p_tipo_uso TEXT,
  p_quantidade INTEGER DEFAULT 1,
  p_company_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_current_month TEXT := TO_CHAR(NOW(), 'YYYY-MM');
  v_modo_demo BOOLEAN;
  v_interacoes_demo INTEGER;
  v_limite_texto INTEGER;
  v_limite_imagem INTEGER;
  v_limite_voz INTEGER;
  v_company_status TEXT;
  v_cm public.company_monthly_usage%ROWTYPE;
  v_saldo_voz_extra INTEGER;
  v_usado INTEGER;
  v_room INTEGER;
  v_from_plan INTEGER;
  v_from_extra INTEGER;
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

  IF p_company_id IS NULL THEN
    SELECT u.modo_demo, u.interacoes_demo_usadas INTO v_modo_demo, v_interacoes_demo
    FROM public.users u WHERE u.id = uid;
    IF v_modo_demo AND COALESCE(v_interacoes_demo, 0) < 3 THEN
      PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
      PERFORM set_config('app.billing_trusted_uid', uid::text, true);
      UPDATE public.users
      SET interacoes_demo_usadas = COALESCE(interacoes_demo_usadas, 0) + p_quantidade
      WHERE id = uid;
      RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED_DEMO');
    END IF;
    RETURN jsonb_build_object('ok', false, 'code', 'COMPANY_REQUIRED', 'message', 'Academia ativa obrigatória');
  END IF;

  IF NOT public.user_has_active_student_license(uid, p_company_id) THEN
    RETURN jsonb_build_object('ok', false, 'code', 'NO_LICENSE', 'message', 'Sem licença nesta academia');
  END IF;

  SELECT c.limite_texto, c.limite_imagem, c.limite_voz, c.status
  INTO v_limite_texto, v_limite_imagem, v_limite_voz, v_company_status
  FROM public.companies c
  WHERE c.id = p_company_id;

  IF NOT FOUND OR v_company_status IS DISTINCT FROM 'active' THEN
    RETURN jsonb_build_object('ok', false, 'code', 'COMPANY_INACTIVE', 'message', 'Academia indisponível');
  END IF;

  INSERT INTO public.company_monthly_usage (user_id, company_id, periodo_mes, uso_texto, uso_imagem, uso_voz_minutos)
  VALUES (uid, p_company_id, v_current_month, 0, 0, 0)
  ON CONFLICT ON CONSTRAINT uq_company_monthly_usage DO NOTHING;

  SELECT * INTO v_cm
  FROM public.company_monthly_usage cm
  WHERE cm.user_id = uid
    AND cm.company_id = p_company_id
    AND cm.periodo_mes = v_current_month
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('ok', false, 'code', 'USAGE_ROW_ERROR', 'message', 'Erro ao registrar consumo');
  END IF;

  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  IF p_tipo_uso = 'texto' THEN
    IF COALESCE(v_cm.uso_texto, 0) + p_quantidade > COALESCE(v_limite_texto, 0) THEN
      RETURN jsonb_build_object(
        'ok', false, 'code', 'LIMIT_EXCEEDED',
        'message', 'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'
      );
    END IF;
    UPDATE public.company_monthly_usage
    SET uso_texto = uso_texto + p_quantidade, updated_at = NOW()
    WHERE id = v_cm.id;
  ELSIF p_tipo_uso = 'imagem' THEN
    IF COALESCE(v_cm.uso_imagem, 0) + p_quantidade > COALESCE(v_limite_imagem, 0) THEN
      RETURN jsonb_build_object(
        'ok', false, 'code', 'LIMIT_EXCEEDED',
        'message', 'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'
      );
    END IF;
    UPDATE public.company_monthly_usage
    SET uso_imagem = uso_imagem + p_quantidade, updated_at = NOW()
    WHERE id = v_cm.id;
  ELSIF p_tipo_uso = 'voz' THEN
    SELECT u.saldo_voz_extra INTO v_saldo_voz_extra
    FROM public.users u
    WHERE u.id = uid
    FOR UPDATE;

    v_usado := COALESCE(v_cm.uso_voz_minutos, 0);
    v_room := GREATEST(0, COALESCE(v_limite_voz, 0) - v_usado);
    v_from_plan := LEAST(p_quantidade, v_room);
    v_from_extra := p_quantidade - v_from_plan;

    IF v_from_extra > COALESCE(v_saldo_voz_extra, 0) THEN
      RETURN jsonb_build_object(
        'ok', false, 'code', 'LIMIT_EXCEEDED',
        'message', 'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'
      );
    END IF;

    UPDATE public.company_monthly_usage
    SET uso_voz_minutos = v_usado + v_from_plan, updated_at = NOW()
    WHERE id = v_cm.id;

    IF v_from_extra > 0 THEN
      UPDATE public.users
      SET saldo_voz_extra = GREATEST(0, COALESCE(saldo_voz_extra, 0) - v_from_extra)
      WHERE id = uid;
    END IF;
  END IF;

  RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED', 'company_id', p_company_id);
END;
$$;

REVOKE ALL ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) TO authenticated;

COMMENT ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) IS
  '025b — consumo por tenant com FOR UPDATE; voz: franquia mensal da company + saldo_voz_extra do titular.';