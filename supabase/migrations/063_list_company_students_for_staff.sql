-- FitCoach.IA — Listagem de alunos para staff (contorna RLS legado em company_licenses)
-- Depende de: 022/023 (licenças/memberships), 040 (company_memberships)
-- LOCAL — aplicar no Hosted conforme docs/MIGRATIONS_BILLING_ORDER.md

CREATE OR REPLACE FUNCTION public._staff_may_list_company_students(
  p_uid UUID,
  p_company_id UUID
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF p_uid IS NULL OR p_company_id IS NULL THEN
    RETURN false;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.companies c
    WHERE c.id = p_company_id AND c.owner_id = p_uid
  ) THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.company_memberships m
    WHERE m.company_id = p_company_id
      AND m.user_id = p_uid
      AND m.status = 'active'
      AND lower(trim(m.role)) IN (
        'owner', 'admin', 'instructor', 'personal_trainer',
        'trainer', 'receptionist', 'personal'
      )
  ) THEN
    RETURN true;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.users u
    WHERE u.id = p_uid
      AND u.gym_role = 'admin'
      AND u.gym_id = p_company_id::text
  ) THEN
    RETURN true;
  END IF;

  RETURN false;
END;
$$;

REVOKE ALL ON FUNCTION public._staff_may_list_company_students(UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._staff_may_list_company_students(UUID, UUID) FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.list_company_students_for_staff(p_company_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  uid UUID := auth.uid();
BEGIN
  IF uid IS NULL OR p_company_id IS NULL THEN
    RETURN jsonb_build_object('ok', false, 'error', 'unauthorized');
  END IF;

  IF NOT public._staff_may_list_company_students(uid, p_company_id) THEN
    RETURN jsonb_build_object('ok', false, 'error', 'forbidden');
  END IF;

  RETURN jsonb_build_object(
    'ok', true,
    'students', COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'id', u.id,
          'nome', u.nome,
          'username', u.username,
          'gym_id', u.gym_id,
          'gym_role', u.gym_role,
          'tenant_role', u.tenant_role,
          'academy_id', u.academy_id
        )
        ORDER BY u.nome NULLS LAST, u.username NULLS LAST
      )
      FROM (
        SELECT DISTINCT candidate_uid AS id
        FROM (
          SELECT cl.user_id AS candidate_uid
          FROM public.company_licenses cl
          WHERE cl.company_id = p_company_id
            AND cl.status = 'active'
            AND (cl.seat_role IS NULL OR cl.seat_role = 'student')
          UNION
          SELECT m.user_id
          FROM public.company_memberships m
          WHERE m.company_id = p_company_id
            AND m.status = 'active'
            AND m.role = 'student'
        ) linked
      ) ids
      JOIN public.users u ON u.id = ids.id
    ), '[]'::jsonb)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.list_company_students_for_staff(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.list_company_students_for_staff(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.list_company_students_for_staff(UUID) TO authenticated;

COMMENT ON FUNCTION public.list_company_students_for_staff(UUID) IS
  'Staff autorizado lista alunos (licença + membership student) sem depender de RLS legado gym_role=admin.';