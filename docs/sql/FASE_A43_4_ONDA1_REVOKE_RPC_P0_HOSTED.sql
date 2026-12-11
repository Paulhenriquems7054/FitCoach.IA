-- =============================================================================
-- FitCoach.IA — ONDA 1 — REVOKE EXECUTE RPCs P0 (Hosted)
-- Project Ref esperado: dbugchiwqwnrnnnsszel
--
-- EVIDÊNCIA: FASE_A43_3 paste 2026-12-11 (F-EXIST + F-ACL)
-- Assinaturas confirmadas no Hosted:
--   create_auth_user(text, text, jsonb)
--   insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone)
--
-- ⚠️ SOMENTE EXECUTAR APÓS:
--   1) GO explícito do responsável + janela de mudança
--   2) Confirmar Reference ID no Dashboard
--   3) Bloco PRÉ abaixo retornar EXECUTE para anon/authenticated (senão já revogado)
--
-- NÃO substitui Onda 2 (assert, trigger INSERT, policy).
-- App TS/Edge NÃO chama estas RPCs; risco principal = scripts manuais / PostgREST.
-- =============================================================================


-- ========== ONDA1-PRE — Validar estado atual (READ-ONLY) ==========
SELECT p.oid::regprocedure AS signature,
       CASE WHEN acl.grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(acl.grantee) END AS grantee,
       acl.privilege_type
FROM pg_proc p
CROSS JOIN LATERAL aclexplode(
    COALESCE(p.proacl, acldefault('f', p.proowner))
) acl
WHERE p.pronamespace = 'public'::regnamespace
  AND p.oid::regprocedure::text IN (
      'create_auth_user(text,text,jsonb)',
      'insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)'
  )
  AND acl.privilege_type = 'EXECUTE'
ORDER BY signature, grantee;

SELECT has_function_privilege('anon', 'public.create_auth_user(text,text,jsonb)', 'EXECUTE') AS anon_create_auth,
       has_function_privilege('authenticated', 'public.create_auth_user(text,text,jsonb)', 'EXECUTE') AS auth_create_auth,
       has_function_privilege('anon', 'public.insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)', 'EXECUTE') AS anon_insert_profile,
       has_function_privilege('authenticated', 'public.insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)', 'EXECUTE') AS auth_insert_profile;


-- ========== ONDA1-APPLY — REVOKE (DDL — executar só com autorização) ==========
-- Manter EXECUTE para postgres e service_role (seeds, operações internas).

REVOKE EXECUTE ON FUNCTION public.create_auth_user(text, text, jsonb) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_auth_user(text, text, jsonb) FROM anon;
REVOKE EXECUTE ON FUNCTION public.create_auth_user(text, text, jsonb) FROM authenticated;

REVOKE EXECUTE ON FUNCTION public.insert_user_profile_after_signup(
    uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone
) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.insert_user_profile_after_signup(
    uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone
) FROM anon;
REVOKE EXECUTE ON FUNCTION public.insert_user_profile_after_signup(
    uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone
) FROM authenticated;


-- ========== ONDA1-POST — Validar pós-REVOKE (READ-ONLY) ==========
-- Esperado: anon/auth/PUBLIC sem EXECUTE; postgres/service_role podem manter.

SELECT has_function_privilege('anon', 'public.create_auth_user(text,text,jsonb)', 'EXECUTE') AS anon_create_auth,
       has_function_privilege('authenticated', 'public.create_auth_user(text,text,jsonb)', 'EXECUTE') AS auth_create_auth,
       has_function_privilege('anon', 'public.insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)', 'EXECUTE') AS anon_insert_profile,
       has_function_privilege('authenticated', 'public.insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)', 'EXECUTE') AS auth_insert_profile;

-- Teste manual pós-deploy (app): cadastro B2C via auth.signUp + handle_new_user deve continuar.
-- Teste T-12/T-13: PostgREST RPC deve negar para anon.


-- ========== ONDA1-ROLLBACK — SOMENTE EMERGÊNCIA (REABRE P0 — aprovação explícita) ==========
/*
GRANT EXECUTE ON FUNCTION public.create_auth_user(text, text, jsonb) TO anon, authenticated;

GRANT EXECUTE ON FUNCTION public.insert_user_profile_after_signup(
    uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone
) TO anon, authenticated;
*/