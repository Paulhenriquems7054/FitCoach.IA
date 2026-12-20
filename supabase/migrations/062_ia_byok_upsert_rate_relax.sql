-- ============================================================================
-- FitCoach.IA — 062: limite byok_upsert menos agressivo na ativação guiada
-- Depende de: 051 (consume BYOK sem inflight)
-- ============================================================================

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
    WHEN p_operation = 'byok_upsert' THEN 12
    WHEN p_operation = 'byok_validate' THEN 20
    WHEN p_operation = '__global__' THEN 120
    ELSE 60
  END;
$$;

REVOKE ALL ON FUNCTION public._ai_proxy_rate_limit_for_operation(TEXT) FROM PUBLIC;

COMMENT ON FUNCTION public._ai_proxy_rate_limit_for_operation(TEXT) IS
  '062 — byok_upsert 12/min e byok_validate 20/min para wizard de ativação.';