-- IA-A.5.5-R2 / R3 / R4 — harness isolado (NÃO usar em produção / Hosted)
-- Banco: criar manualmente fitcoach_054_r2 ou via script run_resolve_coach_context_054_r2.ps1

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS auth;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql
STABLE
SET search_path = pg_catalog
AS $$
  SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN CREATE ROLE anon NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
END $$;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT USAGE ON SCHEMA auth TO anon, authenticated;

CREATE TABLE public.users (
    id UUID PRIMARY KEY,
    username TEXT
);

CREATE TABLE public.companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL
);

CREATE TABLE public.company_licenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked', 'expired')),
    seat_role TEXT NOT NULL DEFAULT 'student' CHECK (seat_role IN ('student', 'staff', 'admin')),
    UNIQUE (company_id, user_id)
);

CREATE TABLE public.company_memberships (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'instructor', 'personal_trainer', 'student')),
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked', 'expired')),
    consumes_seat BOOLEAN NOT NULL DEFAULT false,
    UNIQUE (company_id, user_id)
);

CREATE TABLE public.academy_subscriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    academy_email TEXT NOT NULL,
    plan_slug TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'active',
    max_licenses INTEGER NOT NULL DEFAULT 20
);

CREATE TABLE public.student_academy_links (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    student_user_id UUID NOT NULL,
    academy_subscription_id UUID NOT NULL REFERENCES public.academy_subscriptions(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'blocked', 'expired'))
);

ALTER TABLE public.company_licenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_academy_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academy_subscriptions ENABLE ROW LEVEL SECURITY;

CREATE POLICY cl_own ON public.company_licenses FOR SELECT TO authenticated
    USING (user_id = auth.uid());
CREATE POLICY cm_own ON public.company_memberships FOR SELECT TO authenticated
    USING (user_id = auth.uid());
CREATE POLICY sal_own ON public.student_academy_links FOR SELECT TO authenticated
    USING (student_user_id = auth.uid());

GRANT SELECT ON public.company_licenses, public.company_memberships, public.student_academy_links TO authenticated;

-- Migration 054 aplicada em passo separado (ver FASE R2 relatório).

-- Fixtures
INSERT INTO public.users (id, username) VALUES
    ('00000000-0000-4000-8000-000000000001', 'b2c'),
    ('00000000-0000-4000-8000-000000000002', 'stu1lic'),
    ('00000000-0000-4000-8000-000000000003', 'stu2lic'),
    ('00000000-0000-4000-8000-000000000004', 'legacy1'),
    ('00000000-0000-4000-8000-000000000005', 'legacy2'),
    ('00000000-0000-4000-8000-000000000006', 'legacy_bad'),
    ('00000000-0000-4000-8000-000000000007', 'owner_u'),
    ('00000000-0000-4000-8000-000000000008', 'admin_u'),
    ('00000000-0000-4000-8000-000000000009', 'instr_u'),
    ('00000000-0000-4000-8000-000000000010', 'pt_u'),
    ('00000000-0000-4000-8000-000000000011', 'student_staff'),
    ('00000000-0000-4000-8000-000000000099', 'victim'),
    ('00000000-0000-4000-8000-000000000098', 'attacker'),
    ('00000000-0000-4000-8000-000000000020', 'dual_staff');

INSERT INTO public.companies (id, name, email) VALUES
    ('10000000-0000-4000-8000-000000000001', 'Co A', 'a@test.local'),
    ('10000000-0000-4000-8000-000000000002', 'Co B', 'b@test.local'),
    ('10000000-0000-4000-8000-000000000003', 'Co C', 'c@test.local');

INSERT INTO public.company_licenses (company_id, user_id, status, seat_role) VALUES
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002', 'active', 'student'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000003', 'active', 'student'),
    ('10000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000003', 'active', 'student'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000099', 'revoked', 'student');

INSERT INTO public.academy_subscriptions (id, academy_email, plan_slug, status) VALUES
    ('20000000-0000-4000-8000-000000000001', 'gym@t.local', 'b2b', 'active'),
    ('20000000-0000-4000-8000-000000000002', 'gym2@t.local', 'b2b', 'active'),
    ('20000000-0000-4000-8000-000000000003', 'bad@t.local', 'b2b', 'cancelled');

INSERT INTO public.student_academy_links (student_user_id, academy_subscription_id, status) VALUES
    ('00000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000001', 'active'),
    ('00000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000002', 'active'),
    ('00000000-0000-4000-8000-000000000005', '20000000-0000-4000-8000-000000000001', 'active'),
    ('00000000-0000-4000-8000-000000000006', '20000000-0000-4000-8000-000000000003', 'active');

INSERT INTO public.company_memberships (company_id, user_id, role, status) VALUES
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007', 'owner', 'active'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000008', 'admin', 'active'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000009', 'instructor', 'active'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000010', 'personal_trainer', 'active'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000011', 'student', 'active'),
    ('10000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000008', 'admin', 'revoked'),
    ('10000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000020', 'admin', 'active'),
    ('10000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000020', 'instructor', 'active');

CREATE OR REPLACE FUNCTION test_r2_assert(cond boolean, msg text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF NOT cond THEN RAISE EXCEPTION 'ASSERT FAIL: %', msg; END IF;
END;
$$;

CREATE OR REPLACE FUNCTION test_r2_call(p_uid uuid, p_intent text, p_hint uuid DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE r jsonb;
BEGIN
    PERFORM set_config('request.jwt.claim.sub', p_uid::text, true);
    PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
    SET LOCAL ROLE authenticated;
    SELECT public.resolve_coach_context(p_intent, p_hint) INTO r;
    RESET ROLE;
    RETURN r;
END;
$$;

CREATE OR REPLACE FUNCTION test_r2_run_all()
RETURNS TABLE(test_no int, label text, ok boolean, detail text)
LANGUAGE plpgsql AS $$
DECLARE r jsonb; u uuid;
BEGIN
    -- 16 sem auth
    PERFORM set_config('request.jwt.claim.sub', '', true);
    PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
    SET LOCAL ROLE authenticated;
    SELECT resolve_coach_context('student_self', NULL) INTO r;
    RESET ROLE;
    RETURN QUERY SELECT 16, 'NOT_AUTHENTICATED'::text, (r->>'code') = 'NOT_AUTHENTICATED', r->>'code';

    -- 1 B2C
    r := test_r2_call('00000000-0000-4000-8000-000000000001'::uuid, 'student_self');
    RETURN QUERY SELECT 1, 'B2C', (r->>'ok')::boolean AND r->>'context_kind' = 'student_b2c', r->>'context_kind';

    -- 2 one license
    r := test_r2_call('00000000-0000-4000-8000-000000000002'::uuid, 'student_self');
    RETURN QUERY SELECT 2, '1 licenca D1', r->>'context_kind' = 'student_company', r->>'company_id';

    -- 3 two licenses no hint
    r := test_r2_call('00000000-0000-4000-8000-000000000003'::uuid, 'student_self');
    RETURN QUERY SELECT 3, '2 licencas', r->>'code' = 'AMBIGUOUS_COMPANY', r->>'code';

    -- 4 hint valid
    r := test_r2_call('00000000-0000-4000-8000-000000000003'::uuid, 'student_company', '10000000-0000-4000-8000-000000000002'::uuid);
    RETURN QUERY SELECT 4, 'hint valido', (r->>'ok')::boolean AND r->>'company_id' = '10000000-0000-4000-8000-000000000002', r->>'company_id';

    -- 5 hint invalid
    r := test_r2_call('00000000-0000-4000-8000-000000000002'::uuid, 'student_self', '10000000-0000-4000-8000-000000000099'::uuid);
    RETURN QUERY SELECT 5, 'hint invalido', r->>'code' = 'LICENSE_NOT_FOUND', r->>'code';

    -- 6 revoked (only revoked license for victim path - user 99)
    r := test_r2_call('00000000-0000-4000-8000-000000000099'::uuid, 'student_company');
    RETURN QUERY SELECT 6, 'licenca revogada', r->>'code' = 'NO_ACTIVE_STUDENT_LICENSE', r->>'code';

    -- 7 one legacy
    r := test_r2_call('00000000-0000-4000-8000-000000000004'::uuid, 'student_self');
    RETURN QUERY SELECT 7, 'legacy 1', r->>'context_kind' = 'legacy_b2b_academy', r->>'legacy_academy_subscription_id';

    -- 8 multi legacy D3
    r := test_r2_call('00000000-0000-4000-8000-000000000005'::uuid, 'student_self');
    RETURN QUERY SELECT 8, 'legacy multi', r->>'code' = 'AMBIGUOUS_LEGACY_ACADEMY', r->>'code';

    -- 9 inactive sub
    r := test_r2_call('00000000-0000-4000-8000-000000000006'::uuid, 'student_self');
    RETURN QUERY SELECT 9, 'legacy sub inativa', r->>'code' = 'LEGACY_SUBSCRIPTION_INACTIVE', r->>'code';

    -- 10 owner D5
    r := test_r2_call('00000000-0000-4000-8000-000000000007'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 10, 'owner', (r->'permitted_actions')::text LIKE '%coach.view_company_students_meta%', (r->'permitted_actions')::text;

    -- 11 admin
    r := test_r2_call('00000000-0000-4000-8000-000000000008'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 11, 'admin', (r->'permitted_actions')::text LIKE '%coach.view_company_students_meta%', r->>'membership_role';

    -- 12 instructor D5 no meta
    r := test_r2_call('00000000-0000-4000-8000-000000000009'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 12, 'instructor', (r->'permitted_actions')::text NOT LIKE '%coach.view_company_students_meta%', (r->'permitted_actions')::text;

    -- 13 personal_trainer
    r := test_r2_call('00000000-0000-4000-8000-000000000010'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 13, 'personal_trainer', r->>'membership_role' = 'personal_trainer', (r->'permitted_actions')::text;

    -- 14 unknown role (student membership on staff intent)
    r := test_r2_call('00000000-0000-4000-8000-000000000011'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 14, 'papel student', r->>'code' = 'STAFF_ROLE_NOT_ALLOWED', r->>'code';

    -- 15 revoked membership
    r := test_r2_call('00000000-0000-4000-8000-000000000008'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000002'::uuid);
    RETURN QUERY SELECT 15, 'membership revogada', r->>'code' = 'MEMBERSHIP_NOT_FOUND', r->>'code';

    -- isolamento: attacker hint empresa da vitima
    r := test_r2_call('00000000-0000-4000-8000-000000000098'::uuid, 'student_self', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 99, 'isolamento hint', r->>'code' = 'LICENSE_NOT_FOUND', r->>'code';

    -- R3 extras staff_company
    r := test_r2_call('00000000-0000-4000-8000-000000000001'::uuid, 'staff_company');
    RETURN QUERY SELECT 17, 'R3 sem vinculo staff', r->>'code' = 'NO_ACTIVE_MEMBERSHIP', r->>'code';

    r := test_r2_call('00000000-0000-4000-8000-000000000011'::uuid, 'staff_company');
    RETURN QUERY SELECT 18, 'R3 so student sem hint', r->>'code' = 'STAFF_ROLE_NOT_ALLOWED', r->>'code';

    r := test_r2_call('00000000-0000-4000-8000-000000000008'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000003'::uuid);
    RETURN QUERY SELECT 19, 'R3 hint outra empresa', r->>'code' = 'MEMBERSHIP_NOT_FOUND', r->>'code';

    -- D4 multi staff (usuario 020: admin Co A + instructor Co B)
    r := test_r2_call('00000000-0000-4000-8000-000000000020'::uuid, 'staff_company');
    RETURN QUERY SELECT 30, 'D4.1 sem hint', (r->>'ok')::boolean IS FALSE AND r->>'code' = 'AMBIGUOUS_COMPANY', r->>'code';

    r := test_r2_call('00000000-0000-4000-8000-000000000020'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000001'::uuid);
    RETURN QUERY SELECT 31, 'D4.2 hint Co A', (r->>'ok')::boolean AND r->>'company_id' = '10000000-0000-4000-8000-000000000001' AND r->>'membership_role' = 'admin', r->>'membership_role';

    r := test_r2_call('00000000-0000-4000-8000-000000000020'::uuid, 'staff_company', '10000000-0000-4000-8000-000000000003'::uuid);
    RETURN QUERY SELECT 32, 'D4.3 hint Co C', r->>'code' = 'MEMBERSHIP_NOT_FOUND', r->>'code';

    -- R4 legacy fail-closed (mutacoes de schema — executar por ultimo)
    ALTER TABLE public.student_academy_links
      DROP CONSTRAINT IF EXISTS student_academy_links_academy_subscription_id_fkey;
    DELETE FROM public.academy_subscriptions
    WHERE id = '20000000-0000-4000-8000-000000000001';
    r := test_r2_call('00000000-0000-4000-8000-000000000004'::uuid, 'student_self');
    RETURN QUERY SELECT 40, 'R4 sub orfa', (r->>'ok')::boolean IS FALSE AND r->>'code' = 'LEGACY_SUBSCRIPTION_INACTIVE', coalesce(r->>'reason', r->>'code');

    DROP TABLE IF EXISTS public.academy_subscriptions;
    DELETE FROM public.student_academy_links WHERE student_user_id = '00000000-0000-4000-8000-000000000004';
    INSERT INTO public.student_academy_links (student_user_id, academy_subscription_id, status)
    VALUES ('00000000-0000-4000-8000-000000000004', '20000000-0000-4000-8000-000000000099', 'active');
    r := test_r2_call('00000000-0000-4000-8000-000000000004'::uuid, 'student_self');
    RETURN QUERY SELECT 41, 'R4 tabela subs ausente', (r->>'ok')::boolean IS FALSE AND r->>'code' = 'LEGACY_SUBSCRIPTION_INACTIVE' AND r->>'reason' = 'subscription_table_unavailable', r->>'reason';
END;
$$;

SELECT * FROM test_r2_run_all() ORDER BY test_no;

SELECT
    p.proname,
    pg_get_userbyid(p.proowner) AS owner,
    p.prosecdef,
    pg_get_function_identity_arguments(p.oid) AS args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context';

SELECT rolname, rolbypassrls FROM pg_roles WHERE rolname IN ('postgres', 'authenticated', 'service_role');