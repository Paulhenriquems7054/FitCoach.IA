-- Rode DEPOIS de 027 + 028 + 029 — uma linha com tudo (confirma o mesmo projeto do app).
SELECT
  current_database() AS banco,
  current_setting('request.jwt.claims', true) IS NOT NULL AS via_api,
  to_regclass('public.master_claim_attempts')::text AS tbl_master_claim_attempts,
  to_regprocedure('public.redeem_master_code(text)')::text AS fn_redeem_master_code,
  to_regprocedure('public._redeem_master_code_apply(uuid,public.companies)')::text AS fn_apply,
  to_regprocedure('public._master_claim_reserve_attempt(uuid,uuid,uuid)')::text AS fn_reserve_029,
  (
    to_regclass('public.master_claim_attempts') IS NOT NULL
    AND to_regprocedure('public.redeem_master_code(text)') IS NOT NULL
    AND to_regprocedure('public._master_claim_reserve_attempt(uuid,uuid,uuid)') IS NOT NULL
  ) AS claim_pronto_para_app;