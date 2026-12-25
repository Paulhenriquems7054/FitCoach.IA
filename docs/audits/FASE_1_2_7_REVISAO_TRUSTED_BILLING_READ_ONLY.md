# FASE 1.2.7 — Revisão de Segurança do Trigger Trusted Billing e Caminhos de Mutação

**Projeto:** FitCoach.IA  
**Supabase (dev/prod único):** `dbugchiwqwnrnnnsszel`  
**Data:** 2026-12-22  
**Modo:** auditoria **READ-ONLY** no repositório local; **nenhuma** operação no Hosted, DDL/DML, migration apply, commit ou alteração de código.

**Relacionado:** complementa `docs/audits/FASE_1_2_6_AUDITORIA_TRUSTED_BILLING_READ_ONLY.md` (este arquivo **não** altera o 1.2.6).

**Fase 2 Modelo A:** não iniciada.

---

## 1. Resumo executivo

A revisão 1.2.7 corrige a interpretação do ramo **R6 (`profile_update`)** no trigger `protect_users_billing_columns()` (**053**): quando R6 é satisfeito, o trigger executa **`RETURN NEW` na linha 254** e **R7 (username) e R8 (`protected_cols`) não são avaliados**. A observação no §2.2 do relatório 1.2.6 que sugeria que R8 ainda barraria colunas como `gym_id` no mesmo UPDATE via `profile_update` está **incorreta** e é substituída por este documento.

**Contagens corrigidas (053, linhas 184–196):**

| Lista | Quantidade | Observação |
|--------|------------|------------|
| `profile_billing_cols` | **8** | Não 7 |
| `protected_cols` | **32** | Não 29 |

**Achados principais:**

1. **Incompatibilidade repo 060/061 × whitelist 053:** kinds `ia_byok_gate_align_060` e `prepare_student_ai_byok_profile` **não** estão em R5; UPDATEs de `gym_role`/`tenant_role` deveriam cair em **R8** (EXCEPTION), não em bypass — **falha de desenho no repositório** se 053 já estiver ativo na mesma base (§5–§6).
2. **`profile_update`:** única definição de GUC `profile_update` nas migrations ativas: **`update_own_profile(JSONB)`** (017, recriado implicitamente pelo corpo 053 apenas no trigger). Nenhuma Edge Function reutiliza esse kind.
3. **Bypass `service_role`:** Edges (`cakto-webhook`, `stripe-webhook`, `check-subscription-renewals`) mutam `users` via `createServiceClient()` → **R0 ignora o trigger** (§8).
4. **Campos fora de `protected_cols`:** `access_blocked`, `data_permissions`, `security_settings`, `email`, `academias_id`, contadores trial legados, etc. permanecem alteráveis por **UPDATE direto** do cliente se RLS `Users can update own profile` permitir (§9).
5. **Cliente com `.update()` em `users`:** vários serviços TypeScript ainda chamam PostgREST UPDATE (ex. `inviteService`, `academiaLimitsService`, `trialLimitsService`) — conflito potencial com trigger 053 (**fragilidade / possível regressão operacional**, não bypass de segurança).

**Veredito (§12):** **APTO COM RESSALVAS** para revisão humana e confirmação Hosted — **sem homologação de produção**.

---

## 2. Correção formal: ordem UPDATE R0–R9 (053)

Fonte: `supabase/migrations/053_user_insert_onde2_hosted_align.sql` (`protect_users_billing_columns`, linhas 175–267).

### 2.1 Fluxo (UPDATE)

```mermaid
flowchart TD
  A[BEFORE UPDATE] --> R0{auth.role = service_role?}
  R0 -->|sim| Z[RETURN NEW]
  R0 -->|não| R5{kind in whitelist R5 e billing_trusted_uid = NEW.id?}
  R5 -->|sim redeem_join + colunas vínculo| X[EXCEPTION ou RETURN NEW]
  R5 -->|sim outros| Z
  R5 -->|não| R6{kind = profile_update e auth.uid = GUC uid?}
  R6 -->|sim: só checa profile_billing_cols| Z2[RETURN NEW ou EXCEPTION PBC]
  R6 -->|não| R7{username mudou?}
  R7 -->|sim| E1[EXCEPTION]
  R7 -->|não| R8{protected_cols mudou?}
  R8 -->|sim| E2[EXCEPTION]
  R8 -->|não| R9[RETURN NEW]
```

**Ponto crítico:** o ramo **R6 termina com `RETURN NEW`** (linha 254). **R7 e R8 não executam** quando `trusted_kind = 'profile_update'` e as condições de uid/autenticação são verdadeiras.

### 2.2 O que R6 verifica

- Apenas colunas em **`profile_billing_cols`** (8):  
  `subscription_status`, `plan_type`, `gym_role`, `tenant_role`, `role`, `voice_daily_limit_seconds`, `voice_used_today_seconds`, `voice_balance_upsell`.
- Usa `users_row_columns_changed(OLD, NEW, profile_billing_cols)` — não o restante de **`protected_cols`**.

### 2.3 Colunas em `protected_cols` que **não** estão em `profile_billing_cols` (24)

Quando o caminho é **R6 (`profile_update`)**, estas colunas **não são verificadas** pelo trigger (R8 não roda):

`expiry_date`, `gym_id`, `academy_id`, `is_gym_managed`, `ai_subscription_status`, `ai_plan_type`, `ai_trial_start_at`, `ai_trial_end_at`, `subscription_active`, `trial_active`, `trial_expires_at`, `boost_minutes_balance`, `boost_expires_at`, `saldo_voz_extra`, `text_msg_count_today`, `last_usage_date`, `last_msg_date`, `trial_voice_total_seconds`, `uso_texto`, `uso_imagem`, `uso_voz_minutos`, `periodo_uso_mes`, `interacoes_demo_usadas`, `modo_demo`.

**Risco efetivo hoje:** a RPC `update_own_profile` (017) **não** inclui essas colunas no `SET`; o único kind `profile_update` no repositório é essa RPC. O risco é de **desenho**: expandir `update_own_profile` (ou adicionar outra função com o mesmo GUC) sem ampliar a checagem em R6 permitiria alteração dessas colunas **sem passar por R8**.

**Sobreposição:** `gym_role`, `tenant_role`, `role` e campos de voz estão em **ambas** as listas; R6 já os cobre no caminho `profile_update`.

### 2.4 `profile_update`: quem define o GUC?

| Origem | Arquivo | EXECUTE cliente |
|--------|---------|-----------------|
| `update_own_profile(p_fields JSONB)` | `supabase/migrations/017_platform_authorization_foundation.sql` (linhas 174–216) | **authenticated** |
| Chamadas app | `services/platformAuthorizationService.ts`, `services/supabaseService.ts` (save perfil) | — |

**Busca no repositório:** `set_config(..., 'profile_update')` aparece em **017**, no dump `backup_supabase.sql` e na lógica histórica de triggers (018/022/032/046); **nenhuma** migration 060/061, Edge Function ou RPC adicional define `profile_update`.

**Exceção mascarada:** `update_own_profile` captura `WHEN OTHERS` e devolve `{ ok: false, code: 'OPERATIONAL_ERROR' }` em vez de propagar a mensagem do trigger — relevante para diagnóstico, não para bypass.

### 2.5 R5 vs 017 (diferença de auth na whitelist billing)

No **053**, o ramo R5 **não** exige `auth.uid() IS NOT NULL` — apenas `trusted_kind` na lista e `trusted_uid = NEW.id::text`. Isso permite RPC **SECURITY DEFINER** (`redeem_master_code`, etc.) atualizar o usuário caller sem confundir uid da sessão com uid alvo. O ramo **R6** exige **`auth.uid()`** alinhado ao GUC (perfil do próprio usuário).

---

## 3. Matriz de colunas (trigger 053 + `update_own_profile`)

Legenda:

- **PBC** = em `profile_billing_cols`
- **PC** = em `protected_cols`
- **RPC** = coluna no `SET` de `update_own_profile` (017) hoje
- **R6** = bloqueio se mudar no caminho `profile_update`
- **R8** = bloqueio em UPDATE “normal” (sem R5/R6 early return)
- **Outro `profile_update`** = outra função com mesmo GUC no repo: **não há**
- **Risco** = com o código atual do repositório

### 3.1 Colunas de `protected_cols` (32)

| Coluna | PBC | RPC hoje | R6 | R8 (sem R6) | Outro `profile_update` | Risco efetivo |
|--------|-----|----------|----|-------------|-------------------------|---------------|
| subscription_status | sim | não | bloqueia | bloqueia | não | Baixo — RPC não altera; edges service_role |
| plan_type | sim | não | bloqueia | bloqueia | não | Baixo |
| gym_role | sim | não | bloqueia | bloqueia | não | Baixo via RPC; **061** tenta alterar sem whitelist |
| tenant_role | sim | não | bloqueia | bloqueia | não | Idem |
| role | sim | não | bloqueia | bloqueia | não | Baixo |
| voice_daily_limit_seconds | sim | não | bloqueia | bloqueia | não | Baixo |
| voice_used_today_seconds | sim | não | bloqueia | bloqueia | não | Cliente TS tenta UPDATE direto (`subscriptionService`) → **deve falhar** no 053 |
| voice_balance_upsell | sim | não | bloqueia | bloqueia | não | Baixo |
| expiry_date | não | não | **não checa** | bloqueia | não | Médio desenho — só RPC/edges/RPC billing |
| gym_id | não | não | **não checa** | bloqueia | não | Baixo hoje; desenho se RPC crescer |
| academy_id | não | não | **não checa** | bloqueia | não | `inviteService` UPDATE direto → falha no 053 |
| is_gym_managed | não | não | **não checa** | bloqueia | não | redeem_master (R5) |
| ai_subscription_status | não | não | **não checa** | bloqueia | não | RPC consumo/edges |
| ai_plan_type | não | não | **não checa** | bloqueia | não | Idem |
| ai_trial_start_at / ai_trial_end_at | não | não | **não checa** | bloqueia | não | Idem |
| subscription_active | não | não | **não checa** | bloqueia | não | Idem |
| trial_active / trial_expires_at | não | não | **não checa** | bloqueia | não | Idem |
| boost_* / saldo_voz_extra | não | não | **não checa** | bloqueia | não | recarga RPC / edges |
| text_msg_count_today / last_* | não | não | **não checa** | bloqueia | não | consume_* RPC |
| trial_voice_total_seconds | não | não | **não checa** | bloqueia | não | `trialLimitsService` UPDATE direto |
| uso_* / periodo_uso_mes / modo_demo / interacoes_demo_usadas | não | não | **não checa** | bloqueia | não | `academiaLimitsService` / `inviteService` |

### 3.2 Colunas sensíveis **fora** de `protected_cols` (amostra do schema)

Referência colunas: `backup_supabase.sql` (`CREATE TABLE public.users`, ~2455).

| Coluna | PBC | PC | RPC | UPDATE direto + RLS | Risco efetivo |
|--------|-----|----|----|----------------------|---------------|
| data_permissions | não | não | **sim** | possível | Médio — política de dados; sem schema server-side (ver A38) |
| security_settings | não | não | **sim** | possível | Médio |
| access_blocked | não | não | não | possível | **Alto desenho** — gate BYOK lê; só INSERT assert |
| blocked_at / blocked_by / blocked_reason | não | não | não | possível | Alto se RLS permitir auto-desbloqueio |
| email | não | não | não | possível | Médio — identidade / lookup Cakto por email |
| academias_id | não | não | não | possível (`inviteService`) | Médio — vínculo tenant sem estar em PC |
| username | não | não | **sim** | bloqueado (R7) exceto R6 | Baixo — R6 permite mudança **via RPC** (intencional 017) |
| nome, photo_url, idade, … | não | não | **sim** | possível | Baixo |
| points, discipline_score, … | não | não | não | possível | Baixo |
| trial_photo_analysis_count / trial_meal_plan_count | não | não | não | possível | Médio — limites trial fora do trigger |

---

## 4. Auditoria `trusted_user_provision`

### 4.1 Função que define o kind

| Função | Assinatura | SECURITY | search_path | EXECUTE |
|--------|------------|----------|-------------|---------|
| `ensure_public_user_profile_from_auth` | `(p_uid UUID)` | **DEFINER** | `pg_catalog, public` | **REVOKE** PUBLIC, anon, **authenticated** |

**GUC:** `trusted_user_provision` + `billing_trusted_uid = p_uid::text`.

**INSERT (`users`):** valores **fixos** no corpo (041): `plan_type='free'`, `subscription_status='active'`, `role='user'`, limites voz padrão, sem créditos upsell; metadados de `auth.users`. **Não** chama `assert_users_self_service_insert` — ramo **R1** do trigger (INSERT) permite sem assert.

**Validação de identidade:** exige linha em `auth.users` para `p_uid`; não valida que `p_uid = auth.uid()` (função só callable por outros DEFINER).

### 4.2 Callers (indiretos — não expostos ao cliente)

Todas as variantes de `_redeem_master_code_apply(p_uid, comp)` (migrations 041–049, 039, …) e fluxos `redeem_master_code` → apply.

| RPC exposta | GRANT authenticated | Caminho provisionamento |
|-------------|---------------------|-------------------------|
| `redeem_master_code(TEXT)` | sim (042+) | `ensure_public_user_profile_from_auth(uid)` antes do apply |

**Elevação comercial indevida via provision:** o INSERT fixa plano free/active/user; privilégios de academia vêm do **UPDATE** subsequente com GUC `redeem_master` (R5), não do provision. Cliente **não** pode chamar `ensure_*` diretamente.

**Outros kinds INSERT:** `auth_profile_provision` (`handle_new_user`, 053) usa **R2** + `assert_users_self_service_insert`.

---

## 5. Auditoria migration 061

**Arquivo:** `supabase/migrations/061_ia_byok_profile_gate_b2c_and_self_sync.sql`

### 5.1 `prepare_student_ai_byok_profile()`

| Aspecto | Evidência |
|---------|-----------|
| Assinatura / overloads | Única: `prepare_student_ai_byok_profile()` → `JSONB` |
| SECURITY | **DEFINER** |
| search_path | `pg_catalog, public` |
| EXECUTE | **GRANT authenticated**, service_role; REVOKE anon |
| `auth.uid()` | `uid := auth.uid()`; retorno cedo se NULL |
| Vínculo / licença | `v_may_sync` via `company_licenses`, `company_memberships`, `student_academy_links` (active, papel student) |
| GUC | `prepare_student_ai_byok_profile` + `billing_trusted_uid = uid::text` |
| UPDATE `users` | `tenant_role`, `gym_role` (CASE preserva staff), `updated_at`; WHERE exclui admin/trainer/receptionist/admin_academy |
| Exceções | **Sem** handler no UPDATE; falha propaga ao cliente |
| Elevação de papel | **Não** promove para admin; só alinha para `student` ou mantém staff |
| Gate | `_student_ai_individual_profile_gate` — **REVOKE authenticated** (interno) |

### 5.2 Compatibilidade com trigger 053

- Kind **`prepare_student_ai_byok_profile` ∉ R5** (053:227–230).
- R6 não aplica (kind diferente de `profile_update`).
- Alteração em `gym_role`/`tenant_role` ∈ **`protected_cols`** → **R8 deveria EXCEPTION** para sessão `authenticated`.

**Conclusão repo:** fluxo **não compatível** com 053 tal como escrito — RPC falharia no UPDATE salvo bypass (R0 não se aplica ao caller authenticated).

**App:** `services/studentAiConsentService.ts` → `.rpc('prepare_student_ai_byok_profile')` com fallback se função ausente.

### 5.3 `_student_ai_individual_profile_gate` (061)

Substitui 060; adiciona `company_memberships`, B2C com `role` NULL ou `user`, coluna dinâmica `academias_id`. Continua **DEFINER**, não exposta ao cliente.

---

## 6. Auditoria migration 060

**Arquivo:** `supabase/migrations/060_ia_byok_profile_gate_align_student_ai_profile.sql`

| Aspecto | Evidência |
|---------|-----------|
| GUC backfill | `ia_byok_gate_align_060` — **sem** `billing_trusted_uid` no bloco DO |
| Campos | `tenant_role`, `gym_role`, `updated_at` |
| Contexto DO | `DO $$ ... $$` na migração (sessão superuser típica, **não** `service_role` no trigger) |
| Trigger | **Dispara** em UPDATE (053: BEFORE UPDATE). Postgres **não** ignora trigger por ser migration |
| Whitelist | Kind **não** listado em R5 → cai em R8 se `gym_role`/`tenant_role` mudarem |
| Exceções | DO **sem** `EXCEPTION`; falha aborta migration |
| Escopo UPDATE | Usuários com licença ativa `company_licenses` (student seat); preserva staff nos CASE |
| Risco backfill indevido | WHERE limita a titulares de licença student; staff preservado — escopo lógico OK; **problema é autorização trigger**, não seleção WHERE |

**Hipótese Hosted:** se 060 foi aplicado com sucesso, o Hosted pode ter corpo de trigger **diferente** de 053, trigger ausente temporariamente, ou ordem de apply distinta — **não verificado nesta sessão**.

---

## 7. Kinds `app.trusted_billing_mutation` vs whitelist 053

| Kind | Definido em (exemplos) | Na whitelist R5 (053)? |
|------|------------------------|-------------------------|
| service_role | — | bypass R0 |
| trusted_user_provision | 041 | INSERT R1 |
| auth_profile_provision | 053 `handle_new_user` | INSERT R2 |
| redeem_master | 041–049, redeem flows | **sim** |
| redeem_join | 022–023, 026, 057 | **sim** (sub-ramo vínculo) |
| b2b_code | 011, 012 | **sim** |
| webhook | (legado RPC; edges não usam) | **sim** |
| recharge_apply | 012, 011 | **sim** |
| coupon_apply | 012, 020b | **sim** |
| trial_server | 018 whitelist | **sim** |
| usage_consume | 016, 025 | **sim** |
| profile_update | 017 | **R6** (não R5) |
| ia_byok_gate_align_060 | 060 | **não** |
| prepare_student_ai_byok_profile | 061 | **não** |

---

## 8. Edges: `service_role` e mutações em `users`

Todas usam `createServiceClient()` → JWT **service_role** → **R0 RETURN NEW** (trigger não restringe). A whitelist `webhook` no Postgres **não** é setada por estas Edges.

### 8.1 `cakto-webhook/index.ts`

| Linha (aprox.) | Operação | Campos | Validação prévia | Idempotência |
|----------------|----------|--------|------------------|--------------|
| 555 | SELECT | `id` | user_id resolvido no fluxo B2C | — |
| 688–693 | **UPDATE** | `subscription_status: 'active'`, `updated_at` | plano, evento pago, user existe | `cakto_webhooks` insert 23505 → OK duplicate |
| 740–742 | SELECT | nome, username | team B2B | — |
| 818–821 | SELECT | `id` by `email` | recarga | — |
| 1227–1229 | SELECT | `id` by email | B2C manual | — |
| 860–873 | RPC | `register_and_apply_cakto_recharge` | transactionId, userId | lógica na RPC |

**Auth:** header `x-webhook-secret` timing-safe vs `CAKTO_WEBHOOK_SECRET`.

**Nota:** B2C completo também grava `user_subscriptions`; UPDATE em `users` é parcial (status, não `plan_type` no trecho 688).

### 8.2 `stripe-webhook/index.ts`

| Linha (aprox.) | Operação | Campos | Validação | Idempotência |
|----------------|----------|--------|-----------|--------------|
| 127 | SELECT | `id` | metadata `user_id`, plano, valor | `stripe_webhook_events` por `event.id` |
| 163–170 | **UPDATE** | `plan_type`, `subscription_status`, `expiry_date` | checkout paid, amount | evento duplicado → 200 sem reprocessar |
| 212–215 | **UPDATE** | `subscription_status` | sub Stripe mapeada | idem |

**Auth:** assinatura Stripe (`verifyStripeWebhookSignature`).

**Risco:** `user_id` vem de **metadata** do checkout (confiança no processo que criou a sessão).

### 8.3 `check-subscription-renewals/index.ts`

| Linha (aprox.) | Operação | Campos | Validação | Idempotência |
|----------------|----------|--------|-----------|--------------|
| 143–148, 182–187 | **UPDATE** | `plan_type: 'free'`, `subscription_status: 'expired'` | Bearer `RENEWAL_CHECK_TOKEN`; itera `user_subscriptions` | lock `renewal_job_lock` |

**Risco operacional:** ramos que expiram sem renovação verificada (skip Cakto/Stripe) — desenho de negócio, não bypass de trigger.

### 8.4 `platform-provision-gym-admin/index.ts`

| Linha (aprox.) | Operação | Campos | Validação |
|----------------|----------|--------|-----------|
| 146–149 | SELECT | `username` | `requireAuthenticatedUser` + `platform_bootstrap_company_owner` RPC |

**Sem INSERT/UPDATE** em `users` nesta Edge — perfil Auth + bootstrap RPC.

---

## 9. Caminhos de mutação no cliente (TypeScript)

Política RLS herdada (007): **`Users can update own profile`** — `USING/WITH CHECK (auth.uid() = id)`.

| Arquivo | Mutação | Colunas | Compatível 053? |
|---------|---------|---------|------------------|
| `update_own_profile` RPC | RPC | allowlist 017 | **Sim** (R6) |
| `inviteService.ts` ~265 | `.update()` | `academy_id`, `tenant_role`, `academias_id`, uso_* | **Não** (PC / tenant_role) |
| `academiaLimitsService.ts` | `.update()` | uso_*, modo_demo | **Não** |
| `trialLimitsService.ts` | `.update()` | trial_voice_total_seconds | **Não** |
| `subscriptionService.ts` | `.update()` | voice_used_today_seconds | **Não** |
| `subscriptionRenewalService.ts` | `.update()` | expiry_date, subscription_status | **Não** |
| `accountDeletionService.ts` | `.update()` / delete | anonimização | parcial |

**Interpretação:** com trigger 053 ativo, vários fluxos legados do frontend **devem falhar** até migrarem para RPCs com GUC (`usage_consume`, `redeem_join`, etc.). Isso é **fragilidade de integração**, não evidência de bypass do trigger.

**Consumo IA autorizado (repo):** `consume_b2c_*`, `academy_consume_usage`, etc. (016+) com `usage_consume`.

---

## 10. Matriz final de risco

| ID | Risco | Evidência (arquivo / função) | Impacto | Explorabilidade | Pré-requisito confirmação | Recomendação | Classificação |
|----|-------|------------------------------|---------|-------------------|---------------------------|--------------|---------------|
| R1 | R6 retorna antes de R8 | `053` L245–254 | Perfil RPC poderia alterar colunas PC\\PBC se SET crescer | Não demonstrada (RPC atual restrita) | revisão de PRs em `update_own_profile` | Estender R6 para `protected_cols` ou unificar checagem | **Fragilidade de desenho** |
| R2 | 061 incompatível com 053 | `061` L202–216 vs `053` R5/R8 | BYOK sync de papéis falha | Demonstrável em código | apply 061+053 no mesmo DB | Adicionar kind à whitelist ou alterar papéis só via RPC billing | **Falha comprovada no repo** |
| R3 | 060 backfill vs 053 | `060` DO L132–155 | Migration falha ou nunca aplicada com 053 | Lógica estática | histórico apply Hosted | Alinhar kind ou desabilitar trigger só em migração documentada | **Falha comprovada no repo** / **hipótese Hosted** |
| R4 | service_role edges | stripe/cakto/renewals | Billing/plan_type/status sem trigger | Exploração = comprometer secret Edge | auditoria secrets | Manter validação webhook; princípio menor privilégio DB | **Fragilidade de desenho** |
| R5 | `access_blocked` fora PC | `053` assert só INSERT; 061 gate | Conta bloqueada pode não bloquear se flag alterada | Teórica via UPDATE direto | teste RLS + PostgREST | Coluna em PC ou RPC admin apenas | **Fragilidade de desenho** |
| R6 | `data_permissions` / JSONB | `017`, A38 | Privacidade / compliance | Não eleva papel | — | Validação schema opcional | **Fragilidade de desenho** |
| R7 | Cliente UPDATE legado | `inviteService`, limits | Fluxos quebrados ou Hosted sem 053 | Operaional | versão trigger Hosted | Migrar para RPC trusted | **Fragilidade de desenho** |
| R8 | Catálogo Hosted pós-061 | não consultado | Divergência repo/live | — | `pg_get_functiondef` + triggers | Rodar sonda read-only em janela autorizada | **Hipótese Hosted** |
| R9 | Kind `webhook` não usado nas edges | migrations vs edges | Lista R5 enganosa | — | — | Documentar que edges dependem R0 | **Ausência de problema se secrets OK** |

---

## 11. Encerramento e limitações

### 11.1 Arquivos examinados (principal)

- `supabase/migrations/053_user_insert_onde2_hosted_align.sql`
- `supabase/migrations/017_platform_authorization_foundation.sql`
- `supabase/migrations/041_redeem_master_ensure_user_profile.sql`, `049_redeem_apply_plan_type_safe.sql`
- `supabase/migrations/060_ia_byok_profile_gate_align_student_ai_profile.sql`
- `supabase/migrations/061_ia_byok_profile_gate_b2c_and_self_sync.sql`
- `supabase/migrations/046_users_billing_trigger_redeem_safe.sql` (comparação histórica)
- `supabase/functions/cakto-webhook/index.ts`, `stripe-webhook/index.ts`, `check-subscription-renewals/index.ts`, `platform-provision-gym-admin/index.ts`
- `services/studentAiConsentService.ts`, `inviteService.ts`, `supabaseService.ts`, outros greps em `services/**`
- `backup_supabase.sql` (schema `users`)
- `docs/audits/FASE_1_2_6_AUDITORIA_TRUSTED_BILLING_READ_ONLY.md` (leitura; não editado)

### 11.2 Funções / RPCs examinadas (amostra)

`protect_users_billing_columns`, `assert_users_self_service_insert`, `users_row_columns_changed`, `handle_new_user`, `update_own_profile`, `ensure_public_user_profile_from_auth`, `_redeem_master_code_apply`, `redeem_master_code`, `prepare_student_ai_byok_profile`, `_student_ai_individual_profile_gate`, `register_and_apply_cakto_recharge` (referência Cakto), `consume_b2c_*` / `usage_consume` (referência), `platform_bootstrap_company_owner` (provision).

### 11.3 Inconsistências corrigidas em relação ao 1.2.6

1. Contagem **8** / **32** (não 7 / 29).
2. **R6 impede R7/R8** — não afirmar proteção R8 no caminho `profile_update`.
3. Distinção explícita **24 colunas** só em `protected_cols` sem checagem em R6.

### 11.4 Limitações

- **Nenhum** SQL no Hosted (`dbugchiwqwnrnnnsszel`); dump local **2026-12-14** pode estar atrás de 060/061 aplicados em produção.
- Grants/owners reais no DB não lidos.
- RLS em tabelas além de `users` não auditada integralmente.
- Edge Functions: lógica completa de todos os handlers Cakto não linha-a-linha (foco em mutações `users`).

### 11.5 Testes não executados

- Chamada real a `prepare_student_ai_byok_profile` com JWT authenticated contra DB com 053.
- PostgREST UPDATE em colunas fora de PC (`access_blocked`).
- Replay webhook / idempotência em ambiente staging.
- `npm test` / build nesta entrega documental.

### 11.6 Confirmação de escopo

- **Nenhuma** alteração em código, migrations, Edge Functions, secrets, Hosted, git commit ou push.
- **Nenhuma** modificação em MASTER 055–059.
- **Criado apenas** este relatório.

---

## 12. Veredito

**APTO COM RESSALVAS** para **revisão humana** antes de qualquer correção ou operação Hosted.

Prioridades sugeridas para discussão (não implementadas nesta fase):

1. Reconciliar **060/061** com whitelist **053** (ou evidenciar estado real do Hosted).
2. Decidir política para colunas **fora de `protected_cols`** (`access_blocked`, `academias_id`, …).
3. Inventariar fluxos TS que ainda usam `.update('users')` vs RPCs trusted.
4. Sonda read-only Hosted: definição atual de `protect_users_billing_columns` e ordem de migration apply.

**Não** constitui homologação de produção. **Não** inicia Modelo A — Fase 2.

---

*Fim do relatório FASE 1.2.7.*