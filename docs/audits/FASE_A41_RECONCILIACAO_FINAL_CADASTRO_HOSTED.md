# FASE A41 — Reconciliação final READ-ONLY do fluxo de cadastro no Supabase Hosted

**Data:** 2025-12-09 (UTC-3)  
**Projeto:** FitCoach.IA  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Dependência:** `docs/audits/FASE_A40_AUDITORIA_FLUXO_CRIACAO_USUARIOS.md`  
**Modo:** READ-ONLY — sem DDL/DML, sem RPC operacional, sem alteração de código ou Hosted  
**Artefatos desta fase:** este relatório + `docs/sql/FASE_A41_CONSULTAS_READONLY_CADASTRO.sql`

---

## 1. Resumo executivo

| Item | Situação |
|------|----------|
| **Diagnóstico global** | **PARCIAL** — evidências narrativas Hosted (§4) estão documentadas; **paste SQL das Etapas A–G desta fase ainda não fornecido** nesta conversa → várias linhas permanecem **PENDENTE** |
| **Riscos confirmados (narrativa Hosted)** | **P0:** `create_auth_user` SECURITY DEFINER + EXECUTE amplo + insert `auth.users` sem `auth.uid()`; **P0:** INSERT policy `WITH CHECK (true)` + ausência de trigger billing em INSERT |
| **Fluxo legítimo esperado** | Auth `signUp` → `on_auth_user_created` → `handle_new_user` → vínculos via RPC (`redeem_company_join_code`, bootstrap owner, etc.) |
| **Repo vs Hosted** | Pacote local **018/033/046/022+** **não** presumido aplicado; divergências já conhecidas (INSERT policy, trigger timing, column grants) |
| **App** | **Zero** `.rpc('create_auth_user')` (A40); dependência de produção é Auth + trigger + RPCs documentadas no repo |

**Veredito:** o Hosted **não** está reconciliado com o desenho endurecido do repositório até que os resultados de `FASE_A41_CONSULTAS_READONLY_CADASTRO.sql` sejam executados manualmente e colados (sanitizados). Esta fase **autoriza apenas planejamento** de correção; **não** implementação.

---

## 2. Identificação do projeto

| Campo | Valor |
|-------|--------|
| Repositório | `D:\FitCoach.IA-main` |
| Project Ref | `dbugchiwqwnrnnnsszel` |
| Ambiente | Produção única (sem staging formal documentado em F023) |
| Escopo A41 | Cadastro Auth, `public.users`, funções/triggers/policies/grants, RPCs de vínculo |

---

## 3. Consultas: preparadas, executadas e pendentes

### 3.1 Arquivo SQL (execução manual pelo responsável)

`docs/sql/FASE_A41_CONSULTAS_READONLY_CADASTRO.sql` agrega:

| Bloco | Etapa | Conteúdo |
|-------|-------|----------|
| A41-META | — | Metadados de sessão |
| Etapa A | Policies + RLS flags | `pg_policies`, `relrowsecurity` |
| Etapa B | Triggers | `auth.users` + `public.users` |
| Etapa C | Funções cadastro/proteção | 7 funções + variante só existência |
| Etapa D | EXECUTE ACL | 9 nomes de função |
| Etapa E | RPC provisionamento | 10 funções + `routine_privileges` |
| Etapa F | Grants tabela/coluna | + filtro colunas sensíveis |
| Etapa G | Constraints | `pg_constraint` |
| EXTRA | Dependências / DELETE policies | Catálogo |

**Sobreposição:** blocos similares existem em `FASE_IA_A39_CONSULTAS_COMPLEMENTARES_READONLY.sql` — A41 é o pacote **focado em cadastro** exigido nesta fase.

### 3.2 Status de execução (nesta entrega do agente)

| Consulta | Executada no Hosted pelo agente | Resultado colado pelo responsável nesta fase |
|----------|-----------------------------------|---------------------------------------------|
| Etapas A–G (A41 SQL) | **Não** | **PENDENTE** |
| Evidências narrativas §4 | N/A | **Fornecidas** (fatos confirmados) |
| A37-02 / A37-03 (definições) | **Não** | **PENDENTE** (recomendado cruzar) |

---

## 4. Resultados Hosted fornecidos pelo responsável (não inventados)

Estas afirmações **entram** nesta reconciliação como **CONFIRMADO (narrativa)** até paste SQL contraditório.

### 4.1 `create_auth_user`

- Existe `public.create_auth_user(p_email text, p_password text, p_meta_data jsonb)`.
- **SECURITY DEFINER**; owner **postgres**.
- **EXECUTE:** PUBLIC, `anon`, `authenticated` (identificado).
- Insere em `auth.users`; `email_confirmed_at = NOW()`; sem validação de `auth.uid()` / papel admin no corpo inspecionado.
- App: **sem** `.rpc('create_auth_user')` (A40).
- Repo: `supabase/create_default_users_complete.sql`.

**Não concluir** remoção sem inventário de scripts externos — ver bloco EXTRA dependências (A41 SQL).

### 4.2 `handle_new_user`

- Existe; **SECURITY DEFINER**; owner **postgres**.
- Trigger **`auth.users.on_auth_user_created`**: **AFTER INSERT**, ativo, executa `handle_new_user`.
- Cria perfil em `public.users`.

### 4.3 `public.users`

- RLS **habilitado**; **FORCE RLS desabilitado**.
- Policy INSERT com **`WITH CHECK (true)`**.
- Policies UPDATE: própria conta + administradores da mesma academia (narrativa).
- Grants amplos de **tabela** e **coluna** (`anon` / `authenticated`).
- `protect_users_billing_columns`: **somente BEFORE UPDATE**.
- **Nenhum** trigger customizado **BEFORE INSERT** identificado.
- Column grants amplos citados: `security_settings`, `subscription_status`, `tenant_role`, `username`, `data_permissions` (INSERT/SELECT/UPDATE).
- Constraints: `role`, `tenant_role`, `gym_role`, `plan_type`, `subscription_status`.

### 4.4 Fluxo local (A40 — não equivale ao Hosted)

- `auth.signUp` + trigger; join code; Edge provision; INSERT legado em `authService.signUp`; IndexedDB em `studentManagementService`; `acceptInvite` UPDATE staff.

---

## 5. Inventário local (reconciliação com A40)

| Área | Artefatos principais |
|------|----------------------|
| Migrations INSERT/trigger | `006`, `007`, `008`, `017`, `018`, `032`, `046` |
| Provisionamento | `026`, `027`, `029`, `033`, `035`, `041` |
| Join code | `022`, `022b`, `024` |
| Script `create_auth_user` | `create_default_users_complete.sql` |
| UI/serviços | `LoginPage.tsx`, `supabaseService.authService.signUp`, `joinCodeService`, `platformProvisionService`, `inviteService`, Edge `platform-provision-gym-admin` |
| Testes | `joinCodeService.test.ts`, `platformProvisionService.test.ts`, `claimAcademyService.test.ts` |

**Regra:** existência de migration local **≠** apply no Hosted.

---

## 6. Reconciliação Local × Hosted (tabela Etapa H)

| Objeto | Repositório local (intenção) | Hosted (evidência A41) | Divergência |
|--------|------------------------------|-------------------------|-------------|
| `create_auth_user` | Script manual; não deve estar em prod API | Existe + EXECUTE amplo | **DIVERGENTE / P0** |
| `handle_new_user` | `018`: GUC `auth_profile_provision` | Existe + trigger AFTER INSERT | **COMPATÍVEL** (existência); **PENDENTE** diff corpo |
| `insert_user_profile_after_signup` | `007` DROP; `006` legado | **PENDENTE** Etapa C | **?** |
| Trigger `auth.users` | `on_auth_user_created` em `018` | Confirmado ativo | **CONFIRMADO** |
| INSERT policy `users` | `018`: `auth.uid() = id` | `WITH CHECK (true)` | **DIVERGENTE / P0** |
| UPDATE policy `users` | Staff/admin em scripts RLS | Narrativa confirmada | **PENDENTE** lista verbatim (Etapa A) |
| Proteção billing INSERT | `018/046`: INSERT OR UPDATE + assert | Só BEFORE UPDATE | **DIVERGENTE / P0** |
| `assert_users_self_service_insert` | `018` | **PENDENTE** Etapa C | **?** |
| `users_row_columns_changed` | `032/046` | **PENDENTE** Etapa C | **?** |
| Grants `users` | Não REVOKE total em 018 | Amplos tabela/coluna | **DIVERGENTE / P1** |
| `redeem_company_join_code` | `022+`; REVOKE PUBLIC em `022b` | **PENDENTE** Etapa E (H17 parcial histórico) | **PENDENTE** |
| `platform_bootstrap_company_owner` | `033`; EXECUTE auth+service | **PENDENTE** Etapa E | **PENDENTE** |
| `provision_company_for_platform_super_admin` | `026+`; gate Super Admin | **PENDENTE** Etapa E | **PENDENTE** |

---

## 7. Análise por etapa (expectativa vs pendência)

### 7.1 Etapa A — RLS policies

**Objetivo:** confirmar policies efetivas e conflitos.

| Esperado após paste | Uso |
|---------------------|-----|
| Lista `policyname`, `cmd`, `roles`, `qual`, `with_check` | Validar INSERT permissivo; overlap SELECT staff |

**Até lá:** INSERT `WITH CHECK (true)` permanece **CONFIRMADO (narrativa)**.

### 7.2 Etapa B — Triggers

**Confirmado (narrativa):** `on_auth_user_created`; `trg_protect_users_billing_columns` BEFORE UPDATE only.

**Pendente:** timing exato (`pg_get_triggerdef`), triggers DELETE, `update_users_updated_at`.

### 7.3 Etapa C — Funções

**Pendente:** corpos Hosted vs `018`/`046`; existência `insert_user_profile_after_signup`; `search_path` em cada função.

**Análise local (não Hosted):**

- `handle_new_user` (**018**): `role` fixo `'user'` no INSERT; metadata só nome/username — **reduz** risco de papel via metadata **se** Hosted igual.
- `create_auth_user` (script): `raw_user_meta_data` = `p_meta_data` — risco de metadata não validada em **auth.users**, separado de colunas `public.users`.

### 7.4 Etapa D — EXECUTE

**Confirmado (narrativa):** `create_auth_user` → PUBLIC/anon/authenticated.

**Pendente:** ACL das demais funções; distinguir trigger function vs RPC invocável.

### 7.5 Etapa E — RPCs vínculo

**Repo (referência para diff futuro):**

| RPC | Gate local (resumo) |
|-----|---------------------|
| `redeem_company_join_code` | `auth.uid()`; assentos; empresa ativa (`026+`) |
| `platform_bootstrap_company_owner` | Chamada pós-Edge; parâmetros company + owner (`033`) |
| `provision_company_for_platform_super_admin` | Super Admin (`029`+) |
| `get_platform_authorization_context` | `017`/`025` |

**Hosted:** definição, `auth.uid()`, EXECUTE — **PENDENTE**.

### 7.6 Etapa F — Grants

**Confirmado (narrativa):** grants amplos; colunas sensíveis citadas.

**Pendente:** matriz completa Etapa F SQL; TRUNCATE/TRIGGER privilege.

### 7.7 Etapa G — Constraints

**Confirmado (narrativa):** CHECKs papel/plano/assinatura.

**Pendente:** `convalidated`, FK ON DELETE, UNIQUE username/email.

---

## 8. Matriz final de segurança (Etapa I)

Legenda: **P** permitido · **N** negado · **C** condicional · **?** não comprovado  
Colunas **Base:** RLS · GRT · TRG · FN · LOC · INS (insuficiente)

### 8.1 Anônimo (`anon`)

| Permissão | Class. | Base |
|-----------|--------|------|
| Criar conta Auth | C | Auth config · não SQL |
| Criar perfil `users` | C | GRT + **INS** INSERT policy true + sem trigger INSERT |
| Invocar `create_auth_user` | C | **FN** EXECUTE narrativa P0 |
| Alterar terceiros | N/C | RLS esperado · **INS** |

### 8.2 Aluno (`authenticated`, sem staff)

| Permissão | Class. | Base |
|-----------|--------|------|
| Criar conta | P/C | LOC `signUp` |
| Criar perfil | C | TRG `handle_new_user` + **INS** INSERT policy |
| Alterar próprio perfil | C | RLS + TRG UPDATE + `update_own_profile` |
| Alterar terceiros | N | RLS · **INS** |
| Atribuir papel | N/C | TRG UPDATE local; **INS** INSERT |
| Alterar assinatura/plano | N/C | TRG billing UPDATE; **INS** bypass INSERT |
| Vincular academia | P/C | **FN** `redeem_company_join_code` · **INS** RPC Hosted |
| Excluir conta | C | LOC DELETE cliente · **INS** policy DELETE |

### 8.3 Personal / professor / recepcionista

| Permissão | Class. | Base |
|-----------|--------|------|
| Cadastro | P/C | Auth + convite |
| Vínculo academia | C | **LOC** `acceptInvite` + RPC **`link_staff_company_membership`** · invites sem RLS (A37) |
| Atribuir papel a si | N/C | **INS** UPDATE `tenant_role` direto |

### 8.4 Administrador academia

| Permissão | Class. | Base |
|-----------|--------|------|
| UPDATE alunos | C | **RLS** narrativa admin · **TRG** não cobre JSONB |
| Criar contas Auth | ? | Sem Edge local padrão; alunos fazem signup |

### 8.5 Super Admin / Developer

| Permissão | Class. | Base |
|-----------|--------|------|
| Provisionar academia | C | **LOC** Edge + RPC · **INS** apply Hosted |
| Papel plataforma | C | **FN** `grant_*_service` service_role only (**017**) · **INS** |

---

## 9. Achados classificados

### A41-P0-01 — `create_auth_user` invocável sem autorização interna

| | |
|-|-|
| **Evidência** | §4.1 narrativa Hosted |
| **Impacto** | Contas Auth arbitrárias |
| **Condição** | PostgREST RPC |
| **Não comprovado** | Abuso em logs |
| **Futuro** | REVOKE/DROP + runbook seed |

### A41-P0-02 — INSERT RLS `WITH CHECK (true)` sem defesa INSERT no trigger billing

| | |
|-|-|
| **Evidência** | §4.3 + §4.1 trigger só UPDATE |
| **Impacto** | Perfil com `id`/campos fora do mínimo |
| **Condição** | authenticated INSERT |
| **Futuro** | Policy `auth.uid()=id` + trigger **018/046** |

### A41-P0-03 — Column grants amplos em campos de papel/assinatura/config

| | |
|-|-|
| **Evidência** | §4.3 narrativa |
| **Impacto** | Superfície PostgREST além do necessário |
| **Condição** | Grants + RLS |
| **Futuro** | REVOKE coluna; mínimo table |

### A41-P1-01 — Divergência pacote `018`/`046` não refletido no Hosted

| | |
|-|-|
| **Evidência** | Reconciliação §6 |
| **Impacto** | Autocadastro ≠ desenho repo |

### A41-P1-02 — `inviteService` UPDATE direto + tabela `invites` (A37)

| | |
|-|-|
| **Evidência** | A40; RLS invites off Hosted |
| **Impacto** | Vínculo staff fora de RPC única |

### A41-P2-01 — `authService.signUp` INSERT duplicado

| | |
|-|-|
| **Evidência** | A40 · `supabaseService.ts` |
| **Impacto** | Campos trial do cliente |

### A41-P2-02 — `studentManagementService` IndexedDB-only

| | |
|-|-|
| **Evidência** | A40 |
| **Impacto** | Papéis locais fantasmas |

### A41-P3-01 — FORCE RLS desabilitado

| | |
|-|-|
| **Evidência** | §4.3 |
| **Impacto** | Defesa em profundidade menor para owner bypass |

---

## 10. Riscos confirmados vs potenciais

| Tipo | Itens |
|------|--------|
| **Confirmados (narrativa Hosted)** | P0-01, P0-02 (política + trigger timing), superfície column grants (P0-03 narrativa) |
| **Potenciais** | Exploração consumada; corpo `handle_new_user` divergente; RPC join/bootstrap ausentes ou fracos; `insert_user_profile` legado executável |
| **Não alegar** | Vazamento massivo de `users` só por grants sem condição de RLS/policies coladas |

---

## 11. Plano de correção priorizado (Etapa J — sem implementação)

### 11.1 Ordem sugerida

1. **Backup / PITR** + janela comunicada  
2. **P0** REVOKE EXECUTE `create_auth_user` (PUBLIC, anon, auth) — manter caminho postgres/service para scripts documentados  
3. **P0** Substituir INSERT policy (`auth.uid() = id`) + deploy trigger **INSERT OR UPDATE** (**046**) + `assert_users_self_service_insert`  
4. **P0** Confirmar `handle_new_user` (diff) — **não remover**; ajustar GUC se necessário  
5. **P1** REVOKE column grants desnecessários  
6. **P1** Inventário RPC: join, bootstrap, provision; revogar anon onde aplicável  
7. **P2** Código: remover INSERT em `authService.signUp`; endurecer `acceptInvite` para RPC only  
8. **P2** Descontinuar cadastro IndexedDB academia ou sincronizar Auth  
9. Testes §11.3  

### 11.2 Template por correção (exemplo P0-01)

| Campo | Conteúdo |
|-------|----------|
| **Objetivo** | Impedir RPC `create_auth_user` para clientes |
| **Objetos** | `public.create_auth_user`, ACL |
| **Dependências** | Inventário scripts ops; alternativa Auth Admin API |
| **Regressão** | Seeds manuais que chamam função com role postgres |
| **Pré-condições** | Paste A41 Etapa D confirma grants |
| **Aceite** | `anon`/`authenticated` sem EXECUTE |
| **Rollback** | Restaurar ACL a partir de backup catálogo |
| **Autorização** | GO explícito Hosted |

### 11.3 Testes antes / depois (sem execução nesta fase)

- Signup B2C → 1 auth user + 1 perfil mínimo  
- RPC `create_auth_user` como anon → negado  
- INSERT `users` com `id` ≠ `auth.uid()` → negado  
- UPDATE `plan_type` direto → negado pelo trigger  
- Join code e provision Super Admin (contas controle)  

---

## 12. Critérios para autorizar fase de implementação

| # | Critério |
|---|----------|
| 1 | Resultados **sanitizados** das Etapas A–G (A41 SQL) arquivados |
| 2 | Diff byte-a-byte ou checklist: `handle_new_user`, `protect_users_billing_columns` vs **046** |
| 3 | Confirmação existência/ausência `insert_user_profile_after_signup` + EXECUTE |
| 4 | Inventário EXECUTE RPC join/bootstrap/provision |
| 5 | Plano de rollback e backup aprovado |
| 6 | GO escrito do responsável Hosted + produto |
| 7 | Smoke tests definidos em staging **ou** janela produção com contas teste isoladas |

---

## 13. Declaração de encerramento A41

| Condição | Atendido |
|----------|----------|
| Consultas preparadas (`FASE_A41_CONSULTAS_READONLY_CADASTRO.sql`) | **Sim** |
| Resultados SQL colados nesta entrega | **Não** — diagnóstico **PARCIAL** |
| Evidências narrativas Hosted documentadas | **Sim** (§4) |
| Divergências classificadas | **Sim** (§6, §9) |
| Pendências explícitas | **Sim** (§3.2, §7) |
| Local ≠ Hosted distinguido | **Sim** |
| Nenhuma correção executada | **Sim** |

---

## 14. Próximo passo humano

1. Executar `docs/sql/FASE_A41_CONSULTAS_READONLY_CADASTRO.sql` (bloco a bloco).  
2. Colar resultados **sem PII** (policies, grants, flags; definições de função revisadas).  
3. Abrir fase de **implementação planejada** somente após §12.

---

*Fase A41 — reconciliação final documental; complementa A40 e pacotes IA-A.3.x.*