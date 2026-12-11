-- ============================================================================
-- FitCoach.IA — 024: descontinua adesão de aluno via RPC 013 (join_code oficial)
-- Depende de: 013/014 (funções existentes), 022+ (redeem_company_join_code)
-- Não remove tabelas nem dados históricos em student_academy_links.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.preview_academy_activation_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  RETURN jsonb_build_object(
    'valid', false,
    'error', 'deprecated_use_join_code',
    'message', 'Adesão de alunos usa o código compartilhado em #/academy-join.'
  );
END;
$$;

REVOKE ALL ON FUNCTION public.preview_academy_activation_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.preview_academy_activation_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.preview_academy_activation_code(TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.redeem_academy_activation_code(p_code TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  RETURN jsonb_build_object(
    'ok', false,
    'error', 'deprecated_use_join_code',
    'message', 'Adesão de alunos usa redeem_company_join_code (código compartilhado).'
  );
END;
$$;

REVOKE ALL ON FUNCTION public.redeem_academy_activation_code(TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.redeem_academy_activation_code(TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.redeem_academy_activation_code(TEXT) TO authenticated;

COMMENT ON FUNCTION public.redeem_academy_activation_code(TEXT) IS
  '024.7 — adesão aluno descontinuada; vínculos legados em student_academy_links preservados.';