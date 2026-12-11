# FASE A41.1 — Complementação das evidências Hosted (READ-ONLY)

**Data:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Complementa:** `docs/audits/FASE_A41_RECONCILIACAO_FINAL_CADASTRO_HOSTED.md`  
**SQL manual:** `docs/sql/FASE_A41_1_CONSULTAS_COMPLEMENTARES_READONLY.sql`  
**Modo:** READ-ONLY — sem DDL/DML no Hosted; sem alteração de código; sem correções aprovadas

---

## 0. Resumo

Esta fase **não** invalida nem substitui os resultados já fornecidos pelo responsável nas fases A40/A41 (§1). Ela **adiciona**:

- Consultas SELECT focadas em policies, RPCs de vínculo/provisionamento e grants de colunas prioritárias (A41.1 SQL).
- Inventário **local** de dependências (Tarefa D) para orientar futura revogação **sem** tratar remoção como segura hoje.

**Status do diagnóstico Hosted pós-A41.1:** continua **PARCIAL** até colagem dos blocos **A41.1-A / B / C** executados no SQL Editor.

---

## 1. Evidências Hosted confirmadas (preservadas — narrativa fornecida)

Fonte: briefing A41/A40/A41.1 e reconciliação A41 §4. **Não** substituídas por inferência do repositório.

| ID | Afirmação |
|----|-----------|
| H-01 | `create_auth_user(p_email, p_password, p_meta_data)` existe; SECURITY DEFINER; owner postgres; EXECUTE PUBLIC/anon/authenticated; insert `auth.users`; `email_confirmed_at = NOW()`; sem `auth.uid()` no corpo inspecionado |
| H-02 | `handle_new_user()` existe; SECURITY DEFINER; trigger `auth.users.on_auth_user_created` AFTER INSERT ativo |
| H-03 | `public.users`: RLS on; FORCE RLS off |
| H-04 | Policy INSERT com `WITH CHECK (true)` |
| H-05 | Policies UPDATE: próprio perfil + admin mesma academia (narrativa) |
| H-06 | Grants amplos tabela e coluna (anon/authenticated); colunas citadas incluem `security_settings`, `subscription_status`, `tenant_role`, `username`, `data_permissions` |
| H-07 | `protect_users_billing_columns` apenas BEFORE UPDATE; sem trigger custom BEFORE INSERT em `public.users` |
| H-08 | CHECKs em `role`, `tenant_role`, `gym_role`, `plan_type`, `subscription_status` |
| H-09 | App **sem** `.rpc('create_auth_user')` (A40) |

**Nota:** políticas verbatim (`policyname`, `qual`, `with_check` por linha) → **ausentes em paste SQL** até execução **A41.1-A**.

---

## 2. Evidências locais (repositório — não equivalem ao Hosted)

### 2.1 Fluxo de cadastro (TypeScript / Edge)

| Caminho | Mecanismo |
|---------|-----------|
| `pages/LoginPage.tsx` | `auth.signUp`; comentário/aguardo `handle_new_user`; `preview_company_join_code` / `redeem_company_join_code` |
| `services/supabaseService.ts` | `authService.signUp` — Auth + **INSERT** legado em `users` (sem `insert_user_profile` RPC no grep atual) |
| `services/joinCodeService.ts` | `.rpc('preview_company_join_code')`, `.rpc('redeem_company_join_code')` |
| `services/platformProvisionService.ts` | `.rpc('provision_company_for_platform_super_admin')`; invoke Edge gym admin |
| `supabase/functions/platform-provision-gym-admin/index.ts` | `auth.admin.createUser`; `.rpc('platform_bootstrap_company_owner')` |
| `services/claimAcademyService.ts`, `services/masterCodeService.ts` | `.rpc('redeem_master_code')` |
| `services/createDefaultUsers.ts` | `signUp` + comentário perfil via `handle_new_user` |
| `services/inviteService.ts` | UPDATE direto `users` (staff); não usa as RPCs da Etapa B |

**Chamadas `.rpc` ausentes no TS/Edge:** `create_auth_user`, `insert_user_profile_after_signup`, `assert_users_self_service_insert`.

### 2.2 Migrations e SQL (definições locais)

| Objeto | Onde | Papel local |
|--------|------|-------------|
| `assert_users_self_service_insert` | `018_user_insert_privilege_hardening.sql` (CREATE); chamada em `018`, `019`, `022`, `032`, `046` | Valida INSERT autocadastro no **trigger** |
| `handle_new_user` | `007`, `008`, `018`; trigger `on_auth_user_created` | Provisiona perfil pós-Auth; **018** seta GUC `auth_profile_provision` |
| `insert_user_profile_after_signup` | `006`; **DROP** em `007_criar_trigger_perfil_automatico.sql` | Legado RPC signup |
| `platform_bootstrap_company_owner` | `033_platform_bootstrap_company_owner.sql` | REVOKE PUBLIC/anon; GRANT authenticated + service_role |
| `redeem_company_join_code` / `preview_*` | `026+`, `022b` hardening | Adesão aluno |
| `provision_company_for_platform_super_admin` | `026`, `027`, `029` | Super Admin provisiona empresa |
| `redeem_master_code` | várias migrations redeem/claim | Dono academia |
| `create_auth_user` | `create_default_users_complete.sql` | Seed manual; **não** migration numerada |

---

## 3. Evidências ainda ausentes (requerem paste pós-SQL A41.1)

| Bloco SQL | O que falta confirmar no Hosted |
|-----------|----------------------------------|
| **A41.1-A** | Lista completa `pg_policies` (nomes, `cmd`, `qual`, `with_check`); valores exatos `rls_enabled` / `force_rls` |
| **A41.1-B1/B2** | Corpos de `preview_company_join_code`, `redeem_company_join_code`, `platform_bootstrap_company_owner`, `provision_company_for_platform_super_admin`, `redeem_master_code`, `assert_users_self_service_insert`; `search_path` |
| **A41.1-B3** | EXECUTE efetivo por grantee (incl. overloads) |
| **A41.1-C1/C2** | Matriz grantee × privilege tabela/coluna para anon/auth/service_role |
| **A41.1-C3** | Quais colunas prioritárias **existem** vs legado `academias_id` |
| **A41** completo | Triggers `auth.users`/`public.users`; `create_auth_user` / `handle_new_user` / `insert_user_profile` definições; constraints |
| **Extras** | Existência `insert_user_profile_after_signup` + EXECUTE; diff `protect_users_billing_columns` vs **046** |

---

## 4. Riscos confirmados (com base nas evidências §1 — não ampliados)

| ID | Risco | Severidade |
|----|-------|------------|
| RC-01 | Invocação PostgREST de `create_auth_user` cria identidade Auth confirmada sem controle de papel | **P0** |
| RC-02 | INSERT policy permissiva + trigger billing sem INSERT | **P0** |
| RC-03 | Grants de coluna amplos em campos de papel/plano/config (narrativa H-06) | **P0/P1** |
| RC-04 | App não chama `create_auth_user` — superfície é **API/SQL**, não UI | Contexto (não reduz RC-01) |

---

## 5. Riscos potenciais (condicionais — exigem paste A41.1)

| ID | Risco | Condição |
|----|-------|----------|
| RP-01 | RPC join/provision com EXECUTE anon ou corpo fraco | Paste B3 + B2 |
| RP-02 | `insert_user_profile_after_signup` ainda executável por anon | Paste A41 Etapa C |
| RP-03 | `assert_users_self_service_insert` **ausente** no Hosted enquanto INSERT policy true | Paste B1 |
| RP-04 | `platform_bootstrap_company_owner` invocável sem gate Super Admin no corpo Hosted | Paste B2 |
| RP-05 | Exploração efetiva já ocorrida | Não alegar sem logs |

---

## 6. Dependências que impedem remoção ou revogação imediata

### 6.1 `create_auth_user`

| Tipo dependência | Detalhe |
|------------------|---------|
| **Runtime app** | **Nenhuma** chamada `.rpc` (A40) |
| **Scripts repo** | `create_default_users_complete.sql` (chamadas seed) |
| **Operação humana** | Possíveis execuções históricas no SQL Editor **fora** do repo |
| **Implicação** | REVOKE/DROP **não** quebra o app TS; pode quebrar **runbook de seed** se ainda usado com role postgres no Editor |

### 6.2 `insert_user_profile_after_signup`

| Tipo dependência | Detalhe |
|------------------|---------|
| **Runtime app** | **Nenhuma** `.rpc` no TS atual; `LoginPage` usa trigger |
| **Migrations** | Criada em **006**; removida em **007** no desenho local |
| **Docs legados** | Múltiplos `.md` / `migration_criar_funcao_insert_user_profile.sql` |
| **Hosted** | **Desconhecido** se função ainda existe |
| **Implicação** | Não revogar até confirmar ausência ou migrar callers externos |

### 6.3 `handle_new_user`

| Tipo dependência | Detalhe |
|------------------|---------|
| **Auth** | Trigger `on_auth_user_created` confirmado ativo (H-02) |
| **App** | `LoginPage`, `createDefaultUsers.ts` assumem perfil automático |
| **Implicação** | **Não remover** sem substituto (Auth hook alternativo ou RPC provisionamento confiável) |

### 6.4 `assert_users_self_service_insert`

| Tipo dependência | Detalhe |
|------------------|---------|
| **Runtime app** | **Nenhuma** chamada direta |
| **Trigger** | `protect_users_billing_columns` em **018/032/046** (local) |
| **Hosted** | Existência/corpo **pendente** A41.1-B |
| **Implicação** | Função pode ser **só interna** ao trigger; REVOKE EXECUTE ao cliente pode ser irrelevante se já sem grant |

### 6.5 `platform_bootstrap_company_owner`

| Tipo dependência | Detalhe |
|------------------|---------|
| **Edge** | `platform-provision-gym-admin/index.ts` — `.rpc(...)` após `admin.createUser` |
| **UI** | `platformProvisionService.ts` → fluxo Super Admin |
| **Migration local** | GRANT **authenticated** (**033**) — caller deve ser JWT Super Admin na Edge |
| **Implicação** | Revogar EXECUTE de `authenticated` **quebraria** provisionamento se Edge usar JWT do admin (não service_role) |

---

## 7. Tarefa D — Mapa de referências locais (detalhado)

### 7.1 `create_auth_user`

| Classificação | Arquivos |
|---------------|----------|
| **Script SQL** | `supabase/create_default_users_complete.sql` (CREATE + uso) |
| **TS/Edge** | **Nenhum** |
| **Auditoria/SQL** | A35/A37/A41 consultas; A36/A37/A40/A41 relatórios |
| **Testes** | **Nenhum** |

### 7.2 `insert_user_profile_after_signup`

| Classificação | Arquivos |
|---------------|----------|
| **Migrations** | `006_corrigir_rls_insert_users.sql` (CREATE+GRANT); `007` DROP |
| **Scripts** | `migration_criar_funcao_insert_user_profile.sql`, `grant_execute_funcao_rpc.sql`, `testar_funcao_rpc*.sql`, `verificar_*.sql` |
| **TS/Edge** | **Nenhum** `.rpc` atual |
| **Docs** | Vários guias de cadastro legados (`DIAGNOSTICO_*`, `INSTRUCOES_MIGRACAO_*`, etc.) |

### 7.3 `handle_new_user`

| Classificação | Arquivos |
|---------------|----------|
| **Migrations** | `007`, `008`, `018` (+ trigger auth) |
| **Scripts** | `VERIFICAR_TRIGGER*.sql`, `CRIAR_PERFIL_MANUAL.sql` |
| **TS** | `LoginPage.tsx` (comentário); `createDefaultUsers.ts` |
| **Edge** | Indireto via Auth após `admin.createUser` |

### 7.4 `assert_users_self_service_insert`

| Classificação | Arquivos |
|---------------|----------|
| **Migrations** | `018` CREATE; referências em `019`, `022`, `032`, `046` |
| **TS/Edge** | **Nenhum** |
| **SQL catálogo** | Bloco **A41.1-D-SQL** (callers no catálogo) |

### 7.5 `platform_bootstrap_company_owner`

| Classificação | Arquivos |
|---------------|----------|
| **Migration** | `033_platform_bootstrap_company_owner.sql` |
| **Edge** | `supabase/functions/platform-provision-gym-admin/index.ts` |
| **TS** | `platformProvisionService.ts` (via Edge, não RPC direto do browser para bootstrap) |
| **Docs** | `MIGRATIONS_BILLING_ORDER.md` |

---

## 8. Consultas para execução manual pelo responsável

Ordem sugerida (arquivo `FASE_A41_1_CONSULTAS_COMPLEMENTARES_READONLY.sql`):

1. **A41.1-A** — policies + RLS flags  
2. **A41.1-B1** — existência/metadata RPCs  
3. **A41.1-B3** — EXECUTE ACL  
4. **A41.1-B2** — definições (revisar/sanitizar)  
5. **A41.1-C3** — colunas existentes  
6. **A41.1-C1 / C2** — grants tabela/coluna  
7. **A41.1-D-SQL** — callers de `assert_users_self_service_insert` no catálogo  

Complementar com blocos de `FASE_A41_CONSULTAS_READONLY_CADASTRO.sql` (triggers, `create_auth_user`, `handle_new_user`, constraints) se ainda não executados.

**Ao colar resultados:** não incluir e-mails reais, hashes, tokens; truncar definições se necessário, mantendo trechos de `auth.uid()`, grants e gates.

---

## 9. Relação com correções futuras

- Esta fase **não** aprova migrations, REVOKE ou DROP.  
- RC-01/RC-02 permanecem válidos com narrativa §1 mesmo antes do paste A41.1.  
- Paste A41.1 **pode** reclassificar RP-* → confirmado ou descartado.  
- Dependências §6 devem ser revisitadas antes de qualquer GO de implementação (critérios A41 §12).

---

## 10. Declaração de encerramento A41.1

| Regra | Cumprida |
|-------|----------|
| Somente SELECT no SQL entregue | Sim |
| Sem alteração Hosted/código | Sim |
| Resultados anteriores preservados | Sim (§1) |
| Inventário local Tarefa D | Sim (§7) |
| Paste SQL Hosted nesta entrega | **Não** — pendente usuário |

---

*FASE A41.1 — complementação documental; executar SQL e arquivar resultados sanitizados para fechar lacunas da A41.*