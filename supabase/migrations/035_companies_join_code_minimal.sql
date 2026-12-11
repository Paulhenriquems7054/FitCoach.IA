-- ============================================================================
-- Colunas join_code + join_code_events (trecho essencial da migration 022)
-- Necessário para provision_company_for_platform_super_admin (026/029).
-- Depois: aplique 034_provision_academy_prerequisites.sql e 026+029 (ou só 029 se 026 já existir).
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS join_code TEXT,
  ADD COLUMN IF NOT EXISTS join_code_version INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS join_code_rotated_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS join_code_revoked_at TIMESTAMPTZ;

CREATE UNIQUE INDEX IF NOT EXISTS idx_companies_join_code_upper
  ON public.companies (upper(trim(join_code)))
  WHERE join_code IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.join_code_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id UUID REFERENCES public.companies(id) ON DELETE SET NULL,
  actor_user_id UUID,
  event TEXT NOT NULL,
  error_code TEXT,
  code_version INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

REVOKE ALL ON TABLE public.join_code_events FROM PUBLIC;
REVOKE ALL ON TABLE public.join_code_events FROM anon, authenticated;