# Ordem de migrations — billing Fase 1

**Não há evidência no repositório de que 010/011/012 já foram aplicadas no Supabase Hosted** (apenas arquivos locais). Tratar 010–012 como pacote sequencial para staging.

| Ordem | Arquivo | Função |
|-------|---------|--------|
| 0 | `009b_b2b_codes_baseline.sql` | **Se** `b2b_codes` não existir (erro `42P01` na 011/012) |
| 1 | `010_billing_security_phase1.sql` | RLS assinaturas/pagamentos, trigger base, trial/cancel RPC, idempotência Stripe/Cakto |
| 2 | `011_phase1_gap_closure.sql` | Master/B2B/recarga RPCs |
| 3 | `012_audit_remediation.sql` | Trigger ampliado, RPCs legadas, recarga atômica, B2B idempotência, master admin |
| 3b | `012b_academy_tables_baseline.sql` | **Se** erro P0001: `academy_subscriptions` / `student_academy_links` / `app_plans` ausentes |
| 4 | `013_academy_activation_security.sql` | RPC ativação academia, RLS `academy_subscriptions`, sem INSERT cliente em links |
| 5 | `014_academy_activation_code_protection.sql` | Oculta `activation_code`, RPC `get_student_academy_access`, REVOKE SELECT cliente |
| 6 | `015_academy_links_select_privilege_hardening.sql` | REVOKE SELECT tabela `student_academy_links` (PUBLIC/anon/authenticated) |
| 7 | `016_usage_consumption_security.sql` | RPC consumo voz/texto/academia; trigger estende colunas `uso_*`; trusted `usage_consume` |
| 8 | `017_platform_authorization_foundation.sql` | `platform_admin_roles`, RPC autorização, `update_own_profile`, proteção `username` |
| 9 | `018_user_insert_privilege_hardening.sql` | Trigger INSERT em `users`, `handle_new_user` trusted, policy INSERT `auth.uid() = id` |
| 10 | `019_insert_trusted_kinds_restriction.sql` | INSERT trusted só `auth_profile_provision` / `trusted_user_provision` (021-A.4.1) |
| 11a | `020a_coupon_preview_additive.sql` | Preview + `check_coupon_payment_access` → preview; **não** altera apply legado nem triggers (023-B.3) |
| 11b | `020b_coupon_apply_transactional_consolidation.sql` | Apply transacional/idempotente; remove triggers de contador; substitui apply da 012 (023-B.3) |
| 12 | `021_coupon_rls_and_privilege_hardening.sql` | RLS coupons/user_coupon_links + REVOKE cliente; grants das 6 RPCs + preview/check (023-B.3) |
| 13 | `022_join_code_shared_adhesion.sql` | **024.6** — `join_code`, `company_memberships`, RPC preview/redeem/rotate, auditoria; **não aplicar em prod sem autorização** |
| 14 | `022b_join_code_privilege_hardening.sql` | **024.6.3** — REVOKE EXECUTE em helpers join; reafirma grants RPC |
| 15 | `023_join_code_seat_role.sql` | **024.6.3** — `seat_role`, contagem aluno, REVOKE mutação cliente em `company_licenses`, `get_user_company_links` |
| 16 | `023b_redeem_master_owner_only.sql` | **024.6.3** — `redeem_master_code` só owner/admin; alunos → join_code |
| 17 | `024_deprecate_rpc_013_student_adhesion.sql` | **024.7** — RPC 013 preview/redeem retornam `deprecated_use_join_code`; adesão aluno só join_code (arquivo local — validar apply Hosted) |
| 18 | `025_multi_tenant_usage_and_platform_links.sql` | **024.8.2** — `company_monthly_usage`, consumo/limite com `p_company_id`, RPC 017 com links, `link_staff_company_membership` |
| 19 | `025b_remediation_multiacademy_security.sql` | **024.8.4** — `link_staff` exige convite; consumo com `FOR UPDATE` + `saldo_voz_extra`; **local até apply Hosted** |
| 20 | `026_platform_provision_company_join_slug.sql` | **045** — normalização mnemônica do `join_code`, `allocate_unique_join_code_from_name`, RPC `provision_company_for_platform_super_admin`, rotação Super Admin; **não aplicar no Hosted sem autorização** |
| 21 | `027_owner_claim_and_provision_commercial.sql` | **046** — `redeem_master_code` endurecido (JSONB, owner único, e-mail), provisionamento com `commercial_kind` + `validity_days`; **depende de 026; não aplicar no Hosted sem autorização** |
| 22 | `028_master_claim_p1_hardening.sql` | **046.2** — e-mail confirmado, rate limit master (`master_claim_attempts`), preservação multi-academia no apply; **após 027** |
| 23 | `029_master_claim_staging_hardening.sql` | **046.4** — rate limit transacional, retenção/purge, anti-enumeração, papéis profissionais, provision sem SQLERRM; **após 028** |
| 24 | `030_user_ai_credentials_byok.sql` | **047.1** — credenciais Gemini criptografadas por usuário (BYOK), RPC `get_ai_credential_status`; **após 029**; deploy Edge `ai-byok-credential` + `ai-proxy` |
| 25 | `031_ai_proxy_rate_limiting.sql` | **047.2-B** — rate limit técnico ai-proxy (buckets + inflight), RPC `ai_proxy_rate_limit_consume` / `release`; **após 030** |
| 26 | `032_users_billing_trigger_schema_safe.sql` | Trigger `protect_users_billing_columns` compara colunas via JSONB (evita `42703` se `users` não tiver colunas legadas como `subscription_active`) |
| 27 | `033_platform_bootstrap_company_owner.sql` | RPC `platform_bootstrap_company_owner` — Super Admin vincula user Auth como owner após provisionamento (Edge `platform-provision-gym-admin`) |
| 28 | `034_provision_academy_prerequisites.sql` | `generate_master_code` + planos B2B em `subscription_plans` (corrige `provision_failed` no Painel Master) |
| 29 | `036_list_companies_platform_super_admin.sql` | RPC `list_companies_for_platform_super_admin` — lista academias no Painel Master / Dashboard |
| 30 | `037_update_company_platform_super_admin.sql` | RPC `update_company_for_platform_super_admin` — editar academia no Painel Master |
| 31 | `038_pending_company_admin_claim_hint.sql` | RPC `get_pending_company_admin_claim_hint` — redireciona admin da academia ao claim |
| 32 | `039_redeem_master_schema_safe.sql` | Claim master tolerante (`join_code_events`, `academias_id`); falha técnica → `claim_failed` — **após 029** |
| 33 | `040_company_memberships_baseline.sql` | Cria `company_memberships` se ausente (obrigatório para `redeem_master_code`) — **após 039** |
| 34 | `041_redeem_master_ensure_user_profile.sql` | Cria `public.users` a partir de `auth.users` antes do claim (Add User sem trigger) — **após 040** |
| 35 | `042_redeem_apply_hardening.sql` | Apply schema-tolerante + `master_claim_attempts.outcome` com SQLERRM — **após 041** |
| 36 | `043_redeem_apply_no_seat_role.sql` | Claim sem exigir `company_licenses.seat_role` (banco legado) — **após 042** |
| 37 | `044_redeem_apply_gym_id_uuid.sql` | `gym_id`/`academy_id` como UUID ou TEXT — **após 043** |
| 38 | `045_redeem_apply_split_columns.sql` | Tipos mistos (gym UUID + academy TEXT) — **após 044** |
| 39 | `046_users_billing_trigger_redeem_safe.sql` | Trigger billing JSONB-safe + `redeem_master` no SQL Editor — **após 045** |
| 40 | `047_redeem_apply_ensure_gym_row.sql` | Espelha `companies` em `gyms` antes do FK `users.academy_id` — **após 046** |
| 41 | `048_redeem_apply_academy_fk_safe.sql` | `academy_id` conforme FK; UUID+gyms legado ignorado — **após 047** |
| 42 | `049_redeem_apply_plan_type_safe.sql` | `plan_type` normalizado para `users_plan_type_check` — **após 048** |
| 43 | `050_student_ai_individual_consent.sql` | **IA-A.2.4** — consentimento persistente IA BYOK aluno, RPC `assert_student_ai_individual_access` / `get/set_student_ai_individual_consent`; **após 030**; estende rate limit BYOK; deploy Edges endurecidas |
| 44 | `051_ia_a26_byok_rate_profile_gate_fix.sql` | **IA-A.2.6** — BYOK no rate consume sem inflight; `assert_student_ai_individual_profile_only`; REVOKE profile gate; `users.role=developer`; **após 031 e 050** |
| 45 | `052_ia_a28_owner_teardown_consent_optout.sql` | **IA-A.2.8** — `set_student_ai_individual_consent`: opt-out só `auth.uid()` (titular); opt-in mantém gate aluno; **após 051** |
| 46 | `053_user_insert_onde2_hosted_align.sql` | **A43.5 Onda 2** — `assert_users_self_service_insert` (sem trial), `handle_new_user` + GUC, trigger INSERT OR UPDATE (046), policy `auth.uid() = id`; **após 046** e **Onda 1 REVOKE** no Hosted |
| 47 | `054_resolve_coach_context.sql` | **IA-A.5.5-R4** — RPC `public.resolve_coach_context(TEXT, UUID)` (contexto autoritativo Coach Virtual / piloto `getAICoachTip` via AI Gateway); `SECURITY DEFINER`, `auth.uid()`, fail-closed legado; **após 023** (`company_licenses` / `seat_role`) e **040** (`company_memberships`); legado academia **012b–015** recomendado se B2B ativo; ortogonal a BYOK **030–052**; **arquivo no repositório — ainda não aplicada no Supabase Hosted** (`dbugchiwqwnrnnnsszel`; autorização **P7** e runbook `docs/audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md`) |
| 48 | `055_company_payment_records_master.sql` | **MASTER-02** — `company_payment_records`, registrar/listar PIX, listagem Master enriquecida; **após 017, 036**; **não libera acesso** |
| 49 | `056_company_contract_access_master.sql` | **MASTER-03** — vigência, `release`/`suspend`/`reactivate`, eventos `master_%`; **após 055** |
| 50 | `057_master_finance_access_hardening.sql` | **MASTER-03.1** — confirmar/anular PIX, 037 endurecida, `redeem`/`release` reforçados; **substitui corpo legado da 037** — **após 056** |
| 51 | `058_master_operational_access_consolidation.sql` | **MASTER-03.3** — RPC `check_company_operational_access`, provision `pending_payment` → `inactive`; **após 057** |
| 52 | `059_check_company_operational_access_hardening.sql` | **MASTER-03.5** — auth tenant + retorno mínimo na RPC check; **após 058** |
| 53 | `060_ia_byok_profile_gate_align_student_ai_profile.sql` | **IA-BYOK** — alinha `_student_ai_individual_profile_gate` com `studentAiProfile.ts` (B2C, licença/link ativo); backfill `tenant_role`/`gym_role` aluno; **após 051** |
| 54 | `061_ia_byok_profile_gate_b2c_and_self_sync.sql` | **IA-BYOK** — gate com `role` NULL, `academias_id`, `company_memberships`; RPC `prepare_student_ai_byok_profile`; **após 060** (ou 051 se 060 já substituído) |
| 55 | `062_ia_byok_upsert_rate_relax.sql` | **IA-BYOK** — `byok_upsert` 12/min e `byok_validate` 20/min; **após 051** |
| 56 | `063_list_company_students_for_staff.sql` | RPC `list_company_students_for_staff` — gestão de alunos para staff com `company_memberships` (contorna RLS legado `gym_role=admin` em `company_licenses`); **após 022/040** |

### Pacote Painel Master (financeiro + acesso) — ordem obrigatória

Aplicar **sempre em sequência** no mesmo ambiente (dev/prod compartilhado: somente com autorização explícita):

`055` → `056` → `057` → `058` → `059`

- **Aplicação parcial não** conclui o endurecimento (ex.: só `055` ou só `056`).
- **`057` é necessária** para substituir a lógica legada de `update_company_for_platform_super_admin` (arquivo `037` no repo ainda documenta a versão antiga; no banco, `057` faz `CREATE OR REPLACE`).
- **`058`** alinha middleware/app com PostgreSQL (`check_company_operational_access`).
- **`059`** endurece a RPC check (vínculo tenant + resposta mínima).
- Pós-apply: [`docs/audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md`](audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md) + [`docs/sql/MASTER_035_HOSTED_READ_ONLY.sql`](sql/MASTER_035_HOSTED_READ_ONLY.sql).
- **Frontend + backend** devem ser homologados na **mesma release** (modais Contrato/Financeiro/Editar + RPCs acima).
- O projeto **não possui** Supabase staging separado: tratar apply como operação de produção com backup e smoke tests.

Política por modalidade: `docs/COMMERCIAL_KIND_ACCESS_POLICY.md`.

**Pré-requisitos:** tabelas `users`, `user_subscriptions`, `subscription_plans`, `recharges`, `companies`, `company_licenses`, `b2b_codes`, `cakto_webhooks`, função `get_active_licenses_count`.

**Após aplicar:** conferir `GRANT EXECUTE` de `increment_voice_balance` e `processar_recarga_paga` apenas para `service_role`.

**Rollback (staging):** restaurar backup; ou reverter funções/policies a partir do backup pré-migration.
