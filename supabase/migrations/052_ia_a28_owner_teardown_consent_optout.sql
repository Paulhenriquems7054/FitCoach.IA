-- ============================================================================
-- FitCoach.IA — 052 IA-A.2.8: opt-out / encerramento pelo titular sem elegibilidade
-- Depende de: 050 (consent), 051 (profile gate)
-- LOCAL ONLY — não aplicar no Supabase Hosted sem autorização explícita.
-- Corrige A27-P1-01: perda de papel de aluno não pode impedir opt-out do consentimento.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_student_ai_individual_consent(
  p_opted_in BOOLEAN,
  p_terms_version TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
  v_now TIMESTAMPTZ := clock_timestamp();
  v_profile JSONB;
  v_terms TEXT;
BEGIN
  IF uid IS NULL THEN
    RETURN jsonb_build_object('success', false, 'code', 'UNAUTHENTICATED');
  END IF;

  IF p_opted_in IS TRUE THEN
    v_profile := public._student_ai_individual_profile_gate(uid);
    IF COALESCE((v_profile->>'allowed')::boolean, false) IS NOT TRUE THEN
      RETURN jsonb_build_object(
        'success', false,
        'code', COALESCE(v_profile->>'code', 'STUDENT_PROFILE_REQUIRED')
      );
    END IF;

    v_terms := NULLIF(trim(both FROM coalesce(p_terms_version, '')), '');
    IF v_terms IS NULL THEN
      RETURN jsonb_build_object('success', false, 'code', 'TERMS_VERSION_REQUIRED');
    END IF;

    INSERT INTO public.student_ai_individual_consent (
      user_id, opted_in, terms_version, opted_in_at, opted_out_at, updated_at
    )
    VALUES (uid, true, v_terms, v_now, NULL, v_now)
    ON CONFLICT (user_id) DO UPDATE SET
      opted_in = true,
      terms_version = EXCLUDED.terms_version,
      opted_in_at = v_now,
      opted_out_at = NULL,
      updated_at = v_now;

    INSERT INTO public.student_ai_individual_consent_events (user_id, event_type, terms_version)
    VALUES (uid, 'opt_in', v_terms);

    RETURN jsonb_build_object('success', true, 'opted_in', true, 'terms_version', v_terms);
  END IF;

  -- Opt-out / encerramento: somente titular autenticado (sem gate de aluno elegível)
  INSERT INTO public.student_ai_individual_consent (user_id, opted_in, updated_at)
  VALUES (uid, false, v_now)
  ON CONFLICT (user_id) DO UPDATE SET
    opted_in = false,
    opted_out_at = v_now,
    updated_at = v_now;

  INSERT INTO public.student_ai_individual_consent_events (user_id, event_type, terms_version)
  VALUES (uid, 'opt_out', NULL);

  RETURN jsonb_build_object('success', true, 'opted_in', false);
END;
$$;

COMMENT ON FUNCTION public.set_student_ai_individual_consent(BOOLEAN, TEXT) IS
  '052 IA-A.2.8 — opt-in exige perfil aluno; opt-out apenas auth.uid() (titular).';