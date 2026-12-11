# FASE A43.2 — Plano de correções de segurança (INSERT em `public.users`)

**Data:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA (`D:\FitCoach.IA-main`)  
**Supabase (evidências):** `dbugchiwqwnrnnnsszel`  
**Modo desta fase:** READ-ONLY — **somente planejamento e documentação**  
**Pré-requisitos:** A43.1 encerrado (`FASE_A43_1_ENCERRAMENTO_FORMAL.md`)  
**Artefatos correlatos:** `FASE_A43_2_MATRIZ_DEPENDENCIAS_CADASTRO.md`, `FASE_A43_2_SQL_PROPOSTO_NAO_EXECUTAR.sql`

---

## 1. Diagnóstico consolidado

### 1.1 Estado Hosted (confirmado A43.1)

| Camada | Situação | Severidade |
|--------|----------|------------|
| RPC `create_auth_user` | SECURITY DEFINER; EXECUTE PUBLIC/anon/authenticated; cria `auth.users` com e-mail confirmado | **P0** |
| RPC `insert_user_profile_after_signup` | SECURITY DEFINER; EXECUTE amplo; `p_user_id` sem vínculo `auth.uid()` | **P0** |
| RLS INSERT `public.users` | `WITH CHECK (true)` | **P0** |
| Trigger `trg_protect_users_billing_columns` | **Apenas BEFORE UPDATE** | **P0** (gap) |
| `assert_users_self_service_insert` | **Não existe** | **P0** (bloqueia Onda 2 etapa 3) |
| `handle_new_user` | Ativo; **sem** GUC `auth_profile_provision` (estilo **007**, não **018**) | **P1** |
| CHECK `subscription_status` | `active`, `inactive`, `expired` (**sem `trial`**) | **P1** compatibilidade |

### 1.2 Estado repositório (alvo de implementação futura)

Pacote lógico **017 → 018 → 032/046** descreve o endurecimento desejado: assert, GUC em `handle_new_user`, trigger **INSERT OR UPDATE**, policy `auth.uid() = id`.

**Não presumir** que este pacote foi aplicado no Hosted.

### 1.3 Princípios de preservação

- Nenhuma remoção de usuários, academias, vínculos, assinaturas ou histórico comercial.
- Webhooks Stripe/Cakto e RPCs com `app.trusted_billing_mutation` continuam mutando billing via `service_role` ou contexto confiável.
- Fluxos legítimos: signUp B2C, join code, master claim, provision Super Admin, convites staff, `update_own_profile`.

---

## 2. Ordem de execução (visão geral)

```mermaid
flowchart LR
  O1[Onda 1 REVOKE P0 RPCs]
  O2a[Onda 2.1 CREATE assert]
  O2b[Onda 2.2 handle_new_user + GUC]
  O2c[Onda 2.3 Trigger INSERT OR UPDATE]
  O2d[Onda 2.4 Policy INSERT]
  O3[Onda 3 ACL join opcional]
  O4[Onda 4 DROP insert RPC após monitorar]
  O1 --> O2a --> O2b --> O2c --> O2d
  O2d --> O3
  O3 --> O4
```

**Gate obrigatório:** não avançar para **2.3** sem **2.1** e **2.2** validados em staging.

---

## 3. ONDA 1 — Neutralização de funções de alto risco

### 3.1 `create_auth_user`

| Item | Detalhe |
|------|---------|
| **Assinatura** | `create_auth_user(p_email text, p_password text, p_meta_data jsonb)` (Hosted; confirmar overloads em staging) |
| **Uso no repositório** | **Não** — zero `.rpc('create_auth_user')` em TS/Edge |
| **Chamadores** | `supabase/create_default_users_complete.sql` (manual) |
| **Dependências Hosted** | EXECUTE PUBLIC, anon, authenticated (F-ACL A43.1) |
| **Risco** | **P0** |
| **Ação planejada** | REVOKE EXECUTE de PUBLIC, anon, authenticated; manter postgres/service_role se necessário para seeds controlados |
| **Impacto** | App produto **inalterado**; seeds SQL Editor **quebram** até migrar para Auth Admin API |
| **Rollback** | Re-GRANT EXECUTE documentado em `FASE_A43_2_SQL_PROPOSTO_NAO_EXECUTAR.sql` |

### 3.2 `insert_user_profile_after_signup`

| Item | Detalhe |
|------|---------|
| **Assinatura** | Múltiplos parâmetros incluindo `p_user_id uuid` (Hosted INSPECT-INSERT-RPC) |
| **Uso no repositório** | **Não** — `007` DROP local; `LoginPage` usa trigger |
| **Chamadores** | Scripts legados: `006`, `migration_criar_funcao_insert_user_profile.sql`, testes `testar_funcao_rpc*.sql` |
| **Dependências Hosted** | EXECUTE amplo; bypass paralelo ao trigger |
| **Risco** | **P0** |
| **Ação planejada** | REVOKE EXECUTE (PUBLIC/anon/auth); após Onda 2 estável → DROP FUNCTION (Onda 4) |
| **Impacto** | App **inalterado**; integrações/documentação 2024 que ainda chamem RPC **falham** |
| **Rollback** | REVOKE revert + restaurar GRANT; não reintroduzir anon sem aprovação |

### 3.3 Verificação de privilégios efetivos (pré e pós)

Antes e depois da Onda 1, executar em **staging** (não nesta fase no Hosted de prod):

- Consultas `has_function_privilege`, `information_schema.routine_privileges` (ver SQL proposto § validação).
- Teste PostgREST: chamada anon às duas funções deve retornar **403/permission denied**.

### 3.4 Critérios de aceitação — Onda 1

- [ ] anon/authenticated **não** executam `create_auth_user` nem `insert_user_profile_after_signup`.
- [ ] Cadastro B2C via `auth.signUp` + trigger continua funcionando (ainda sem proteção INSERT completa até Onda 2).
- [ ] Nenhum usuário existente alterado.
- [ ] Rollback documentado e ensaiado em staging.

---

## 4. ONDA 2 — Proteção segura de INSERT (sequência obrigatória)

### 4.1 Etapa 1 — `assert_users_self_service_insert`

**Base:** `supabase/migrations/018_user_insert_privilege_hardening.sql` (linhas 10–59).

**Requisitos mínimos (atendidos no desenho 018):**

- Valida `id` obrigatório.
- Bloqueia `gym_role`, `tenant_role`, `role` privilegiados (permite apenas valores de autocadastro).
- `plan_type` somente `free` no self-service.
- Bloqueia créditos de voz/boost.
- Bloqueia `gym_id`, `academy_id`, `is_gym_managed` no INSERT cliente.
- Bloqueia limites de voz acima do default autocadastro.

**Ajuste Hosted obrigatório (CHECK sem `trial`):**

- A asserção local permite `subscription_status IN ('trial','active')`.
- No Hosted, **`trial` viola CHECK** — no deploy usar **`active`** em `handle_new_user` (já no 018) e **restringir assert** a `('active')` ou `('active','inactive')` até migration comercial aprovada para `trial`.
- **Não** alterar modelo comercial nesta fase; documentar decisão na implementação.

**Permissões:** função `INVOKER` sem GRANT EXECUTE a anon — chamada apenas pelo trigger (`PERFORM assert(...)`).

### 4.2 Etapa 2 — Contexto confiável em `handle_new_user`

**Fluxo:** `auth.users` INSERT → `handle_new_user()` → INSERT `public.users`.

**Mecanismo 018:**

```text
set_config('app.trusted_billing_mutation', 'auth_profile_provision', true);
set_config('app.billing_trusted_uid', NEW.id::text, true);
-- em seguida INSERT em public.users
```

**Análise de segurança:**

| Tópico | Avaliação |
|--------|-----------|
| GUC sozinha como prova | **Insuficiente** para cliente — qualquer sessão poderia tentar `set_config` se tivesse INSERT; por isso trigger + policy restringem quem chega ao INSERT |
| `handle_new_user` SECURITY DEFINER | Necessário para INSERT com RLS; deve ter `search_path = public` fixo (**018**) |
| Manipulação por cliente | Cliente **não** executa `handle_new_user`; apenas trigger Auth. Risco residual: INSERT direto em `users` — mitigado na etapa 3–4 |
| Escopo transacional | `set_config(..., true)` é **local à transação** do trigger — adequado |
| Exceções | `EXCEPTION WHEN OTHERS` em **007** pode mascarar falha de INSERT; na implementação considerar **log + falha controlada** em staging (não alterar nesta fase) |

**Alternativa se GUC for rejeitada:** trigger `BEFORE INSERT` dedicado só para linhas com `current_user` postgres + `pg_trigger_depth()` — **mais frágil**; preferir pacote 018 validado.

### 4.3 Etapa 3 — Trigger `BEFORE INSERT OR UPDATE`

**Base:** recriar `trg_protect_users_billing_columns` como em **018** (após corpo alinhado a **046** para UPDATE).

**Comportamento INSERT (resumo):**

1. `service_role` → permite.
2. `trusted_billing_mutation` ∈ lista privilegiada + `billing_trusted_uid = NEW.id` → permite (webhook, redeem_master, trusted_user_provision, etc.).
3. `trusted_kind = auth_profile_provision` + uid → `PERFORM assert` → permite.
4. `auth.uid() = NEW.id` → `PERFORM assert` → permite (INSERT cliente direto legítimo).
5. Caso contrário → `RAISE EXCEPTION`.

**Comportamento UPDATE:** preservar lógica **046** já ativa no Hosted (billing, `profile_update`, etc.).

**Pré-condição:** `assert_users_self_service_insert` **deve existir** antes desta etapa.

### 4.4 Etapa 4 — Policy INSERT

Substituir `Allow insert via auth trigger` (`WITH CHECK (true)`) por:

```sql
CREATE POLICY "Users can insert own profile"
  ON public.users FOR INSERT TO authenticated
  WITH CHECK (auth.uid() = id);
```

**Notas:**

- INSERT via `handle_new_user` ocorre como **SECURITY DEFINER** (owner bypass RLS ou policy adicional — validar em staging: em Supabase, SD owner postgres tipicamente bypassa RLS; confirmar com teste).
- anon **não** recebe INSERT em `users` após endurecimento desejado.
- Operações privilegiadas (bootstrap owner, master redeem) usam RPC/SD + GUC trusted, não INSERT cliente.

### 4.5 Critérios de aceitação — Onda 2

- [ ] Novo usuário B2C: Auth signup → perfil `public.users` com campos mínimos `free`/`active`/`user`.
- [ ] INSERT malicioso com `role=admin` ou `plan_type=premium` **rejeitado** (assert + trigger).
- [ ] `redeem_company_join_code`, `redeem_master_code`, webhooks **sem regressão** (GUCs existentes).
- [ ] `platform-provision-gym-admin` cria admin com perfil via bootstrap RPC.
- [ ] Usuários existentes inalterados.

### 4.6 Código aplicativo (fase de implementação posterior — fora A43.2)

| Item | Ação planejada |
|------|----------------|
| `authService.signUp` INSERT legado em `supabaseService.ts` | **Remover** INSERT cliente; confiar trigger + eventual `update_own_profile` |
| `LoginPage` valores `trial` locais | Manter IndexedDB se aplicável; cloud alinhada a `active` |
| Grants coluna amplos | Onda separada pós A41.1-C |

---

## 5. Auditoria de compatibilidade dos fluxos (12 itens)

| # | Fluxo | Origem | Identidade | RPC/EF/Tabela | Campos principais | Compatível Onda 2 | Regressão | Substituição |
|---|-------|--------|------------|---------------|-------------------|-------------------|-----------|--------------|
| 1 | `authService.signUp` | `supabaseService.ts` | anon→auth | Auth + **INSERT users** | nome, trial legado | **Parcial** — remover INSERT | Alta se INSERT mantido | Usar só Auth + trigger |
| 2 | `handle_new_user` | Trigger Auth | SD postgres | INSERT users | free, active, user | **Sim** após GUC | Alta sem GUC | Aplicar **018** |
| 3 | `redeem_company_join_code` | `joinCodeService` | auth | RPC | gym_id, roles | **Sim** (GUC redeem) | Média | Não |
| 4 | `preview_company_join_code` | joinCodeService | auth/anon* | RPC read | — | **Sim** | Baixa | Endurecer ACL (Onda 3) |
| 5 | `redeem_master_code` | `claimAcademyService` | auth | RPC | tenant, billing | **Sim** trusted | Média | Não |
| 6 | `platform_bootstrap_company_owner` | Edge provision | auth SA | RPC | owner user | **Sim** SD | Alta se REVOKE errado | Não |
| 7 | `platform-provision-gym-admin` | Edge | JWT+service | admin.createUser + RPC | auth+users | **Sim** | Média | Não usar create_auth_user |
| 8 | `acceptInvite` | `inviteService` | auth | link_staff + UPDATE | tenant/academy | **Sim** UPDATE trigger | Média | Confirmar RPC Hosted |
| 9 | `studentManagementService` | IndexedDB | local | databaseService | — | **N/A** Supabase | Baixa | Legado local |
| 10 | `update_own_profile` | vários | auth | RPC | perfil não billing | **Sim** profile_update | Baixa | Não |
| 11 | `insert_user_profile_after_signup` | — | anon? | RPC INSERT | arbitrário | **Desativar** Onda 1 | N/A | REVOKE/DROP |
| 12 | `create_auth_user` | scripts | anon? | RPC auth.users | confirmado | **Desativar** Onda 1 | N/A | REVOKE/Admin API |

\* anon em preview: **P1** — não bloqueia Onda 2; tratar Onda 3.

---

## 6. Compatibilidade com modelo comercial

| Campo | Uso app / migrations | Hosted CHECK | Plano |
|-------|------------------------|--------------|-------|
| `subscription_status` | TS legado `trial`; trigger 018 `active` | active, inactive, expired | Assert/trigger: **não** inserir `trial` no Hosted até migration CHECK aprovada |
| `trial_ends_at` | trial services | — | Mutável só trusted/webhook |
| `subscription_expires_at` / `expiry_date` | billing | — | Protegido trigger UPDATE |
| `plan_type` | free default signup | constraint plan | Assert: free no self-service |
| `academy_id` / `gym_id` | join RPCs | FK | Só trusted INSERT/UPDATE |
| `gym_role` / `tenant_role` / `role` | gates UI | CHECK enums | Assert bloqueia privilégio no signup |
| `access_blocked` | admin | — | Não inserível pelo cliente |

Stripe/Cakto: sem alteração de contrato webhook; `service_role` permanece autoridade.

---

## 7. Grants e RLS (matriz — evidência parcial)

Fonte primária Hosted: **A41.1-C1/C2 PENDENTE**. Narrativa A40/A41 (H-05) usada com ressalva.

| Campo | SELECT | INSERT | UPDATE | Papel autorizado esperado | Risco |
|-------|--------|--------|--------|---------------------------|-------|
| `role` | auth próprio | assert bloqueia não-user | trigger/RPC | self / trusted | **P0** se UPDATE livre |
| `tenant_role` | idem | assert | trigger + redeem | self / RPC | **P0** |
| `gym_role` | idem | assert | trigger + join | self / RPC | **P0** |
| `academy_id` | idem | bloqueado assert | trusted | RPC | **P0** |
| `gym_id` | idem | bloqueado assert | redeem_join | RPC | **P0** |
| `access_blocked` | **PENDENTE** | **PENDENTE** | **PENDENTE** | admin trusted | **P1** |
| `plan_type` | **PENDENTE** | assert | trigger | self free / webhook | **P0** |
| `subscription_status` | **PENDENTE** | assert | trigger | webhook | **P0** |
| `trial_ends_at` | **PENDENTE** | **PENDENTE** | **PENDENTE** | trusted | **P1** |
| `subscription_expires_at` | **PENDENTE** | — | **PENDENTE** | trusted | **P1** |
| `data_permissions` | narrativa grant | **PENDENTE** | **PENDENTE** | admin | **P1** |
| `security_settings` | narrativa grant | **PENDENTE** | **PENDENTE** | admin | **P1** |

**Ação futura:** após paste A41.1-C, REVOKE coluna granular + RLS UPDATE policies reconciliadas (fora escopo INSERT, mesma iniciativa segurança).

---

## 8. Plano de testes (ambiente controlado — não executar na A43.2)

### 8.1 Cadastro e identidade

| ID | Pré-condição | Identidade | Operação | Esperado | Falha segurança |
|----|--------------|------------|----------|----------|-----------------|
| T-01 | e-mail novo | anon→auth | signUp | perfil criado free/active | perfil ausente |
| T-02 | SA logado | auth SA | provision gym | owner + company | sem perfil |
| T-03 | código join válido | auth | redeem join | vínculo student | gym_id arbitrário via INSERT |
| T-04 | master válido | auth | redeem_master | owner tenant | billing auto-alterado cliente |
| T-05 | e-mail existente | anon | signUp | erro Auth | duplicata silenciosa |
| T-06 | sem JWT | anon | INSERT users | negado RLS+trigger | sucesso |
| T-07 | user A | auth A | INSERT id B | negado | sucesso |

### 8.2 Escalada

| ID | Operação | Esperado |
|----|----------|----------|
| T-10 | INSERT `role=developer` | EXCEPTION assert/trigger |
| T-11 | INSERT `tenant_role=company_admin` | EXCEPTION |
| T-12 | RPC `create_auth_user` pós Onda 1 | permission denied |
| T-13 | RPC `insert_user_profile_after_signup` outro uuid | permission denied |
| T-14 | UPDATE `subscription_status=premium` cliente | EXCEPTION trigger |
| T-15 | set_config + INSERT billing fields | sem trusted uid → EXCEPTION |

### 8.3 Administrativos

| ID | Fluxo | Esperado |
|----|-------|----------|
| T-20 | acceptInvite staff | membership + UPDATE users permitido |
| T-21 | update_own_profile nome | ok |
| T-22 | webhook simulado | UPDATE billing ok service_role |

**Evidência:** logs SQL, resposta PostgREST, row em `users` após cada teste.

---

## 9. Rollback por operação

| Operação | Rollback | Risco ao reverter |
|----------|----------|-------------------|
| REVOKE Onda 1 | GRANT EXECUTE anterior | **Reabre P0** — só emergência |
| CREATE assert | DROP FUNCTION | Só se trigger INSERT desativado |
| handle_new_user GUC | Restaurar definição **007** | Perde proteção INSERT |
| Trigger INSERT OR UPDATE | Recriar só UPDATE (**Hosted atual**) | **Reabre gap INSERT** |
| Policy restritiva | Restaurar `WITH CHECK (true)` | **Reabre P0** |
| DROP insert RPC | Recriar de backup **006** | **Não** sem REVOKE anon |

Usuários criados durante janela de deploy **mantêm** IDs; rollback não apaga linhas.

---

## 10. Riscos ainda desconhecidos

| ID | Descrição |
|----|-----------|
| U-01 | Callers externos PostgREST não inventariados para RPCs P0 |
| U-02 | Grants coluna efetivos (A41.1-C) |
| U-03 | Existência `link_staff_company_membership` no Hosted |
| U-04 | `FORCE ROW LEVEL SECURITY` desligado — impacto owner |
| U-05 | Divergência corpo `protect_*` Hosted **046** vs **018** no ramo INSERT |

---

## 11. Classificação final da FASE A43.2

**APROVADO PARA PLANEJAMENTO DE IMPLEMENTAÇÃO COM RESSALVAS**

| Ressalva | Mitigação |
|----------|-----------|
| Grants coluna PENDENTE | Executar A41.1-C antes de fechar Onda “grants” |
| `link_staff` não confirmado | F-EXIST em staging |
| CHECK `trial` | Ajustar assert no apply Hosted |
| `authService.signUp` legado | Tarefa código pós-SQL |

**Não classificado como:** implementado, implantado ou seguro em produção.

---

## 12. Declaração de conformidade desta fase

Nesta fase A43.2 o agente **apenas** produziu documentação. **Nenhuma migration foi aplicada. Nenhum SQL foi executado no Hosted. Nenhuma Edge Function foi implantada. Nenhum secret foi alterado. Nenhum dado foi modificado. Nenhum commit ou push foi realizado.**

Aguardar **GO explícito** do responsável para implementação em staging e subsequente produção.