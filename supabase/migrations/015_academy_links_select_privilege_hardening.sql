-- ============================================================================
-- FitCoach.IA — 015: hardening de privilégios em student_academy_links
-- Depende de: 010–014 (RPCs get_student_academy_access, redeem, preview)
-- Corrige lacuna: REVOKE em coluna não neutraliza GRANT SELECT na tabela (PostgreSQL).
-- Aluno: somente RPC; sem SELECT direto na tabela.
-- ============================================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'student_academy_links'
    ) THEN
        RAISE EXCEPTION '015: public.student_academy_links ausente — aplicar 013/014 antes';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public' AND p.proname = 'get_student_academy_access'
    ) THEN
        RAISE EXCEPTION '015: RPC get_student_academy_access ausente — aplicar 014 antes';
    END IF;
END $$;

-- RLS permanece habilitado (policies 014 preservadas; camada adicional em privilégios SQL).
ALTER TABLE public.student_academy_links ENABLE ROW LEVEL SECURITY;

-- ---------------------------------------------------------------------------
-- Revoga leitura direta pela API PostgREST (anon / authenticated / PUBLIC).
-- Não revoga service_role nem postgres (owner); SECURITY DEFINER das RPCs 014 segue válido.
-- ---------------------------------------------------------------------------
REVOKE SELECT ON TABLE public.student_academy_links FROM PUBLIC;
REVOKE SELECT ON TABLE public.student_academy_links FROM anon;
REVOKE SELECT ON TABLE public.student_academy_links FROM authenticated;

REVOKE SELECT (activation_code) ON TABLE public.student_academy_links FROM PUBLIC;
REVOKE SELECT (activation_code) ON TABLE public.student_academy_links FROM anon;
REVOKE SELECT (activation_code) ON TABLE public.student_academy_links FROM authenticated;

COMMENT ON TABLE public.student_academy_links IS
'Vínculo aluno-academia. Leitura do aluno somente via get_student_academy_access(); resgate via redeem_academy_activation_code().';
