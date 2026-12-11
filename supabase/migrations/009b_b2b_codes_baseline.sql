-- ============================================================================
-- Baseline: tabela b2b_codes (exigida por 011/012 issue_b2b_code)
-- Antes era aplicada só via docs/SUPABASE_MIGRATION_PAGAMENTOS.sql no Hosted.
-- Rodar ANTES de 010_billing_security_phase1.sql se o erro 42P01 ocorrer.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.b2b_codes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,
    business_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    business_name TEXT,
    plan_type TEXT NOT NULL,
    max_activations INTEGER NOT NULL DEFAULT 20,
    current_activations INTEGER NOT NULL DEFAULT 0,
    expires_at TIMESTAMPTZ,
    status TEXT NOT NULL DEFAULT 'active',
    payment_id UUID,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_b2b_codes_code ON public.b2b_codes(code);
CREATE INDEX IF NOT EXISTS idx_b2b_codes_business_id ON public.b2b_codes(business_id);
CREATE INDEX IF NOT EXISTS idx_b2b_codes_status ON public.b2b_codes(status);

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'payments'
    ) THEN
        IF NOT EXISTS (
            SELECT 1 FROM information_schema.table_constraints
            WHERE table_schema = 'public'
              AND table_name = 'b2b_codes'
              AND constraint_name = 'b2b_codes_payment_id_fkey'
        ) THEN
            ALTER TABLE public.b2b_codes
                ADD CONSTRAINT b2b_codes_payment_id_fkey
                FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE SET NULL;
        END IF;
    END IF;
END $$;

COMMENT ON TABLE public.b2b_codes IS 'Códigos B2B — baseline 009b; RLS/issue_b2b_code nas migrations 011+';