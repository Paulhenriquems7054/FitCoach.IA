-- ============================================================================
-- FitCoach.IA — Pré-requisitos do provisionamento (Painel Master)
-- Corrige falha genérica provision_failed quando faltam planos B2B ou generate_master_code.
-- Idempotente. Aplicar no SQL Editor se cadastro de academia falhar.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.generate_master_code()
RETURNS TEXT
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  prefix TEXT := 'ACADEMIA';
  random_suffix TEXT;
  final_code TEXT;
BEGIN
  LOOP
    random_suffix := upper(substring(md5(random()::text) from 1 for 3));
    final_code := prefix || '-' || random_suffix;
    EXIT WHEN NOT EXISTS (SELECT 1 FROM public.companies c WHERE c.master_code = final_code);
  END LOOP;
  RETURN final_code;
END;
$$;

GRANT EXECUTE ON FUNCTION public.generate_master_code() TO authenticated;
GRANT EXECUTE ON FUNCTION public.generate_master_code() TO service_role;

-- Planos B2B usados pelo formulário (name = plan_type no RPC)
INSERT INTO public.subscription_plans (
  name, display_name, description, price_monthly, limits, features, is_active, is_visible
)
VALUES
  (
    'academy_starter_mini',
    'Starter Mini',
    'Academias pequenas / teste',
    149.90,
    '{"max_licenses": 10}'::jsonb,
    '[]'::jsonb,
    true,
    true
  ),
  (
    'academy_starter',
    'Pack Starter',
    'Academias pequenas',
    299.90,
    '{"max_licenses": 20}'::jsonb,
    '[]'::jsonb,
    true,
    true
  ),
  (
    'academy_growth',
    'Pack Growth',
    'Academias médias',
    649.90,
    '{"max_licenses": 50}'::jsonb,
    '[]'::jsonb,
    true,
    true
  ),
  (
    'academy_pro',
    'Pack Pro',
    'Academias grandes',
    1199.90,
    '{"max_licenses": 100}'::jsonb,
    '[]'::jsonb,
    true,
    true
  )
ON CONFLICT (name) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  limits = EXCLUDED.limits,
  is_active = true,
  updated_at = NOW();

COMMENT ON FUNCTION public.generate_master_code() IS
  'Código proprietário ACADEMIA-XXX para companies.master_code (provisionamento 045+).';