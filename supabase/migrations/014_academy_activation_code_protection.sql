-- ============================================================================
-- FitCoach.IA — Ocultação de activation_code e endurecimento RLS (academias)
-- Depende de: 010, 011, 012, 013
-- Falha explícita se tabelas obrigatórias não existirem.
-- ============================================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'academy_subscriptions'
    ) THEN
        RAISE EXCEPTION '014: tabela public.academy_subscriptions ausente — execute 012b_academy_tables_baseline.sql, depois 013, antes da 014';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'student_academy_links'
    ) THEN
        RAISE EXCEPTION '014: tabela public.student_academy_links ausente — execute 012b_academy_tables_baseline.sql antes da 013/014';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'app_plans'
    ) THEN
        RAISE EXCEPTION '014: tabela public.app_plans ausente — execute 012b_academy_tables_baseline.sql (e seed de planos se necessário)';
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- academy_subscriptions: nenhum SELECT direto para cliente
-- Remove TODAS as policies versionadas no repo (OR não pode deixar permissiva antiga)
-- ---------------------------------------------------------------------------
ALTER TABLE public.academy_subscriptions ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
    pol RECORD;
BEGIN
    FOR pol IN
        SELECT policyname
        FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'academy_subscriptions'
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.academy_subscriptions', pol.policyname);
    END LOOP;
END $$;

-- Sem policy para authenticated/anon: leitura apenas via service_role (bypass) ou RPC DEFINER.

REVOKE SELECT ON TABLE public.academy_subscriptions FROM anon;
REVOKE SELECT ON TABLE public.academy_subscriptions FROM authenticated;

-- ---------------------------------------------------------------------------
-- student_academy_links: sem INSERT/UPDATE/DELETE cliente; sem activation_code legível
-- ---------------------------------------------------------------------------
ALTER TABLE public.student_academy_links ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
    pol RECORD;
BEGIN
    FOR pol IN
        SELECT policyname
        FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'student_academy_links'
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS %I ON public.student_academy_links', pol.policyname);
    END LOOP;
END $$;

CREATE POLICY "student_academy_links_select_own"
    ON public.student_academy_links
    FOR SELECT TO authenticated
    USING (student_user_id = auth.uid());

CREATE POLICY "student_academy_links_service_role"
    ON public.student_academy_links
    FOR ALL TO service_role
    USING (true)
    WITH CHECK (true);

-- Histórico: coluna mantida para auditoria interna; novos resgates não gravam segredo.
ALTER TABLE public.student_academy_links
    ALTER COLUMN activation_code DROP NOT NULL;

REVOKE SELECT (activation_code) ON public.student_academy_links FROM anon;
REVOKE SELECT (activation_code) ON public.student_academy_links FROM authenticated;

-- Remove cópias do código mestre nos vínculos (o segredo permanece só em academy_subscriptions, invisível ao cliente).
UPDATE public.student_academy_links
SET activation_code = NULL
WHERE activation_code IS NOT NULL;

-- ---------------------------------------------------------------------------
-- get_student_academy_access — única leitura de assinatura pelo aluno (sem activation_code)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_student_academy_access()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    link RECORD;
    sub RECORD;
    pl RECORD;
    v_plan JSONB;
BEGIN
    IF uid IS NULL THEN
        RETURN jsonb_build_object('hasAccess', false, 'reason', 'not_authenticated');
    END IF;

    SELECT id, academy_subscription_id, status
    INTO link
    FROM public.student_academy_links
    WHERE student_user_id = uid AND status = 'active'
    ORDER BY activated_at DESC NULLS LAST
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('hasAccess', false);
    END IF;

    SELECT id, status, plan_slug
    INTO sub
    FROM public.academy_subscriptions
    WHERE id = link.academy_subscription_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'hasAccess', false,
            'linkId', link.id,
            'academySubscriptionId', link.academy_subscription_id,
            'subscriptionStatus', 'missing'
        );
    END IF;

    IF sub.status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object(
            'hasAccess', false,
            'linkId', link.id,
            'academySubscriptionId', sub.id,
            'subscriptionStatus', sub.status,
            'planSlug', sub.plan_slug
        );
    END IF;

    SELECT slug, minutes_voice_per_day, name
    INTO pl
    FROM public.app_plans
    WHERE slug = sub.plan_slug
    LIMIT 1;

    v_plan := jsonb_build_object(
        'id', sub.id,
        'status', sub.status,
        'plan_slug', sub.plan_slug
    );

    RETURN jsonb_build_object(
        'hasAccess', true,
        'linkId', link.id,
        'academySubscriptionId', sub.id,
        'subscriptionStatus', sub.status,
        'planSlug', sub.plan_slug,
        'plan', v_plan,
        'appPlan', CASE
            WHEN pl.slug IS NOT NULL THEN jsonb_build_object(
                'slug', pl.slug,
                'minutes_voice_per_day', pl.minutes_voice_per_day,
                'name', pl.name
            )
            ELSE NULL
        END
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_student_academy_access() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_student_academy_access() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_student_academy_access() TO authenticated;

-- ---------------------------------------------------------------------------
-- preview: exige autenticação; erros genéricos para reduzir enumeração
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.preview_academy_activation_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    row RECORD;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN jsonb_build_object('valid', false, 'error', 'not_authenticated');
    END IF;

    IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
        RETURN jsonb_build_object('valid', false, 'error', 'invalid_code');
    END IF;

    SELECT id, status, max_licenses, licenses_used
    INTO row
    FROM public.academy_subscriptions
    WHERE activation_code = upper(trim(p_code))
    LIMIT 1;

    IF NOT FOUND OR row.status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object('valid', false, 'error', 'invalid_code');
    END IF;

    IF row.licenses_used >= row.max_licenses THEN
        RETURN jsonb_build_object('valid', false, 'error', 'exhausted');
    END IF;

    RETURN jsonb_build_object('valid', true);
END;
$$;

REVOKE ALL ON FUNCTION public.preview_academy_activation_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.preview_academy_activation_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.preview_academy_activation_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- redeem: não replica activation_code no vínculo do aluno
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.redeem_academy_activation_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    uid UUID := auth.uid();
    sub RECORD;
    link_id UUID;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
        RAISE EXCEPTION 'invalid_code';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.student_academy_links
        WHERE student_user_id = uid AND status = 'active'
    ) THEN
        RAISE EXCEPTION 'already_linked';
    END IF;

    SELECT id, status, max_licenses, licenses_used
    INTO sub
    FROM public.academy_subscriptions
    WHERE activation_code = upper(trim(p_code))
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'not_found';
    END IF;

    IF sub.status IS DISTINCT FROM 'active' THEN
        RAISE EXCEPTION 'inactive';
    END IF;

    IF sub.licenses_used >= sub.max_licenses THEN
        RAISE EXCEPTION 'exhausted';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.student_academy_links
        WHERE student_user_id = uid AND academy_subscription_id = sub.id
    ) THEN
        RAISE EXCEPTION 'already_activated';
    END IF;

    INSERT INTO public.student_academy_links (
        student_user_id, academy_subscription_id, activation_code, status, activated_at
    ) VALUES (
        uid, sub.id, NULL, 'active', NOW()
    )
    RETURNING id INTO link_id;

    UPDATE public.academy_subscriptions
    SET licenses_used = licenses_used + 1,
        updated_at = NOW()
    WHERE id = sub.id;

    RETURN jsonb_build_object(
        'ok', true,
        'linkId', link_id,
        'academySubscriptionId', sub.id
    );
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'already_linked';
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_academy_activation_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_academy_activation_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_academy_activation_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- check_available_licenses — search_path + apenas service_role
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_available_licenses(p_academy_subscription_id UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_max_licenses INTEGER;
    v_licenses_used INTEGER;
BEGIN
    SELECT max_licenses, licenses_used
    INTO v_max_licenses, v_licenses_used
    FROM public.academy_subscriptions
    WHERE id = p_academy_subscription_id;

    IF v_max_licenses IS NULL THEN
        RETURN FALSE;
    END IF;

    RETURN v_licenses_used < v_max_licenses;
END;
$$;

REVOKE ALL ON FUNCTION public.check_available_licenses(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.check_available_licenses(UUID) FROM anon;
REVOKE ALL ON FUNCTION public.check_available_licenses(UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.check_available_licenses(UUID) TO service_role;
