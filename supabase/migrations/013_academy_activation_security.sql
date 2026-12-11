-- ============================================================================
-- FitCoach.IA — Ativação legada de academias (academy_subscriptions)
-- Depende de: 010, 011, 012 (ordem documentada em docs/MIGRATIONS_BILLING_ORDER.md)
-- ============================================================================

-- ---------------------------------------------------------------------------
-- RLS academy_subscriptions — cliente não lê nem altera assinaturas
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'academy_subscriptions'
    ) THEN
        EXECUTE 'ALTER TABLE public.academy_subscriptions ENABLE ROW LEVEL SECURITY';
        EXECUTE 'DROP POLICY IF EXISTS "academy_subscriptions_service_only" ON public.academy_subscriptions';
        EXECUTE 'DROP POLICY IF EXISTS "academy_subscriptions_deny_client" ON public.academy_subscriptions';
        EXECUTE $pol$
            CREATE POLICY "academy_subscriptions_select_linked_student"
            ON public.academy_subscriptions
            FOR SELECT TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.student_academy_links sal
                    WHERE sal.academy_subscription_id = academy_subscriptions.id
                      AND sal.student_user_id = auth.uid()
                      AND sal.status = 'active'
                )
            )
        $pol$;
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- student_academy_links — sem INSERT pelo cliente; um vínculo active por aluno
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'student_academy_links'
    ) THEN
        EXECUTE 'ALTER TABLE public.student_academy_links ENABLE ROW LEVEL SECURITY';
        EXECUTE 'DROP POLICY IF EXISTS "Users can create own academy links" ON public.student_academy_links';
        EXECUTE 'DROP POLICY IF EXISTS "student_academy_links_insert" ON public.student_academy_links';
        EXECUTE 'DROP POLICY IF EXISTS "Users can view own academy links" ON public.student_academy_links';
        EXECUTE 'CREATE POLICY "student_academy_links_select_own" ON public.student_academy_links FOR SELECT TO authenticated USING (student_user_id = auth.uid())';
        CREATE UNIQUE INDEX IF NOT EXISTS idx_student_academy_one_active
            ON public.student_academy_links(student_user_id)
            WHERE status = 'active';
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- preview_academy_activation_code — validação sem vazar metadados sensíveis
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
    IF p_code IS NULL OR length(trim(p_code)) < 4 THEN
        RETURN jsonb_build_object('valid', false, 'error', 'invalid_code');
    END IF;

    SELECT id, status, max_licenses, licenses_used
    INTO row
    FROM academy_subscriptions
    WHERE activation_code = upper(trim(p_code))
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('valid', false, 'error', 'not_found');
    END IF;

    IF row.status IS DISTINCT FROM 'active' THEN
        RETURN jsonb_build_object('valid', false, 'error', 'inactive');
    END IF;

    IF row.licenses_used >= row.max_licenses THEN
        RETURN jsonb_build_object('valid', false, 'error', 'exhausted');
    END IF;

    RETURN jsonb_build_object('valid', true);
END;
$$;

REVOKE ALL ON FUNCTION public.preview_academy_activation_code(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.preview_academy_activation_code(TEXT) TO authenticated;

-- ---------------------------------------------------------------------------
-- redeem_academy_activation_code — ativação atômica (licença + vínculo)
-- Não altera plan_type em users (acesso via student_academy_links + subscriptionService)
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
        SELECT 1 FROM student_academy_links
        WHERE student_user_id = uid AND status = 'active'
    ) THEN
        RAISE EXCEPTION 'already_linked';
    END IF;

    SELECT id, status, max_licenses, licenses_used, activation_code
    INTO sub
    FROM academy_subscriptions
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
        SELECT 1 FROM student_academy_links
        WHERE student_user_id = uid AND academy_subscription_id = sub.id
    ) THEN
        RAISE EXCEPTION 'already_activated';
    END IF;

    INSERT INTO student_academy_links (
        student_user_id, academy_subscription_id, activation_code, status, activated_at
    ) VALUES (
        uid, sub.id, upper(trim(p_code)), 'active', NOW()
    )
    RETURNING id INTO link_id;

    UPDATE academy_subscriptions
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
GRANT EXECUTE ON FUNCTION public.redeem_academy_activation_code(TEXT) TO authenticated;

-- check_available_licenses — somente service_role (legado)
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_proc
        WHERE proname = 'check_available_licenses'
        AND pg_function_is_visible(oid)
    ) THEN
        EXECUTE 'REVOKE ALL ON FUNCTION public.check_available_licenses(UUID) FROM PUBLIC';
        EXECUTE 'GRANT EXECUTE ON FUNCTION public.check_available_licenses(UUID) TO service_role';
    END IF;
END $$;
