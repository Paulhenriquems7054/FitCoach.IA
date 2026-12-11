-- ============================================================================
-- Baseline: app_plans, academy_subscriptions, student_academy_links
-- Necessário ANTES de 013/014 se o Hosted não rodou scripts legados / webhook.
-- Dados reais de assinatura continuam a vir do webhook Cakto; isto só cria o schema.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.app_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    plan_group TEXT NOT NULL,
    billing_type TEXT NOT NULL DEFAULT 'recorrente',
    billing_period TEXT,
    price NUMERIC(10, 2) NOT NULL DEFAULT 0,
    total_checkout_price NUMERIC(10, 2),
    cakto_checkout_id TEXT,
    max_licenses INTEGER,
    minutes_voice_per_day INTEGER,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.academy_subscriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    academy_email TEXT NOT NULL,
    plan_slug TEXT NOT NULL,
    plan_group TEXT NOT NULL DEFAULT 'b2b_academia',
    cakto_checkout_id TEXT,
    cakto_transaction_id TEXT,
    amount_paid NUMERIC(10, 2),
    max_licenses INTEGER NOT NULL DEFAULT 20,
    licenses_used INTEGER NOT NULL DEFAULT 0,
    activation_code TEXT UNIQUE,
    status TEXT NOT NULL DEFAULT 'active',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_academy_subscriptions_code
    ON public.academy_subscriptions(activation_code)
    WHERE activation_code IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_academy_subscriptions_status
    ON public.academy_subscriptions(status);

CREATE TABLE IF NOT EXISTS public.student_academy_links (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    student_user_id UUID NOT NULL,
    academy_subscription_id UUID NOT NULL REFERENCES public.academy_subscriptions(id) ON DELETE CASCADE,
    activation_code TEXT,
    status TEXT NOT NULL DEFAULT 'active',
    activated_at TIMESTAMPTZ DEFAULT NOW(),
    blocked_at TIMESTAMPTZ,
    CONSTRAINT student_academy_links_status_check
        CHECK (status IN ('active', 'blocked', 'expired'))
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_student_academy_links_one_active
    ON public.student_academy_links(student_user_id)
    WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_student_academy_links_user
    ON public.student_academy_links(student_user_id);

CREATE INDEX IF NOT EXISTS idx_student_academy_links_academy
    ON public.student_academy_links(academy_subscription_id);

COMMENT ON TABLE public.academy_subscriptions IS 'Assinaturas B2B academia — baseline 012b; linhas criadas pelo webhook';
COMMENT ON TABLE public.student_academy_links IS 'Vínculo aluno ↔ academia — baseline 012b';
COMMENT ON TABLE public.app_plans IS 'Catálogo de planos (slug) — popular via seed/checklist; usado por get_student_academy_access';