-- ============================================================================
-- FitCoach.IA — 025: consumo IA por company_id + vínculos na RPC 017
-- Depende de: 016 (consumo), 017 (platform auth), 023 (licenças/memberships)
-- LOCAL ONLY — não aplicar no Hosted sem autorização.
-- ============================================================================

-- Uso mensal por tenant (aluno em várias academias)
CREATE TABLE IF NOT EXISTS public.company_monthly_usage (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  periodo_mes TEXT NOT NULL,
  uso_texto INTEGER NOT NULL DEFAULT 0,
  uso_imagem INTEGER NOT NULL DEFAULT 0,
  uso_voz_minutos INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_company_monthly_usage UNIQUE (user_id, company_id, periodo_mes)
);

ALTER TABLE public.company_monthly_usage ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.company_monthly_usage FROM PUBLIC;
REVOKE ALL ON TABLE public.company_monthly_usage FROM anon;
REVOKE ALL ON TABLE public.company_monthly_usage FROM authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.company_monthly_usage TO service_role;

COMMENT ON TABLE public.company_monthly_usage IS
  '025 — contadores de uso IA por usuário, academia e mês; mutação só via RPC SECURITY DEFINER.';

-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.user_has_active_student_license(
  p_user_id UUID,
  p_company_id UUID
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.company_licenses cl
    WHERE cl.user_id = p_user_id
      AND cl.company_id = p_company_id
      AND cl.status = 'active'
      AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
  );
$$;

REVOKE ALL ON FUNCTION public.user_has_active_student_license(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.user_has_active_student_license(UUID, UUID) FROM anon;
-- Somente funções internas / service_role; cliente usa RPCs abaixo.

-- Staff: membership ativa na company
CREATE OR REPLACE FUNCTION public.user_has_active_company_membership(
  p_user_id UUID,
  p_company_id UUID,
  p_roles TEXT[] DEFAULT ARRAY['owner', 'admin', 'instructor', 'personal_trainer', 'trainer', 'receptionist']
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.company_memberships m
    WHERE m.user_id = p_user_id
      AND m.company_id = p_company_id
      AND m.status = 'active'
      AND m.role = ANY (p_roles)
  );
$$;

-- Convite staff: membership sem sobrescrever vínculo aluno
CREATE OR REPLACE FUNCTION public.link_staff_company_membership(
  p_company_id UUID,
  p_role TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_role TEXT := lower(trim(COALESCE(p_role, '')));
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'not_authenticated');
  END IF;
  IF p_company_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'invalid_company');
  END IF;
  IF v_role IN ('student', '') THEN
    RETURN jsonb_build_object('ok', false, 'error', 'use_join_code');
  END IF;

  INSERT INTO public.company_memberships (company_id, user_id, role, status, consumes_seat)
  VALUES (p_company_id, uid, v_role, 'active', false)
  ON CONFLICT ON CONSTRAINT unique_company_membership_user DO UPDATE
  SET status = 'active',
      role = EXCLUDED.role,
      updated_at = NOW();

  RETURN jsonb_build_object('ok', true, 'company_id', p_company_id, 'role', v_role);
END;
$$;

REVOKE ALL ON FUNCTION public.link_staff_company_membership(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.link_staff_company_membership(UUID, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.link_staff_company_membership(UUID, TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.verificar_limite_antes_uso(UUID, TEXT, INTEGER);

CREATE OR REPLACE FUNCTION public.verificar_limite_antes_uso(
  p_user_id UUID,
  p_tipo_uso TEXT,
  p_quantidade INTEGER DEFAULT 1,
  p_company_id UUID DEFAULT NULL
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
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_current_month TEXT := TO_CHAR(NOW(), 'YYYY-MM');
  v_modo_demo BOOLEAN;
  v_interacoes_demo INTEGER;
  v_limite_texto INTEGER;
  v_limite_imagem INTEGER;
  v_limite_voz INTEGER;
  v_uso_texto INTEGER := 0;
  v_uso_imagem INTEGER := 0;
  v_uso_voz INTEGER := 0;
  v_saldo_voz_extra INTEGER;
  v_company_status TEXT;
BEGIN
  IF v_caller IS NULL THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Não autenticado'::TEXT;
    RETURN;
  END IF;

  IF p_user_id IS DISTINCT FROM v_caller AND auth.role() IS DISTINCT FROM 'service_role' THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Não autorizado'::TEXT;
    RETURN;
  END IF;

  SELECT u.modo_demo, u.interacoes_demo_usadas, u.saldo_voz_extra
  INTO v_modo_demo, v_interacoes_demo, v_saldo_voz_extra
  FROM public.users u
  WHERE u.id = p_user_id;

  IF NOT FOUND THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Usuário não encontrado'::TEXT;
    RETURN;
  END IF;

  IF p_company_id IS NULL THEN
    IF v_modo_demo AND COALESCE(v_interacoes_demo, 0) < 3 THEN
      RETURN QUERY SELECT true, 3, COALESCE(v_interacoes_demo, 0), 3 - COALESCE(v_interacoes_demo, 0), 'Modo demo ativo'::TEXT;
      RETURN;
    END IF;
    RETURN QUERY SELECT false, 0, 0, 0, 'Informe a academia ativa (vínculo obrigatório).'::TEXT;
    RETURN;
  END IF;

  IF NOT public.user_has_active_student_license(p_user_id, p_company_id) THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Sem licença ativa nesta academia.'::TEXT;
    RETURN;
  END IF;

  SELECT c.limite_texto, c.limite_imagem, c.limite_voz, c.status
  INTO v_limite_texto, v_limite_imagem, v_limite_voz, v_company_status
  FROM public.companies c
  WHERE c.id = p_company_id;

  IF NOT FOUND OR v_company_status IS DISTINCT FROM 'active' THEN
    RETURN QUERY SELECT false, 0, 0, 0, 'Academia indisponível.'::TEXT;
    RETURN;
  END IF;

  SELECT cm.uso_texto, cm.uso_imagem, cm.uso_voz_minutos
  INTO v_uso_texto, v_uso_imagem, v_uso_voz
  FROM public.company_monthly_usage cm
  WHERE cm.user_id = p_user_id
    AND cm.company_id = p_company_id
    AND cm.periodo_mes = v_current_month;

  v_uso_texto := COALESCE(v_uso_texto, 0);
  v_uso_imagem := COALESCE(v_uso_imagem, 0);
  v_uso_voz := COALESCE(v_uso_voz, 0);

  CASE p_tipo_uso
    WHEN 'texto' THEN
      IF v_uso_texto + p_quantidade > COALESCE(v_limite_texto, 0) THEN
        RETURN QUERY SELECT false, COALESCE(v_limite_texto, 0), v_uso_texto,
          GREATEST(0, COALESCE(v_limite_texto, 0) - v_uso_texto),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT true, COALESCE(v_limite_texto, 0), v_uso_texto,
          COALESCE(v_limite_texto, 0) - v_uso_texto, ''::TEXT;
      END IF;
    WHEN 'imagem' THEN
      IF v_uso_imagem + p_quantidade > COALESCE(v_limite_imagem, 0) THEN
        RETURN QUERY SELECT false, COALESCE(v_limite_imagem, 0), v_uso_imagem,
          GREATEST(0, COALESCE(v_limite_imagem, 0) - v_uso_imagem),
          'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
      ELSE
        RETURN QUERY SELECT true, COALESCE(v_limite_imagem, 0), v_uso_imagem,
          COALESCE(v_limite_imagem, 0) - v_uso_imagem, ''::TEXT;
      END IF;
    WHEN 'voz' THEN
      DECLARE
        v_total INTEGER;
        v_usado INTEGER;
      BEGIN
        v_total := COALESCE(v_limite_voz, 0) + COALESCE(v_saldo_voz_extra, 0);
        v_usado := v_uso_voz;
        IF v_usado + p_quantidade > v_total THEN
          RETURN QUERY SELECT false, v_total, v_usado, GREATEST(0, v_total - v_usado),
            'Você atingiu o limite da sua conta. Adquira recarga FitVoice.'::TEXT;
        ELSE
          RETURN QUERY SELECT true, v_total, v_usado, v_total - v_usado, ''::TEXT;
        END IF;
      END;
    ELSE
      RETURN QUERY SELECT false, 0, 0, 0, 'Tipo de uso inválido'::TEXT;
  END CASE;
END;
$$;

REVOKE ALL ON FUNCTION public.verificar_limite_antes_uso(UUID, TEXT, INTEGER, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.verificar_limite_antes_uso(UUID, TEXT, INTEGER, UUID) TO authenticated;

-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS public.academy_consume_usage(TEXT, INTEGER);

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
  v_check RECORD;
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

  SELECT * INTO v_check FROM public.verificar_limite_antes_uso(uid, p_tipo_uso, p_quantidade, p_company_id) LIMIT 1;
  IF NOT COALESCE(v_check.pode_usar, false) THEN
    RETURN jsonb_build_object(
      'ok', false,
      'code', 'LIMIT_EXCEEDED',
      'message', COALESCE(v_check.mensagem, 'Limite excedido')
    );
  END IF;

  INSERT INTO public.company_monthly_usage (user_id, company_id, periodo_mes, uso_texto, uso_imagem, uso_voz_minutos)
  VALUES (uid, p_company_id, v_current_month, 0, 0, 0)
  ON CONFLICT ON CONSTRAINT uq_company_monthly_usage DO NOTHING;

  IF p_tipo_uso = 'texto' THEN
    UPDATE public.company_monthly_usage
    SET uso_texto = uso_texto + p_quantidade, updated_at = NOW()
    WHERE user_id = uid AND company_id = p_company_id AND periodo_mes = v_current_month;
  ELSIF p_tipo_uso = 'imagem' THEN
    UPDATE public.company_monthly_usage
    SET uso_imagem = uso_imagem + p_quantidade, updated_at = NOW()
    WHERE user_id = uid AND company_id = p_company_id AND periodo_mes = v_current_month;
  ELSIF p_tipo_uso = 'voz' THEN
    UPDATE public.company_monthly_usage
    SET uso_voz_minutos = uso_voz_minutos + p_quantidade, updated_at = NOW()
    WHERE user_id = uid AND company_id = p_company_id AND periodo_mes = v_current_month;
  END IF;

  -- Espelho legado (opcional, uma linha users) — não usa academias_id como fonte de limite
  PERFORM set_config('app.trusted_billing_mutation', 'usage_consume', true);
  PERFORM set_config('app.billing_trusted_uid', uid::text, true);

  RETURN jsonb_build_object('ok', true, 'code', 'CONSUMED', 'company_id', p_company_id);
END;
$$;

REVOKE ALL ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) TO authenticated;

-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_platform_authorization_context()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    uid UUID := auth.uid();
    v_roles TEXT[];
    v_gym_role TEXT;
    v_tenant_role TEXT;
    v_gym_id TEXT;
    v_academy_id UUID;
    v_licenses JSONB;
    v_memberships JSONB;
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

    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'company_id', cl.company_id,
      'kind', 'student_license',
      'seat_role', cl.seat_role,
      'status', cl.status
    )), '[]'::jsonb)
    INTO v_licenses
    FROM public.company_licenses cl
    WHERE cl.user_id = uid AND cl.status = 'active';

    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'company_id', m.company_id,
      'role', m.role,
      'status', m.status,
      'consumes_seat', m.consumes_seat
    )), '[]'::jsonb)
    INTO v_memberships
    FROM public.company_memberships m
    WHERE m.user_id = uid AND m.status = 'active';

    RETURN jsonb_build_object(
        'ok', true,
        'user_id', uid,
        'platform_roles', to_jsonb(v_roles),
        'is_platform_super_admin', 'platform_super_admin' = ANY(v_roles),
        'is_platform_developer', 'platform_developer' = ANY(v_roles),
        'gym_role', v_gym_role,
        'tenant_role', v_tenant_role,
        'gym_id', v_gym_id,
        'academy_id', v_academy_id,
        'company_licenses', v_licenses,
        'company_memberships', v_memberships
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_platform_authorization_context() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_platform_authorization_context() TO authenticated;

COMMENT ON FUNCTION public.academy_consume_usage(TEXT, INTEGER, UUID) IS
  '025 — consumo por company_id validado em company_licenses; demo sem company.';
COMMENT ON FUNCTION public.get_platform_authorization_context() IS
  '025 — inclui company_licenses e company_memberships ativos (multi-tenant).';