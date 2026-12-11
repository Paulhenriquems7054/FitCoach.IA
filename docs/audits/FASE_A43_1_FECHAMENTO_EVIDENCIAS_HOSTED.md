# FASE A43.1 — Fechamento das evidências Hosted (cadastro, RPCs, triggers)

**Data:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA (`D:\FitCoach.IA-main`)  
**Supabase Project Ref (esperado):** `dbugchiwqwnrnnnsszel`  
**Modo:** READ-ONLY — reconciliação com paste do responsável (agente não executou SQL no Hosted)  
**Dependências:** A40, A41, A41.1, A42  
**Artefatos:** `docs/sql/FASE_A43_1_CONSULTAS_READONLY_FUNCOES_TRIGGERS.sql` + este relatório

---

## 1. Resumo executivo

| Item | Situação |
|------|----------|
| **Paste Hosted** | Inclui **TRG**, **TRG-QA**, **INSPECT-ASSERT** (0 linhas) e blocos anteriores (F-META/DEF/ACL, etc.) |
| **Triggers (confirmado)** | `on_auth_user_created` AFTER INSERT `auth.users` → `handle_new_user` (**O**). `trg_protect_users_billing_columns` **somente BEFORE UPDATE** em `public.users` (**O**). Sem trigger BEFORE INSERT em `public.users` |
| **`assert_users_self_service_insert`** | **Ausente** no Hosted (**INSPECT-ASSERT**: nenhuma linha). Corpo de `protect_*` referencia assert no ramo INSERT, mas esse ramo **não executa** com gatilho atual só UPDATE |
| **Gap função × gatilho** | Código da função ≈ **046** (ramo INSERT); instalação do gatilho ≈ **010** (só UPDATE) → INSERT em `users` **não** passa por `protect_*` nem por `assert_*` |
| **Stack join/provision** | RPCs **022+ / 026 / 029 / 033** evidenciadas em **F-DEF** — **compatível** com app atual (contrário ao F040 histórico “join ausente”) |
| **P0 reforçados** | `create_auth_user` + `insert_user_profile_after_signup` EXECUTE PUBLIC/anon/authenticated; policy INSERT `WITH CHECK (true)`; join preview/redeem com EXECUTE PUBLIC/anon |

**Classificação:** **APROVADO COM RESSALVAS** — mecanismos de cadastro e autorização mapeados para A43.2; ressalvas não impeditivas: `link_staff_company_membership` (F-EXIST), grants coluna/TRUNCATE (A41.1-C), confirmação visual Reference ID.

---

## 2. Identificação do projeto

| Caminho | Valor |
|---------|--------|
| `supabase/.temp/project-ref` | `dbugchiwqwnrnnnsszel` |
| `.temp/project-ref` (raiz) | Ausente |

Confirmação visual no Dashboard (Reference ID) ainda recomendada pelo responsável.

---

## 3. Evidências anteriores vs paste (reconciliação narrativa)

| Afirmação A40/A41 | Paste A43.1 |
|-------------------|-------------|
| `create_auth_user` EXECUTE amplo | **Confirmado** (F-ACL) |
| `handle_new_user` ativo | **Confirmado** TRG + F-DEF |
| INSERT policy `WITH CHECK (true)` | **Confirmado** (POLICIES) |
| Trigger billing **só UPDATE** | **Confirmado** TRG-QA (`protect_billing_only_update`: true) |
| `assert` no INSERT | Função **ausente**; ramo INSERT da protect **inativo** (gatilho só UPDATE) |
| Join RPCs possivelmente ausentes | **Refutado** — preview/redeem presentes (F-META/DEF) |

---

## 4. Inventário de funções (Hosted — paste F-META / F-ACL)

| Função | Presente | SD | search_path | EXECUTE cliente (resumo) |
|--------|----------|-----|-------------|---------------------------|
| `_redeem_master_code_apply` | Sim | Sim | pg_catalog, public | **Não** (postgres, service_role) |
| `create_auth_user` | Sim | Sim | *(null)* | **PUBLIC, anon, authenticated** |
| `current_user_has_platform_role` | Sim | Sim | public | anon, authenticated |
| `get_platform_authorization_context` | Sim | Sim | public | **anon**, authenticated |
| `get_student_academy_access` | Sim | Sim | public | authenticated |
| `handle_new_user` | Sim | Sim | *(null)* | **PUBLIC, anon, authenticated** *(irrelevante para trigger; superfície)* |
| `insert_user_profile_after_signup` | Sim | Sim | *(null)* | **PUBLIC, anon, authenticated** |
| `platform_bootstrap_company_owner` | Sim | Sim | pg_catalog, public | authenticated (+ service) |
| `preview_company_join_code` | Sim | Sim | pg_catalog, public | **PUBLIC, anon, authenticated** |
| `protect_users_billing_columns` | Sim | **Não** (INVOKER) | public | PUBLIC/anon/auth *(trigger fn)* |
| `provision_company_for_platform_super_admin` | Sim | Sim | pg_catalog, public | authenticated |
| `redeem_company_join_code` | Sim | Sim | pg_catalog, public | **PUBLIC, anon, authenticated** |
| `redeem_master_code` | Sim | Sim | pg_catalog, public | **somente authenticated** |
| `update_own_profile` | Sim | Sim | public | anon, authenticated |
| `assert_users_self_service_insert` | **Não** | — | — | **NL** (INSPECT-ASSERT 0 linhas) |
| `link_staff_company_membership` | **Não listado em F-META** | — | — | **PE** |

---

## 5. RPCs de vínculo e provisionamento (Hosted — F-DEF)

### 5.1 Matriz resumida

| Função | Tipo | `auth.uid()` | Gate | Rate limit | Mutação `users` |
|--------|------|--------------|------|------------|-----------------|
| `preview_company_join_code` | Preview | Obrigatório | — | 30 / 15 min | Não |
| `redeem_company_join_code` | Mutação | Obrigatório | — | 10 / 15 min | UPDATE espelhos + GUC `redeem_join` |
| `redeem_master_code` | Mutação | Obrigatório | E-mail confirmado; match `companies.email` | Advisory lock + `_master_claim_reserve_attempt` | via `_redeem_master_code_apply` |
| `platform_bootstrap_company_owner` | Mutação | Obrigatório | `platform_super_admin` | — | via `_redeem_master_code_apply` |
| `provision_company_for_platform_super_admin` | Mutação | Obrigatório | `platform_super_admin` | — | Só `companies` (+ gyms opcional) |

### 5.2 Observações de segurança (Hosted)

- **Preview/redeem join:** corpo exige sessão; porém **ACL inclui anon** — PostgREST pode invocar sem efeito útil, mas amplia superfície (pref **022b**: só authenticated).
- **`redeem_master_code`:** anti-enumeração (`generic` invalid_code); **e-mail confirmado** obrigatório — alinhado **029**.
- **`provision_company_*`:** retorna `master_code` e `join_code` no JSON de sucesso — esperado para Super Admin; exige gate forte (presente no corpo).
- **`get_student_academy_access`:** modelo **013** (`student_academy_links` / `academy_subscriptions`); app principal de aluno usa **join_code** — dois modelos coexistem.

---

## 6. Análise `insert_user_profile_after_signup` (Hosted confirmado)

| # | Pergunta | Evidência Hosted |
|---|----------|------------------|
| 1 | Existe? | **Sim** (F-META, F-DEF) |
| 2 | `auth.uid()` no corpo? | **Não** (`body_mentions_auth_uid`: false) |
| 3 | `p_user_id = auth.uid()`? | **Não** (`body_has_uid_equality_check`: false) |
| 4 | ID de terceiro? | **Sim** — aceita qualquer `p_user_id` existente em `auth.users` |
| 5 | Valida `auth.users`? | **Sim** (loop + EXISTS) |
| 6 | `role` | Via `p_user_data` — manipulável (`role` user/professional via CHECK) |
| 7 | `plan_type` / `subscription_status` | Parâmetros diretos |
| 8 | `tenant_role`, `gym_role`, `ai_subscription_status`, `access_blocked` | **Não** no INSERT da função |
| 9 | `expiry_date`, `voice_daily_limit_seconds` | Parâmetros |
| 10 | EXECUTE | **PUBLIC, anon, authenticated** |
| 11 | Chamadores catálogo | Só auto-referência em CALLERS; **protect** não chama esta RPC |
| 12 | vs repo | Corpo **equivalente a 006**; repo **007 DROP** — Hosted **não aplicou DROP** |

**Risco:** **P0** — bypass de RLS + perfil arbitrário (incl. `plan_type`/`subscription_status` dentro dos CHECKs do Hosted). `subscription_status` CHECK Hosted **não inclui `trial`** (ver §CONSTRAINTS) — valores inválidos falham no INSERT; parâmetros ainda são atacáveis dentro do enum.

---

## 7. Análise `assert_users_self_service_insert` (Hosted)

| Item | Status |
|------|--------|
| **INSPECT-ASSERT** | **Executado** — **0 linhas** → função **não existe** em `public` |
| **F-META** | Ausente (consistente) |
| **CALLERS (catálogo)** | Apenas `protect_users_billing_columns` referencia o nome no **corpo** |
| **Eficácia em produção hoje** | **Nenhuma** — `trg_protect_users_billing_columns` é **BEFORE UPDATE only** (TRG-QA); ramo `TG_OP = 'INSERT'` da função **não é invocado** |

**Implicação A43.2:** ao alterar o gatilho para **INSERT OR UPDATE** (**018/046**), é **obrigatório** criar `assert_users_self_service_insert` **antes** (migration **018**) e alinhar `handle_new_user` com GUC `auth_profile_provision`; caso contrário o cadastro via trigger ou INSERT cliente pode falhar com `function assert_users_self_service_insert does not exist` ou `INSERT em public.users não autorizado`.

---

## 8. `protect_users_billing_columns` e triggers

### 8.1 Corpo da função (Hosted — INSPECT-PROTECT + F-DEF)

| Sinal | Valor |
|-------|--------|
| `has_insert_branch` | **true** |
| `calls_assert` | **true** |
| `mentions_auth_profile_provision` | **true** |
| `mentions_redeem_join` | **true** |
| `mentions_trusted_user_provision` | **true** |
| SECURITY | **INVOKER** (`security_definer`: false) |
| Alinhamento repo | Próximo de **046** (lista `protected_cols` expandida; ramo `redeem_join` com whitelist de colunas) |

### 8.2 `handle_new_user` (Hosted — F-DEF)

| Aspecto | Hosted | Repo **018** |
|---------|--------|----------------|
| GUC `auth_profile_provision` antes do INSERT | **Ausente** | **Presente** |
| `SET search_path` | **Ausente** | `public` |
| Valores INSERT | `free` / `active` / `role=user` | Idem |

**Hosted (TRG-QA confirmado):** gatilho **só UPDATE** → `handle_new_user` faz INSERT em `public.users` **sem** executar `protect_users_billing_columns` → cenário **P0** combinado com policy INSERT `true` e RPC `insert_user_profile_after_signup`.

### 8.3 Inventário triggers (paste A43.1-TRG)

| schema | table | trigger | enabled | timing / event | function |
|--------|-------|---------|---------|----------------|----------|
| `auth` | `users` | `on_auth_user_created` | `O` | AFTER INSERT | `handle_new_user()` SD |
| `public` | `users` | `trg_protect_users_billing_columns` | `O` | **BEFORE UPDATE** | `protect_users_billing_columns()` INVOKER |
| `public` | `users` | `update_users_updated_at` | `O` | BEFORE UPDATE | `update_updated_at_column()` |

### 8.4 Checklist TRG-QA (confirmado)

| check_id | result |
|----------|--------|
| `handle_new_user_on_auth_insert` | **true** |
| `public_users_before_insert_trigger` | **false** |
| `protect_billing_only_update` | **true** |
| `protect_billing_insert_or_update` | **false** |

| # | Pergunta | Resposta |
|---|----------|----------|
| 1 | `handle_new_user` em AFTER INSERT `auth.users`? | **Sim** |
| 2 | BEFORE INSERT custom em `public.users`? | **Não** |
| 3 | `protect` só UPDATE? | **Sim** |
| 4 | Outro trigger protege INSERT? | **Não** (neste inventário) |
| 5 | `assert` chamado por trigger ativo? | **Não** (função ausente + sem BEFORE INSERT) |
| 6 | Divergência função × gatilho? | **Sim** — corpo com INSERT; gatilho só UPDATE |

---

## 9. Policy INSERT (Hosted — POLICIES)

| policyname | roles | with_check |
|------------|-------|------------|
| `Allow insert via auth trigger` | `{public}` | **`true`** |

Divergente de **018** (`auth.uid() = id`). Permite INSERT direto PostgREST se grants tabela/coluna permitirem. **TRG-QA:** não há BEFORE INSERT em `protect_*` — a policy **não** é compensada pelo trigger de billing em INSERT.

---

## 10. Constraints relevantes (Hosted — CONSTRAINTS)

- `users_role_check`: `user`, `professional`
- `users_plan_type_check`: lista fixa (sem vários slugs usados no app moderno)
- `users_subscription_status_check`: **`active`, `inactive`, `expired` apenas** — **sem `trial`**
- `users_tenant_role_check`: `admin_academy`, `personal`, `student`

Impacto: `insert_user_profile_after_signup` e legado `authService.signUp` com `subscription_status: trial` **violam CHECK** no Hosted (falha SQL, não elevação).

---

## 11. Reconciliação Hosted × repositório (atualizada)

| Objeto | Classificação | Notas |
|--------|---------------|-------|
| `create_auth_user` | **CB + DV** | Existe; EXECUTE amplo; repo script manual |
| `insert_user_profile_after_signup` | **DV** | Hosted mantém; repo **007** DROP |
| `handle_new_user` | **DV** | Sem GUC **018** |
| `assert_users_self_service_insert` | **NL** (Hosted) / **CL** (**018**) | INSPECT-ASSERT vazio |
| `protect_users_billing_columns` (corpo) | **CB ~046** | INSERT branch no catálogo |
| `protect` (timing trigger) | **DV** | Gatilho só UPDATE vs repo **INSERT OR UPDATE** |
| Policy INSERT | **DV P0** | `true` vs **018** |
| Join RPCs | **CB** | Corpos **026+** |
| `redeem_master_code` | **CB ~029** | ACL ok (authenticated) |
| `platform_bootstrap_company_owner` | **CB** | **033** |
| `provision_company_for_platform_super_admin` | **CB** | **026/027** |
| `update_own_profile` | **CB** | **017** |
| `_redeem_master_code_apply` | **CB** | ACL restrita |
| ACL join **022b** | **DV P1** | PUBLIC/anon em preview/redeem |

---

## 12. Riscos por severidade (atualizado)

### P0

| ID | Risco |
|----|-------|
| A43-P0-01 | `create_auth_user` EXECUTE PUBLIC/anon/authenticated |
| A43-P0-02 | `insert_user_profile_after_signup` idem + sem vínculo `auth.uid()` |
| A43-P0-03 | Policy INSERT `WITH CHECK (true)` |
| A43-P0-04 | INSERT em `users` **sem** `protect_*` em INSERT (**TRG-QA confirmado**) + policy `true` |

### P1

| ID | Risco |
|----|-------|
| A43-P1-01 | Deploy **046** sem **018**: corpo referencia `assert_*` inexistente — quebra ao mudar gatilho para INSERT |
| A43-P1-02 | EXECUTE anon em preview/redeem join |
| A43-P1-03 | `handle_new_user` sem GUC **018** — necessário antes de ativar protect em INSERT |
| A43-P1-04 | `get_platform_authorization_context` EXECUTE **anon** |

### P2

| ID | Risco |
|----|-------|
| A43-P2-01 | CHECK `subscription_status` sem `trial` vs app |
| A43-P2-02 | Dois modelos academia (013 vs join) |

---

## 13. Lacunas restantes

1. `link_staff_company_membership` — **F-EXIST** (convites staff no app).  
2. Grants coluna / TRUNCATE — **A41.1-C**.  
3. Confirmação visual Reference ID no Dashboard.

---

## 14. Recomendação FASE A43.2 (planejamento — sem implementação)

1. **Onda 1:** REVOKE `create_auth_user` e `insert_user_profile_after_signup` (PUBLIC/anon/auth) — reduz superfície sem mudar gatilho.  
2. **Onda 2 (ordem fixa):** (a) `CREATE assert_users_self_service_insert` (**018**); (b) `handle_new_user` + GUC; (c) recriar gatilho **BEFORE INSERT OR UPDATE**; (d) policy INSERT `auth.uid() = id`. **Não** alterar só o gatilho antes do assert existir.  
3. **Onda 3:** REVOKE anon/PUBLIC em preview/redeem join (**022b**).  
4. **Onda 4:** Remover/DROP `insert_user_profile_after_signup` após monitoramento.  
5. Testes A42 T-01–T-12 + signup real pós-cada onda.

---

## 15. Registro de entrega

| Item | Real |
|------|------|
| Arquivos alterados nesta atualização | `FASE_A43_1_FECHAMENTO_EVIDENCIAS_HOSTED.md`, aviso em `FASE_A43_1_CONSULTAS_READONLY_FUNCOES_TRIGGERS.sql` |
| Código funcional | **0** |
| SQL automático no Hosted (agente) | **0** |
| Hosted mutado | **0** |

---

## Anexo B — Blocos executados pelo responsável (2025-12-10)

Incorporados: INSPECT-PROTECT, INSPECT-INSERT-RPC, F-META, F-DEF (sanitizado), F-ACL, F-ROUTINE-PRIVS, CALLERS, CONSTRAINTS, COLUMNS, DEPEND, POLICIES, **TRG**, **TRG-QA**, **INSPECT-ASSERT** (0 linhas = assert ausente).