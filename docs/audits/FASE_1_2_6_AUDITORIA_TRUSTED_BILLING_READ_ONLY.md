# FASE 1.2.6 — Auditoria READ-ONLY: mecanismos `app.trusted_billing_mutation` / `app.billing_trusted_uid`

**Projeto:** FitCoach.IA  
**Supabase (dev/prod único):** `dbugchiwqwnrnnnsszel`  
**Data:** 2026-12-22  
**Modo:** somente leitura no repositório; **nenhuma** consulta SQL executada no Hosted nesta sessão (ver §11).

---

## 1. Resumo executivo

O modelo de proteção de `public.users` combina **RLS**, o trigger `trg_protect_users_billing_columns` e **GUCs de sessão** (`app.trusted_billing_mutation`, `app.billing_trusted_uid`) definidas por RPCs `SECURITY DEFINER` ou pelo trigger `handle_new_user` antes de INSERT.

**Versão de referência no repositório (pós-Onda 2):** `supabase/migrations/053_user_insert_onde2_hosted_align.sql`, alinhada ao dump local `backup_supabase.sql` (2026-12-14) e à evidência documental de apply Hosted da Onda 2 (`FASE_A43_5_ONDA2_EVIDENCIA_HOSTED_COMPLETA.md`, 2026-12-11).

**Pontos fortes (desenho 053):**

- INSERT não autorizado sem `assert_users_self_service_insert` ou kinds privilegiados com `billing_trusted_uid = NEW.id`.
- UPDATE cliente bloqueado em lista ampla `protected_cols` (JSONB-safe via `users_row_columns_changed`).
- Ramo `profile_update` só via RPC `update_own_profile` (authenticated), com checagem de colunas de privilégio/billing.
- Ramo `redeem_join` impede mudança de `gym_id` / `academy_id` / `gym_role` / `tenant_role`.
- Bypass explícito apenas para `auth.role() = 'service_role'`.

**Ressalvas críticas:**

1. **060/061 BYOK:** kinds `ia_byok_gate_align_060` e `prepare_student_ai_byok_profile` **não** constam da whitelist do trigger em **053** — UPDATE de `gym_role`/`tenant_role` deveria ser bloqueado no ramo padrão (§8).
2. **`service_role`:** qualquer UPDATE/INSERT em `users` via Edge/webhooks **ignora** o trigger (§7).
3. **Hosted hoje:** corpo do trigger e grants **não** revalidados por `pg_get_functiondef` nesta sessão; divergências pós-061 são possíveis.
4. **Cliente direto:** RLS + trigger não substituem REVOKE de colunas; UPDATE direto ainda pode alterar colunas **fora** de `protected_cols` / `profile_billing_cols` (ex.: `data_permissions`, `access_blocked` se existir).

**Veredito (§12):** **APTO COM RESSALVAS** para continuar investigação/homologação — **não** declarar fechamento de segurança billing sem catálogo Hosted atual e teste de `prepare_student_ai_byok_profile` / apply 060–061.

**Fase 2 Modelo A:** não iniciada.

---

## 2. Evidências do repositório

### 2.1 Funções auditadas (definição canônica: migration 053)

| Função | SECURITY | Volatility | search_path | EXECUTE (053) | Owner (implícito) |
|--------|----------|------------|-------------|---------------|-------------------|
| `protect_users_billing_columns()` | **INVOKER** (default) | VOLATILE (trigger) | `public` | Via trigger; função sem GRANT direto ao cliente | `postgres` (típico) |
| `assert_users_self_service_insert(users)` | **INVOKER** | VOLATILE | `public` | **REVOKE** PUBLIC, anon, authenticated | — |
| `users_row_columns_changed(users, users, text[])` | **INVOKER** | **STABLE** | `public` | Não exposta (helper) | — |

**Dependências do trigger:** `auth.role()`, `auth.uid()`, `current_setting('app.*', true)`, `assert_users_self_service_insert`, `users_row_columns_changed`.

**Trigger:** `BEFORE INSERT OR UPDATE` em `public.users` → `protect_users_billing_columns()` (053 §4).

### 2.2 Matriz de ramos — `protect_users_billing_columns()` (053)

Ordem de avaliação; qualquer `RAISE EXCEPTION` aborta a operação.

| # | Condição | Campos / validação | Resultado |
|---|----------|-------------------|-----------|
| R0 | `auth.role() = 'service_role'` | Nenhuma | **RETURN NEW** (bypass total) |
| **INSERT** | | | |
| R1 | `TG_OP = 'INSERT'` ∧ kind=`trusted_user_provision` ∧ uid=`NEW.id::text` | Nenhuma assert | **RETURN NEW** |
| R2 | `INSERT` ∧ kind=`auth_profile_provision` ∧ uid=`NEW.id` | `PERFORM assert_users_self_service_insert(NEW)` | **RETURN NEW** |
| R3 | `INSERT` ∧ `auth.uid() = NEW.id` | `PERFORM assert` | **RETURN NEW** |
| R4 | `INSERT` ∧ demais casos | — | **EXCEPTION** `INSERT em public.users não autorizado` |
| **UPDATE** | | | |
| R5 | kind ∈ {`redeem_master`,`redeem_join`,`b2b_code`,`webhook`,`recharge_apply`,`coupon_apply`,`trial_server`,`usage_consume`} ∧ uid=`NEW.id` | Se `redeem_join`: bloqueia mudança em `gym_id`,`academy_id`,`gym_role`,`tenant_role` | **RETURN NEW** (ou EXCEPTION no sub-ramo join) |
| R6 | kind=`profile_update` ∧ `auth.uid()` = uid GUC | Bloqueia mudança em `profile_billing_cols` (7 campos) | **RETURN NEW** ou EXCEPTION billing |
| R7 | Mudança em `username` | Qualquer alteração em `username` | **EXCEPTION** (usar `update_own_profile`) |
| R8 | Mudança em qualquer coluna de `protected_cols` (29 campos) | JSONB diff | **EXCEPTION** billing/crédito |
| R9 | Demais UPDATE | — | **RETURN NEW** |

**Retornos NEW sem validação integral de `protected_cols`:** R0, R1, R2, R3, R5 (exceto sub-ramo join), R6 (só valida `profile_billing_cols`, não `protected_cols` inteiro), R9.

**Observação R6:** permite alterar colunas **não** listadas em `profile_billing_cols` nem bloqueadas antes de R7/R8 — ex.: `nome`, `data_permissions`, `gym_id` **não** estão em `profile_billing_cols`; porém R8 ainda barraria `gym_id` se mudasse. Colunas só em `protected_cols` mas não em `profile_billing_cols` são bloqueadas em R8, não em R6.

### 2.3 `assert_users_self_service_insert` (053)

- JSONB-safe para colunas opcionais (`access_blocked`, `saldo_voz_extra`, `boost_minutes_balance`).
- Bloqueia: `gym_role` ∉ {student}, `tenant_role` ∉ {student}, `role` ∉ {user, professional}, `plan_type` ≠ free, `subscription_status` ∉ {active, inactive}, limites/créditos elevados, `gym_id`/`academy_id`, `is_gym_managed`.
- **Não** valida campos ausentes do INSERT explícito em `handle_new_user` (valores default da tabela podem aplicar).

### 2.4 `users_row_columns_changed`

- Compara `to_jsonb(old/new)` por chaves do array; tolera colunas inexistentes no tipo (schema-safe).

### 2.5 Listas de colunas (053)

**`profile_billing_cols`:**  
`subscription_status`, `plan_type`, `gym_role`, `tenant_role`, `role`, `voice_daily_limit_seconds`, `voice_used_today_seconds`, `voice_balance_upsell`.

**`protected_cols`:**  
`subscription_status`, `plan_type`, `expiry_date`, `gym_id`, `gym_role`, `tenant_role`, `academy_id`, `is_gym_managed`, `ai_subscription_status`, `ai_plan_type`, `ai_trial_start_at`, `ai_trial_end_at`, `subscription_active`, `trial_active`, `trial_expires_at`, `role`, `voice_daily_limit_seconds`, `voice_used_today_seconds`, `voice_balance_upsell`, `boost_minutes_balance`, `boost_expires_at`, `saldo_voz_extra`, `text_msg_count_today`, `last_usage_date`, `last_msg_date`, `trial_voice_total_seconds`, `uso_texto`, `uso_imagem`, `uso_voz_minutos`, `periodo_uso_mes`, `interacoes_demo_usadas`, `modo_demo`.

---

## 3. Evidências do Hosted

| Evidência | Fonte | Conteúdo |
|-----------|--------|----------|
| Apply Onda 2 (053) | `docs/audits/FASE_A43_5_ONDA2_EVIDENCIA_HOSTED_COMPLETA.md` | assert, handle_new_user GUC, protect 053, trigger **INSERT OR UPDATE**, policy `Users can insert own profile` |
| Corpo protect ≈ 053 | `backup_supabase.sql` (dump **2026-12-14**) | Corpo idêntico à migration 053 (comentário 053/Onda2) |
| Catálogo LIVE 22/12 | **Não executado** | `pg_get_functiondef(protect_users_billing_columns)` pós-060/061 **INCONCLUSIVO** |

**Limitação:** CLI Supabase (`db dump --linked`) retornou **403** nesta máquina; SQL Editor não foi usado nesta sessão.

---

## 4. Inventário das funções que definem GUCs confiáveis

Valores de `app.trusted_billing_mutation` localizados em migrations / dump (não invocar no Hosted):

| Kind | Onde define `set_config` | Quem executa | `billing_trusted_uid` | Validação `auth.uid()` / papel |
|------|--------------------------|--------------|----------------------|-------------------------------|
| `auth_profile_provision` | `053` `handle_new_user` | Trigger AFTER INSERT `auth.users` (DEFINER) | `NEW.id` | Trigger Auth; não cliente |
| `trusted_user_provision` | `041`, `012`, backup | RPC `ensure_public_user_profile_from_auth` etc. | `p_uid` | RPC interna / claim |
| `redeem_master` | `023b`–`049`, `027`–`029`, `039`–`045`, `012` | RPC redeem master | `p_uid` | RPC + regras negócio |
| `redeem_join` | `023`, `026`, `057`, backup | RPC join | `uid` | RPC |
| `b2b_code` | `012`, `011` | RPC emissão/resgate B2B | `uid` | RPC |
| `webhook` | `012` (+ corpo legado) | RPC billing trusted | variável | **service_role** ou RPC |
| `recharge_apply` | `012`, `011` | `apply_paid_recharge*` | user id | RPC |
| `coupon_apply` | `012`, `020b` | cupom | `caller` | RPC |
| `trial_server` | whitelist 018/053 | RPC trial | — | RPC |
| `usage_consume` | `016`, `025`, `025b` | consume RPCs | `uid` / `p_user_id` | `auth.uid()` nas RPCs 016+ |
| `profile_update` | `017` `update_own_profile` | **authenticated** | `auth.uid()` | `uid := auth.uid()` + DEFINER |
| `ia_byok_gate_align_060` | `060` (DO block backfill) | Migration / postgres | **omitido** no backfill massa | **Não na whitelist 053** |
| `prepare_student_ai_byok_profile` | `061` RPC | **authenticated** | `uid` | Licença/membership gate + DEFINER |

**Cliente TypeScript:** não há `set_config` no app; perfil via `platformAuthorizationService` → RPC `update_own_profile` apenas.

**Isolamento GUC:** `set_config(..., true)` → **transação-local**; não há `RESET` explícito; fim da transação da RPC limpa o contexto.

**Risco de entrada cliente:** PostgREST **não** expõe `set_config` ao browser; kinds só via corpo de funções SQL controladas (ou bypass service_role).

---

## 5. Matriz de autorização (trusted → operação em `users`)

| Kind | INSERT | UPDATE billing/uso | UPDATE perfil | UPDATE roles/tenant | Whitelist 053 | Notas |
|------|--------|-------------------|---------------|----------------------|---------------|-------|
| *(nenhum)* | assert ou deny | deny (protected) | deny username direct | deny | — | UPDATE genérico cliente |
| `profile_update` | — | deny (profile_billing_cols) | allow via RPC allowlist | deny via protected se mudar gym/academy | Sim | `update_own_profile` |
| `usage_consume` | — | allow uso_* etc. | — | — | Sim | Débito RPC |
| `redeem_master` / `webhook` / … | allow insert provision | allow | — | parcial | Sim | Confiança na RPC |
| `redeem_join` | — | allow | — | **negado** explicitamente | Sim | |
| `auth_profile_provision` | allow + assert | — | — | — | Sim + assert | signup |
| `trusted_user_provision` | allow sem assert | — | — | — | Sim | mais permissivo que auth_profile |
| `prepare_student_ai_byok_profile` | — | — | — | altera gym/tenant role | **Não** | ver §6 |
| `ia_byok_gate_align_060` | — | — | — | backfill roles | **Não** | migration only |
| `service_role` | bypass | bypass | bypass | bypass | N/A | Edge/webhooks |

---

## 6. Análise do ramo `profile_update`

**Função exposta:** `public.update_own_profile(p_fields JSONB)` (`017`, GRANT **authenticated**).

| Pergunta | Resposta |
|----------|----------|
| Quem pode chamar? | Usuário autenticado (`auth.uid()` não nulo). |
| Como o UID é determinado? | `uid := auth.uid()`; GUC `billing_trusted_uid := uid::text`. |
| Colunas alteráveis pela RPC | allowlist: `nome`, `username`, `photo_url`, `idade`, `genero`, `peso`, `altura`, `objetivo`, `data_permissions`, `security_settings`, `updated_at`. |
| Bloqueio billing/privilégio | Trigger R6: não pode mudar `profile_billing_cols`. |
| `gym_id`, `academy_id`, roles, assinatura? | **Não** estão no `SET` da RPC; trigger R8 bloqueia se tentativa direta de UPDATE. |
| Cliente pode setar kind manualmente? | **Não** via API pública. |

**Gap documentado (FASE IA-A38):** `data_permissions` / `security_settings` atualizados sem schema validation; **não** escalam `gym_role` (colunas separadas).

---

## 7. Análise do bypass `service_role`

| Caminho | Mecanismo | Validação antes de mutar `users` |
|---------|-----------|--------------------------------|
| `cakto-webhook` / `stripe-webhook` | `createServiceClient()` → JWT service_role | Lógica TS + RPCs (`apply_paid_recharge_service`, etc.); updates diretos `.from('users').update` em trechos Stripe |
| `check-subscription-renewals` | service client | Jobs renovação |
| `platform-provision-gym-admin` | Auth caller + service para admin.createUser | Gate Super Admin |
| RPCs `*_service` | `auth.role() = 'service_role'` no corpo | Por função |
| SQL apply migrations | Sessão postgres | Manual / CI Supabase |

O trigger **não** audita nem restringe `service_role`; segurança depende de **segredo da service role**, validação em Edge/RPC e mínimo privilégio.

**Webhooks:** não usam GUC `webhook` no TypeScript — confiam no bypass do trigger via service_role.

---

## 8. Cobertura de campos

### 8.1 Duplicidade `profile_billing_cols` ⊂ `protected_cols`

Os 7 campos de `profile_billing_cols` são subconjunto de `protected_cols` — coerente (dupla checagem no ramo profile vs default).

### 8.2 Campos em `protected_cols` (uso / academia / demo)

Cobre consumo `uso_*`, demo, voz/texto B2C, flags trial/AI legadas — alinhado a `016` / modelo academia.

### 8.3 Possíveis lacunas (repo vs app)

| Campo / tema | Em protected? | Risco |
|--------------|---------------|-------|
| `username` | Tratado em R7 separado | OK |
| `data_permissions`, `security_settings` | **Não** em protected | Alterável via `profile_update` (intencional); UPDATE direto se RLS permitir |
| `access_blocked` | **Não** em protected; assert no INSERT | UPDATE direto possível se RLS permitir |
| `email` | **Não** | Perfil/email em geral via auth |
| `company_id` / multi-tenant novos | **Não** em 053 | Vínculo via `company_licenses`, não `users.academy_id` ideal |
| `prepare_student_ai` muda `gym_role`/`tenant_role` | Estão em protected | Kind **fora** da whitelist → **falha esperada** ou trigger desatualizado no Hosted |

### 8.4 Divergência 060/061 (crítica de design)

- `061` `prepare_student_ai_byok_profile`: após GUC, faz `UPDATE` em `gym_role` e `tenant_role`.
- Whitelist 053 **não** inclui `prepare_student_ai_byok_profile`.
- Fluxo cai em R8 → **EXCEPTION**, salvo bypass service_role ou corpo protect estendido no Hosted não versionado em `053`.

**Ação de homologação:** no SQL Editor, `pg_get_functiondef` de `protect_users_billing_columns` e teste **read-only** de existência de menção a `prepare_student_ai` na whitelist.

---

## 9. Riscos por criticidade

| Sev. | ID | Descrição |
|------|-----|-----------|
| **Crítico** | T1 | Bypass `service_role` em todo INSERT/UPDATE — compromise da service key = mutação irrestrita em `users`. |
| **Crítico** | T2 | **061/060** kinds não whitelisted em **053** — RPC BYOK de sync pode estar **quebrada** ou trigger no Hosted **diferente** (não confirmado). |
| **Alto** | T3 | RLS/permissões tabela `users` não revalidadas na 1.2.3 — UPDATE direto pode contornar políticas se GRANT + policy fracas. |
| **Alto** | T4 | `trusted_user_provision` INSERT **sem** `assert_users_self_service_insert` (R1). |
| **Médio** | T5 | GUC transaction-local sem `RESET` explícito — risco teórico em transações longas com múltiplas mutações (baixo em RPCs curtas). |
| **Médio** | T6 | `handle_new_user` ON CONFLICT DO NOTHING mascara falhas (WARNING only). |
| **Médio** | T7 | Colunas comerciais fora de `protected_cols` (`access_blocked`, JSONs). |
| **Baixo** | T8 | `users_row_columns_changed` ignora colunas não presentes no JSONB — intencional schema-safe. |

---

## 10. Impacto em outros mecanismos

### `verificar_limite_antes_uso`

- Pode fazer **UPDATE** em `users` no overload legado (Hosted 3-arg); trusted `usage_consume` em migrations **025** usa GUC antes de mutar.
- Se Hosted ainda 3-arg invoker sem GUC, trigger + RLS definem se reset mensal é possível (Fase 1.1: divergente).

### `check_company_operational_access`

- **Não** usa GUC trusted; lê `companies` / `company_payment_records` como **SECURITY DEFINER** (059).
- Integridade de `users` não altera gate diretamente; papéis desatualizados afetam gates **cliente** (BYOK profile gate).

### Modelo A

- Fachada `checkAiBeforeSend` **não** manipula GUCs; depende de elegibilidade e limites RPC.
- Confiabilidade de papéis `gym_role`/`tenant_role` impacta BYOK (`prepare_student_ai_byok_profile`) — acoplado a T2.

---

## 11. Correções propostas (não implementadas)

1. Estender whitelist do trigger com kinds `prepare_student_ai_byok_profile` e (se necessário) `ia_byok_gate_align_060`, com sub-ramo que **só** permita `gym_role`/`tenant_role` → `'student'` e negue elevação (espelho da lógica 061).
2. Homologar Hosted: `pg_get_functiondef(protect_users_billing_columns)` vs arquivo 053 e vs menções 060/061.
3. Reduzir superfície `service_role`: preferir RPCs com GUC `webhook`/`recharge_apply` em vez de `.from('users').update` nas Edges onde possível.
4. Incluir `access_blocked` (e outros gates) em `protected_cols` ou assert UPDATE.
5. Reexecutar pacote RLS (Fase 1.2.3) e REVOKE coluna/tabela conforme MASTER.
6. Teste integração: `prepare_student_ai_byok_profile` com usuário de teste (fora desta fase read-only).

---

## 12. Limitações e evidências não obtidas

- Nenhum `SELECT` no SQL Editor de `dbugchiwqwnrnnnsszel` nesta sessão 1.2.6.
- Não confirmado se migrations **060/061** foram aplicadas no Hosted.
- Grants EXECUTE de todas as RPCs redeem/webhook não re-listados linha a linha (ver `012`/`021` e catálogo proposto abaixo).

### Consultas SELECT recomendadas (Hosted — não executadas aqui)

```sql
-- F1 — Funções que mencionam trusted GUC
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef,
       pg_get_userbyid(p.proowner) AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND (
    pg_get_functiondef(p.oid) ILIKE '%app.trusted_billing_mutation%'
    OR pg_get_functiondef(p.oid) ILIKE '%app.billing_trusted_uid%'
  )
ORDER BY p.proname, args;
```

```sql
-- F2 — protect + assert (inspeção)
SELECT pg_get_functiondef(p.oid)
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname IN ('protect_users_billing_columns', 'assert_users_self_service_insert');
```

```sql
-- F3 — Trigger em public.users
SELECT pg_get_triggerdef(t.oid, true)
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users'
  AND t.tgname = 'trg_protect_users_billing_columns'
  AND NOT t.tgisinternal;
```

(Pacote ampliado: `docs/sql/FASE_A43_1_CONSULTAS_READONLY_FUNCOES_TRIGGERS.sql`, blocos INSPECT-PROTECT / TRG-QA.)

---

## 13. Veredito

### **APTO COM RESSALVAS**

**Motivo:** O desenho **053** + evidência Onda 2 Hosted é **coerente e auditável**, com ramos bem definidos para billing e `profile_update`. Porém:

- lacuna **060/061** vs whitelist do trigger (risco **alto/crítico** operacional);
- dependência total do bypass **service_role**;
- catálogo Hosted **não** revalidado nesta sessão.

**Não apto** para declarar “mecanismos trusted homologados em produção” até F2/F1 no SQL Editor e confirmação do comportamento de `prepare_student_ai_byok_profile`.

---

## 14. Arquivos consultados (repositório)

- `supabase/migrations/053_user_insert_onde2_hosted_align.sql` (canônico)
- `supabase/migrations/017_platform_authorization_foundation.sql` (`update_own_profile`, trigger 017)
- `supabase/migrations/018_user_insert_privilege_hardening.sql`
- `supabase/migrations/046_users_billing_trigger_redeem_safe.sql`
- `supabase/migrations/016_usage_consumption_security.sql`, `025*.sql`, `012_audit_remediation.sql`, `041_redeem_master_ensure_user_profile.sql`
- `supabase/migrations/060_ia_byok_profile_gate_align_student_ai_profile.sql`, `061_ia_byok_profile_gate_b2c_and_self_sync.sql`
- `backup_supabase.sql` (dump 2026-12-14)
- `docs/audits/FASE_A43_5_ONDA2_EVIDENCIA_HOSTED_COMPLETA.md`, `FASE_A43_1_FECHAMENTO_EVIDENCIAS_HOSTED.md`
- `docs/sql/FASE_A43_1_CONSULTAS_READONLY_FUNCOES_TRIGGERS.sql`
- `services/platformAuthorizationService.ts`, `services/supabaseService.ts`
- `supabase/functions/cakto-webhook/index.ts`, `stripe-webhook/index.ts`, `platform-provision-gym-admin/index.ts`
- `docs/audits/FASE_IA_A38_AUDITORIA_DATA_PERMISSIONS_SECURITY_SETTINGS.md`, `docs/audits/FASE_043_AUDITORIA_PREPARACAO_HOSTED.md`

**Arquivo criado nesta fase:** `docs/audits/FASE_1_2_6_AUDITORIA_TRUSTED_BILLING_READ_ONLY.md` (somente documentação).

---

## 15. Confirmação de não alteração

- **Nenhum** código de aplicação, migration aplicada, função, trigger, policy, GRANT, secret ou dado de produção foi alterado.
- **Nenhum** commit ou push realizado.
- **Nenhuma** RPC de negócio invocada contra o Hosted nesta fase.
- Alterações locais preexistentes (Modelo A, BYOK, etc.) **preservadas**.

---

*Fim do relatório FASE 1.2.6.*