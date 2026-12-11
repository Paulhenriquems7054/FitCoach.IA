-- ============================================================================
-- FitCoach.IA — 031: rate limiting técnico do ai-proxy BYOK
-- Depende de: auth.users, 030_user_ai_credentials_byok (ordem lógica)
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização explícita.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.ai_proxy_rate_buckets (
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  operation TEXT NOT NULL,
  bucket_start TIMESTAMPTZ NOT NULL,
  request_count INTEGER NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, operation, bucket_start)
);

COMMENT ON TABLE public.ai_proxy_rate_buckets IS
  '031 — janelas de 1 minuto por usuário e operação ai-proxy. Somente service_role.';

CREATE INDEX IF NOT EXISTS idx_ai_proxy_rate_buckets_updated
  ON public.ai_proxy_rate_buckets (updated_at);

CREATE TABLE IF NOT EXISTS public.ai_proxy_inflight (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  active_count INTEGER NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.ai_proxy_inflight IS
  '031 — requisições simultâneas em voo no ai-proxy por usuário.';

ALTER TABLE public.ai_proxy_rate_buckets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_proxy_inflight ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.ai_proxy_rate_buckets FROM PUBLIC;
REVOKE ALL ON TABLE public.ai_proxy_rate_buckets FROM anon;
REVOKE ALL ON TABLE public.ai_proxy_rate_buckets FROM authenticated;
REVOKE ALL ON TABLE public.ai_proxy_inflight FROM PUBLIC;
REVOKE ALL ON TABLE public.ai_proxy_inflight FROM anon;
REVOKE ALL ON TABLE public.ai_proxy_inflight FROM authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.ai_proxy_rate_buckets TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.ai_proxy_inflight TO service_role;

-- Limites fixos no servidor (cliente não pode alterar)
CREATE OR REPLACE FUNCTION public._ai_proxy_rate_limit_for_operation(p_operation TEXT)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_operation IN ('vision', 'image_edit') THEN 20
    WHEN p_operation IN ('grounded', 'maps') THEN 15
    WHEN p_operation = 'tts' THEN 10
    WHEN p_operation = 'moderate' THEN 40
    WHEN p_operation = 'video' THEN 3
    WHEN p_operation = '__global__' THEN 120
    ELSE 60
  END;
$$;

REVOKE ALL ON FUNCTION public._ai_proxy_rate_limit_for_operation(TEXT) FROM PUBLIC;

CREATE OR REPLACE FUNCTION public.ai_proxy_rate_limit_consume(
  p_user_id UUID,
  p_operation TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_op TEXT;
  v_bucket TIMESTAMPTZ;
  v_limit_op INTEGER;
  v_limit_global INTEGER;
  v_count_op INTEGER;
  v_count_global INTEGER;
  v_max_inflight CONSTANT INTEGER := 3;
  v_stale INTERVAL := INTERVAL '5 minutes';
  v_inflight INTEGER;
  v_inflight_updated TIMESTAMPTZ;
BEGIN
  IF p_user_id IS NULL THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'unauthorized');
  END IF;

  v_op := lower(trim(both from coalesce(p_operation, 'text')));
  IF v_op = '' THEN
    v_op := 'text';
  END IF;
  IF v_op NOT IN (
    'text', 'vision', 'moderate', 'grounded', 'maps', 'tts', 'video', 'image_edit', 'live'
  ) THEN
    RETURN jsonb_build_object('allowed', false, 'code', 'operation_not_allowed');
  END IF;

  v_bucket := date_trunc('minute', clock_timestamp());

  INSERT INTO public.ai_proxy_inflight (user_id, active_count, updated_at)
  VALUES (p_user_id, 0, clock_timestamp())
  ON CONFLICT (user_id) DO NOTHING;

  SELECT active_count, updated_at
    INTO v_inflight, v_inflight_updated
  FROM public.ai_proxy_inflight
  WHERE user_id = p_user_id
  FOR UPDATE;

  IF v_inflight_updated < clock_timestamp() - v_stale AND v_inflight > 0 THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = 0, updated_at = clock_timestamp()
    WHERE user_id = p_user_id
    RETURNING active_count INTO v_inflight;
  END IF;

  IF v_inflight >= v_max_inflight THEN
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'concurrent_limit_exceeded',
      'retry_after_seconds', 30
    );
  END IF;

  UPDATE public.ai_proxy_inflight
  SET active_count = active_count + 1, updated_at = clock_timestamp()
  WHERE user_id = p_user_id;

  v_limit_op := public._ai_proxy_rate_limit_for_operation(v_op);
  v_limit_global := public._ai_proxy_rate_limit_for_operation('__global__');

  INSERT INTO public.ai_proxy_rate_buckets (user_id, operation, bucket_start, request_count, updated_at)
  VALUES (p_user_id, v_op, v_bucket, 1, clock_timestamp())
  ON CONFLICT (user_id, operation, bucket_start)
  DO UPDATE SET
    request_count = public.ai_proxy_rate_buckets.request_count + 1,
    updated_at = clock_timestamp()
  RETURNING request_count INTO v_count_op;

  IF v_count_op > v_limit_op THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = GREATEST(active_count - 1, 0), updated_at = clock_timestamp()
    WHERE user_id = p_user_id;
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'rate_limit_exceeded',
      'operation', v_op,
      'retry_after_seconds', 60
    );
  END IF;

  INSERT INTO public.ai_proxy_rate_buckets (user_id, operation, bucket_start, request_count, updated_at)
  VALUES (p_user_id, '__global__', v_bucket, 1, clock_timestamp())
  ON CONFLICT (user_id, operation, bucket_start)
  DO UPDATE SET
    request_count = public.ai_proxy_rate_buckets.request_count + 1,
    updated_at = clock_timestamp()
  RETURNING request_count INTO v_count_global;

  IF v_count_global > v_limit_global THEN
    UPDATE public.ai_proxy_inflight
    SET active_count = GREATEST(active_count - 1, 0), updated_at = clock_timestamp()
    WHERE user_id = p_user_id;
    RETURN jsonb_build_object(
      'allowed', false,
      'code', 'rate_limit_exceeded',
      'operation', '__global__',
      'retry_after_seconds', 60
    );
  END IF;

  DELETE FROM public.ai_proxy_rate_buckets
  WHERE updated_at < clock_timestamp() - INTERVAL '3 hours';

  RETURN jsonb_build_object('allowed', true, 'operation', v_op);
END;
$$;

REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) FROM anon;
REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) TO service_role;

COMMENT ON FUNCTION public.ai_proxy_rate_limit_consume(UUID, TEXT) IS
  '031 BYOK — reserva slot e consome cota por minuto; fail-closed no Edge se RPC indisponível.';

CREATE OR REPLACE FUNCTION public.ai_proxy_rate_limit_release(p_user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF p_user_id IS NULL THEN
    RETURN;
  END IF;
  UPDATE public.ai_proxy_inflight
  SET active_count = GREATEST(active_count - 1, 0), updated_at = clock_timestamp()
  WHERE user_id = p_user_id;
END;
$$;

REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_release(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_release(UUID) FROM anon;
REVOKE ALL ON FUNCTION public.ai_proxy_rate_limit_release(UUID) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.ai_proxy_rate_limit_release(UUID) TO service_role;