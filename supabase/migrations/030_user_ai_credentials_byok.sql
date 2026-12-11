-- ============================================================================
-- FitCoach.IA — 030: credenciais BYOK (Gemini por usuário)
-- Depende de: auth.users
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização explícita.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.user_ai_credentials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider TEXT NOT NULL DEFAULT 'google_gemini',
  key_ciphertext BYTEA NOT NULL,
  key_iv BYTEA NOT NULL,
  encryption_key_version SMALLINT NOT NULL DEFAULT 1,
  default_model TEXT,
  credential_hint TEXT,
  last_validated_at TIMESTAMPTZ,
  revoked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT user_ai_credentials_provider_chk CHECK (provider IN ('google_gemini'))
);

COMMENT ON TABLE public.user_ai_credentials IS
  '030 BYOK — credenciais Gemini criptografadas por titular (auth.users). Leitura de ciphertext só service_role / Edge.';

COMMENT ON COLUMN public.user_ai_credentials.credential_hint IS
  'Últimos 4 caracteres da chave (não sensível), para exibição mascarada.';

CREATE UNIQUE INDEX IF NOT EXISTS uq_user_ai_credentials_active
  ON public.user_ai_credentials (user_id, provider)
  WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_user_ai_credentials_user_id
  ON public.user_ai_credentials (user_id);

ALTER TABLE public.user_ai_credentials ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.user_ai_credentials FROM PUBLIC;
REVOKE ALL ON TABLE public.user_ai_credentials FROM anon;
REVOKE ALL ON TABLE public.user_ai_credentials FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.user_ai_credentials TO service_role;

-- Status público ao titular (sem ciphertext)
CREATE OR REPLACE FUNCTION public.get_ai_credential_status()
RETURNS JSONB
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT COALESCE(
    (
      SELECT jsonb_build_object(
        'configured', true,
        'provider', c.provider,
        'credential_hint', c.credential_hint,
        'default_model', c.default_model,
        'last_validated_at', c.last_validated_at,
        'updated_at', c.updated_at
      )
      FROM public.user_ai_credentials c
      WHERE c.user_id = auth.uid()
        AND c.revoked_at IS NULL
      ORDER BY c.created_at DESC
      LIMIT 1
    ),
    jsonb_build_object('configured', false)
  );
$$;

REVOKE ALL ON FUNCTION public.get_ai_credential_status() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_ai_credential_status() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_ai_credential_status() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_ai_credential_status() TO service_role;

COMMENT ON FUNCTION public.get_ai_credential_status() IS
  '030 BYOK — status da credencial do usuário autenticado; nunca retorna segredo.';