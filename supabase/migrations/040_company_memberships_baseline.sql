-- FitCoach.IA — 040: tabela company_memberships (mínimo para claim master / join_code)
-- Aplique se to_regclass('public.company_memberships') for NULL.
-- Trecho essencial de 022_join_code_shared_adhesion.sql — sem alterar redeem_*.

CREATE TABLE IF NOT EXISTS public.company_memberships (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID NOT NULL REFERENCES public.companies(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'instructor', 'personal_trainer', 'student')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'revoked', 'expired')),
  consumes_seat BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT unique_company_membership_user UNIQUE (company_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_company_memberships_company ON public.company_memberships(company_id);
CREATE INDEX IF NOT EXISTS idx_company_memberships_user ON public.company_memberships(user_id);

ALTER TABLE public.company_memberships ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.company_memberships FROM PUBLIC;
REVOKE ALL ON TABLE public.company_memberships FROM anon;
GRANT SELECT ON TABLE public.company_memberships TO authenticated;

COMMENT ON TABLE public.company_memberships IS
  '040 baseline — vínculos staff/owner; claim master insere role owner (SECURITY DEFINER).';