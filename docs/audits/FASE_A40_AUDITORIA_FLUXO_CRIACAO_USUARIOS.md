# FASE A40 — Auditoria READ-ONLY do fluxo de criação e provisionamento de usuários

**Data:** 2025-12-09 (UTC-3)  
**Projeto:** FitCoach.IA (`D:\FitCoach.IA-main`)  
**Project Ref Hosted:** `dbugchiwqwnrnnnsszel`  
**Modo:** READ-ONLY — somente leitura de repositório + evidências Hosted declaradas pelo responsável  
**Artefato:** este relatório (sem alteração de código, migrations ou Hosted)

---

## 1. Resumo executivo

| Dimensão | Conclusão |
|----------|-----------|
| **App em produção (TS/Edge)** | **Não** chama `create_auth_user`. Cadastro principal: **Supabase Auth `signUp`** + provisionamento de `public.users` via **`handle_new_user`** (esperado) ou tentativas legadas de INSERT no cliente. |
| **Superfície Hosted P0** | `create_auth_user` com EXECUTE amplo + insert direto em `auth.users` com e-mail confirmado; política RLS de INSERT **`WITH CHECK (true)`**; trigger de billing **somente BEFORE UPDATE**; grants de coluna amplos para `anon`/`authenticated`. |
| **Repo vs Hosted** | Repositório **018+** desenha INSERT endurecido (`assert_users_self_service_insert`, GUC `auth_profile_provision`, policy `auth.uid() = id`) e trigger **INSERT OR UPDATE** — **não presumido** no Hosted. |
| **Papéis / academia** | Adesão de aluno: RPC **`redeem_company_join_code`**. Proprietário B2B: Edge **`platform-provision-gym-admin`** + **`platform_bootstrap_company_owner`**. Staff por convite: **`invites`** + UPDATE direto em `users` / RPC **`link_staff_company_membership`** (depende de migrations e RLS Hosted). |
| **Risco de privilégio indevido** | **Comprovado (Hosted):** criação de identidade fora do Auth oficial via `create_auth_user` se RPC for invocável. **Condicional:** INSERT permissivo + ausência de assert no INSERT; `acceptInvite` / `LoginPage` UPDATE em `users` com campos de tenant se RLS permitir. **Não comprovado:** app TS chama `create_auth_user`. |

**Veredito:** o **fluxo desejado pelo código recente** (Auth signUp → trigger → RPCs para vínculos) é **coerente em desenho**, mas o **Hosted confirmado** ainda expõe **caminhos paralelos e políticas fracas** que **não** correspondem ao pacote **017–018–046** local. Correções são **planejamento apenas** (§11).

---

## 2. Evidências Hosted (fornecidas — não reexecutadas nesta fase)

| ID | Afirmação confirmada pelo responsável |
|----|--------------------------------------|
| H-A40-01 | `public.create_auth_user(p_email, p_password, p_meta_data)` existe, **SECURITY DEFINER**, insere em `auth.users`, senha + e-mail auto-confirmado |
| H-A40-02 | **EXECUTE** em PUBLIC, `anon`, `authenticated` |
| H-A40-03 | `public.handle_new_user()` existe, **SECURITY DEFINER**; trigger `auth.users.on_auth_user_created` **ativo** |
| H-A40-04 | `public.users`: RLS **habilitado**, **sem** FORCE RLS |
| H-A40-05 | Política de INSERT com **`WITH CHECK (true)`** (permissiva) |
| H-A40-06 | `protect_users_billing_columns` atua **somente BEFORE UPDATE** |
| H-A40-07 | Grants excessivos de **coluna** para `anon` e `authenticated` |
| H-A40-08 | Constraints em `role`, `tenant_role`, `gym_role`, plano e assinatura |

**Cruzamento:** ver também IA-A.3.6/3.7 (`create_auth_user` P0) e IA-A.3.9 (trigger INSERT vs UPDATE, JSONB).

---

## 3. Inventário local — arquivos e funções (Etapa 1)

### 3.1 Autenticação e perfil (runtime)

| Caminho | Papel |
|---------|--------|
| `pages/LoginPage.tsx` | Signup B2C/B2B2C: `auth.signUp`, espera `handle_new_user`, join code, convite staff, UPDATE pontual `users` |
| `services/supabaseService.ts` | `authService.signUp` (Auth + **INSERT** `users` legado); `getCurrentUserProfile` |
| `components/LoginOrRegister.tsx` | `signInWithPassword` / `authService.signUp` |
| `services/createDefaultUsers.ts` | Demo: `signUp` + metadados nome/username |
| `pages/CreateDefaultUsersPage.tsx` | UI demo seed |
| `services/databaseService.ts` | `registerUser`, `initializeDefaultUsers` (**IndexedDB** + senha local) |
| `context/UserContext.tsx` | Hidrata perfil Supabase → IndexedDB |

### 3.2 Academia, Super Admin, vínculos

| Caminho | Papel |
|---------|--------|
| `services/joinCodeService.ts` | `preview_company_join_code`, `redeem_company_join_code` |
| `pages/AcademyJoinPage.tsx` | Aluno pós-login: resgate join code |
| `services/platformProvisionService.ts` | `provision_company_for_platform_super_admin`, invoke Edge gym admin |
| `pages/PlatformProvisionCompanyPage.tsx` | UI provisionamento academia + admin |
| `supabase/functions/platform-provision-gym-admin/index.ts` | `auth.admin.createUser` + `platform_bootstrap_company_owner` |
| `services/claimAcademyService.ts` | `redeem_master_code` (dono academia) |
| `pages/ClaimAcademyPage.tsx` | UI claim master |
| `services/inviteService.ts` | `invites` INSERT; `acceptInvite`; UPDATE `users`; RPC `link_staff_company_membership` |
| `pages/StudentManagementPage.tsx` | Convites personal; `createStudent` / `createTrainer` (legado local) |
| `services/studentManagementService.ts` | `registerUser` com `gymRole` |

### 3.3 Migrations / triggers / SQL (provisionamento)

| Caminho | Papel |
|---------|--------|
| `supabase/migrations/006_corrigir_rls_insert_users.sql` | `insert_user_profile_after_signup` (+ grants anon/auth) |
| `supabase/migrations/007_criar_trigger_perfil_automatico.sql` | `handle_new_user`; **DROP** RPC signup; INSERT policy `WITH CHECK (true)` |
| `supabase/migrations/008_trigger_perfil_simples.sql` | Variante trigger + RLS |
| `supabase/migrations/018_user_insert_privilege_hardening.sql` | `assert_users_self_service_insert`; trigger INSERT OR UPDATE; GUC no `handle_new_user`; INSERT `auth.uid()=id` |
| `supabase/migrations/033_platform_bootstrap_company_owner.sql` | RPC bootstrap owner |
| `supabase/migrations/041_redeem_master_ensure_user_profile.sql` | `trusted_user_provision` INSERT perfil |
| `supabase/migrations/022–026` | `redeem_company_join_code`, provision company |
| `supabase/create_default_users_complete.sql` | **`create_auth_user`** + seed dev/admin |
| `supabase/rls_policies.sql`, `migration_corrigir_rls_recursao.sql` | SELECT staff; UPDATE admin em alunos |

### 3.4 Edge / webhooks (criação Auth)

| Caminho | Papel |
|---------|--------|
| `supabase/functions/platform-provision-gym-admin/index.ts` | **Ativo:** `admin.createUser` |
| `docs/CODIGO_WEBHOOK_LIMPO.ts` | Exemplo `admin.createUser` (não runtime app) |

### 3.5 Conta e recuperação

| Caminho | Papel |
|---------|--------|
| `services/accountDeletionService.ts` | DELETE cliente em `users` + tabelas relacionadas |
| `pages/PrivacyPage.tsx` | Exclusão / anonimização |
| `services/databaseService.ts` | `resetPassword` (local) |
| Supabase Auth | reset via painel / e-mail (não auditado TS nesta fase) |

### 3.6 Documentação e auditorias

Relatórios A36, A37, A39; SQL A35, A37, A39; FASE 040 ( `insert_user_profile_after_signup` fraca ); dezenas de `.md` legados de cadastro — **não** tratados como verdade Hosted.

---

## 4. Uso de `create_auth_user` (Etapa 2)

### 4.1 Resultado da varredura

| Categoria | Ocorrências |
|-----------|-------------|
| **`.rpc('create_auth_user')` em TS/TSX** | **Nenhuma** |
| **Edge Functions (produção)** | **Nenhuma** |
| **Script SQL manual** | `supabase/create_default_users_complete.sql` (definição + chamadas seed) |
| **Documentação / auditoria** | A36, A37, A35 SQL, FASE_040_*, `create_default_users_*.sql` |
| **Testes automatizados** | **Nenhum** chamando a RPC |

### 4.2 Classificação

| Ocorrência | Tipo |
|------------|------|
| `create_default_users_complete.sql` | **Legado / operacional manual** |
| Relatórios A36–A37 | **Documentação** |
| Hosted H-A40-01/02 | **Superfície de API** — risco se função existir com grants reportados |

**Evidência expressa:** a aplicação **não** depende de `create_auth_user` para fluxos de produto; a dependência está no **PostgREST exposto** no Hosted.

---

## 5. Fluxos alternativos de cadastro (Etapa 3)

### 5.1 Anônimo / B2C (aluno ou individual)

| Etapa | Detalhe |
|-------|---------|
| **Quem inicia** | Usuário em `LoginPage` (ou `LoginOrRegister` → `authService.signUp`) |
| **Cria identidade** | `supabase.auth.signUp` |
| **E-mail** | Confirmação depende da config Auth (código trata `email_confirmed_at === null`) |
| **`public.users`** | **Esperado:** `handle_new_user` após insert em `auth.users`. **LoginPage** não chama mais `insert_user_profile_after_signup`; aguarda trigger e faz SELECT. **Legado:** `authService.signUp` ainda tenta `.insert(users)` com trial/expiry |
| **Papéis** | Trigger local fixa `role = 'user'`, `plan_type = 'free'`, `subscription_status = 'active'` (**018**) — metadados **não** definem `gym_role` no INSERT do trigger |
| **Academia** | Opcional: `redeem_company_join_code` no signup (se sessão ativa) ou `#/academy-join` depois |
| **Backend** | RPC join code (se migration aplicada); trigger + assert só se **018** Hosted |
| **Cliente envia** | e-mail, senha, `raw_user_meta_data.nome/username`; trial/demo flags via UPDATE pós-signup (`teste_sem_ia_inicio`, modo demo) |
| **Risco** | Hosted: INSERT policy `true` + trigger só UPDATE; UPDATE trial fields se policy permitir própria linha |

### 5.2 Aluno vinculado à academia (join code)

| Etapa | Detalhe |
|-------|---------|
| **Quem inicia** | Aluno autenticado |
| **API** | `redeem_company_join_code` / `preview_company_join_code` (`joinCodeService.ts`) |
| **Perfil** | Pré-requisito: linha em `users` (trigger ou INSERT) |
| **Papéis / vínculo** | **Servidor** na RPC (repo **022+**): membership / campos tenant — **não comprovado** byte-a-byte no Hosted |
| **Risco** | RPC ausente ou corpo antigo no Hosted → falha funcional, não necessariamente bypass |

### 5.3 Personal / professor / recepcionista

| Etapa | Detalhe |
|-------|---------|
| **Quem inicia** | Admin academia gera convite (`createInvite` → tabela `invites`) |
| **Cadastro** | Convidado cria conta Auth (signup) |
| **Vínculo** | `acceptInvite`: aluno **bloqueado** (mensagem join code); staff: RPC `link_staff_company_membership` + **UPDATE direto** `users` (`academy_id`, `tenant_role`, …) |
| **Backend** | RPC **025b** citada no erro; **invites** sem RLS no Hosted (A37) |
| **Risco** | UPDATE `tenant_role` sem trigger trusted se política admin/staff ampla; dependência de RLS + trigger UPDATE |

### 5.4 Administrador de academia (owner)

| Etapa | Detalhe |
|-------|---------|
| **Super Admin** | `provision_company_for_platform_super_admin` → Edge `platform-provision-gym-admin` |
| **Auth** | `service.auth.admin.createUser` (e-mail = empresa, senha definida no painel) |
| **Perfil** | `handle_new_user` + `platform_bootstrap_company_owner` (repo **033**) |
| **Claim alternativo** | Dono existente: `redeem_master_code` (`claimAcademyService`) |
| **Risco** | Edge exige `is_platform_super_admin`; bootstrap e grants RPC **pendentes** no Hosted |

### 5.5 Super Admin / Developer (plataforma)

| Etapa | Detalhe |
|-------|---------|
| **Papel global** | Tabela `platform_admin_roles` (Hosted: existe H15) + RPC `get_platform_authorization_context` |
| **Criação de papel** | `grant_platform_role_service` — **service_role** only (repo **017**) |
| **App** | `createDefaultUsers` / `initializeDefaultUsers` criam contas **sem** grant automático de platform role no código TS auditado |
| **Risco** | `create_auth_user` + metadados maliciosos **não** insere em `platform_admin_roles` no script local; papel plataforma exige RPC service |

### 5.6 Cadastro legado IndexedDB (academia demo)

| Etapa | Detalhe |
|-------|---------|
| **`studentManagementService.createStudent/Trainer/Receptionist`** | `registerUser` → **IndexedDB** com `gymRole`, senha hash local |
| **Supabase** | **Não** cria Auth por padrão neste caminho |
| **Risco** | Confusão operacional / contas fantasma locais; não escala multi-tenant cloud |

### 5.7 Seeds e scripts

| Fluxo | Meio |
|-------|------|
| `create_default_users_complete.sql` | **`create_auth_user`** → perfil rico em `users` |
| `createDefaultUsers.ts` | Auth `signUp` + trigger |

---

## 6. `handle_new_user` — local vs Hosted (Etapa 4)

### 6.1 Versões locais relevantes

| Versão | Arquivo | Comportamento |
|--------|---------|---------------|
| **007** | `007_criar_trigger_perfil_automatico.sql` | SECURITY DEFINER; lê `raw_user_meta_data` nome/username; `role` fixo `'user'`; INSERT sem GUC; `ON CONFLICT DO NOTHING`; falhas → WARNING |
| **018** | `018_user_insert_privilege_hardening.sql` | + GUC `auth_profile_provision` antes do INSERT; campos mínimos; `subscription_status` `'active'` |

### 6.2 Metadados privilegiados

No **007/018** auditados, **`gym_role` / `tenant_role` / `plan_type` privilegiado** não são lidos do metadata no INSERT do trigger. **Risco residual:** se definição **Hosted** for script antigo customizado ou INSERT paralelo pelo cliente preencher colunas antes do trigger.

### 6.3 Compatibilidade Hosted confirmada

| Item | Local | Hosted (narrativa) |
|------|-------|---------------------|
| Função existe | Sim | **Sim** (H-A40-03) |
| Trigger ativo | Sim (018) | **Sim** |
| GUC `auth_profile_provision` + assert | **018** | **Não comprovado** |
| Política INSERT | **018:** `auth.uid() = id` | **`WITH CHECK (true)`** (**DIVERGENTE**) |
| Trigger billing no INSERT | **018** assert | **Somente UPDATE** (**DIVERGENTE**) |

**Não presumir** que o corpo Hosted = **018**.

---

## 7. Matriz de segurança por papel (Etapa 5)

Legenda: **P** permitido (desenho repo ou fluxo típico); **N** negado; **C** condicional (RLS/RPC/trigger Hosted); **?** não comprovado.

| Ação | Anônimo | Aluno | Personal | Professor | Recepcionista | Admin academia | Super Admin | Developer |
|------|--------|-------|----------|-----------|---------------|----------------|-------------|-----------|
| Criar conta Auth (`signUp`) | C† | P | P | P | P | P | C | C |
| Invocar `create_auth_user` | **C‡** | **C‡** | **C‡** | **C‡** | **C‡** | **C‡** | **C‡** | **C‡** |
| Criar linha `public.users` (INSERT) | C | C | C | C | C | C | C | C |
| Atribuir `gym_role`/`tenant_role` (self) | N§ | N§ | N§ | N§ | N§ | N§ | ? | ? |
| Atribuir papel plataforma | N | N | N | N | N | N | P‖ | P‖ |
| Associar aluno ↔ academia | N | P (join RPC) | N | N | N | C | P (provision) | ? |
| Associar staff ↔ academia | N | N | C (convite+RPC) | C | C | C | C | ? |
| Alterar assinatura/plano | N | N | N | N | N | N | C | C |
| Bloquear usuário (`access_blocked`) | N | N | N | N | N | C | C | ? |
| Excluir usuário | N | C (próprio, cliente) | C | C | C | C | ? | ? |

† Signup público depende de políticas Auth.  
‡ Hosted H-A40-02: EXECUTE amplo — **P0** se confirmado; app **não** chama.  
§ Repo **018** `assert_users_self_service_insert` / trigger; Hosted **?** se só UPDATE trigger + INSERT policy true.  
‖ Via `grant_platform_role_service` (**service_role**), não UI padrão.

---

## 8. Divergências Hosted × repositório

| Tópico | Hosted confirmado | Repositório (estado desejado) | Classificação |
|--------|-------------------|-------------------------------|---------------|
| `create_auth_user` + EXECUTE | Existe + amplo | Script manual; zero TS | **DIVERGENTE / P0** |
| INSERT RLS `users` | `WITH CHECK (true)` | **018:** `auth.uid() = id` | **DIVERGENTE / P0** |
| Trigger billing | BEFORE **UPDATE** only | **018/046:** INSERT OR UPDATE + assert | **DIVERGENTE / P1** |
| `insert_user_profile_after_signup` | Possível legado (FASE 040) | **007** remove; LoginPage não usa | **PENDENTE** definição Hosted |
| `handle_new_user` + GUC | Existe | **018** com GUC | **PENDENTE** diff corpo |
| Join code / bootstrap | Parcial H17 | **022–033, 041** | **PENDENTE** apply |
| `invites` + UPDATE staff | Tabela sem RLS (A37) | Fluxo TS ativo | **DIVERGENTE / P1** |
| Column grants amplos | Confirmado H-A40-07 | REVOKE não centralizado em 018 | **DIVERGENTE / P1** |

---

## 9. Achados classificados

### A40-P0-01 — `create_auth_user` exposta via PostgREST

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | H-A40-01, H-A40-02; A36/A37 |
| **Impacto** | Contas arbitrárias com e-mail confirmado |
| **Condição** | Chamada RPC com anon/authenticated |
| **Não comprovado** | Exploração consumada |
| **Fase futura** | REVOKE/DROP; seed via Auth Admin API |

### A40-P0-02 — Política INSERT `WITH CHECK (true)` em `users`

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | H-A40-05 |
| **Impacto** | INSERT de perfis com `id` arbitrário se trigger não bloquear INSERT |
| **Condição** | JWT authenticated + PostgREST INSERT |
| **Correlação** | H-A40-06 trigger só UPDATE |
| **Fase futura** | Policy `auth.uid() = id`; trigger **INSERT OR UPDATE** + **018** |

### A40-P1-01 — Trigger `protect_users_billing_columns` sem ramo INSERT no Hosted

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | H-A40-06; A39-P1-01 |
| **Impacto** | Autocadastro pode definir colunas fora do perfil mínimo |
| **Fase futura** | Apply **018/046**; validar A39-05 |

### A40-P1-02 — Grants de coluna amplos (`anon`/`authenticated`)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | H-A40-07 |
| **Impacto** | Amplia superfície PostgREST; interação com RLS não substitui REVOKE desnecessário |
| **Fase futura** | Inventário A39-04; REVOKE mínimo |

### A40-P1-03 — Fluxo `acceptInvite` + UPDATE direto em `users`

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | `inviteService.ts` L265–268; `invites` sem RLS Hosted |
| **Impacto** | Escrita em `tenant_role` / `academy_id` sem RPC única |
| **Condição** | RLS permite UPDATE na linha |
| **Fase futura** | Consolidar em RPC trusted; endurecer `invites` |

### A40-P2-01 — `authService.signUp` INSERT redundante/legado

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | `supabaseService.ts` L754–757 |
| **Impacto** | Duplicidade com trigger; campos trial no cliente |
| **Fase futura** | Remover INSERT; confiar trigger + RPC trial servidor |

### A40-P2-02 — `LoginPage` UPDATE `teste_sem_ia_inicio` pós-signup

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | `LoginPage.tsx` L630–635 |
| **Impacto** | Depende de policy UPDATE + trigger para não alterar billing |
| **Fase futura** | RPC servidor para trial flags |

### A40-P2-03 — Cadastro staff/aluno via IndexedDB (`studentManagementService`)

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | `registerUser` + `gymRole` |
| **Impacto** | Papéis locais não refletidos no Hosted |
| **Fase futura** | Descontinuar ou sincronizar com Auth convites |

### A40-P3-01 — Documentação legada `insert_user_profile_after_signup`

| Campo | Conteúdo |
|-------|----------|
| **Evidência** | Muitos `.md` + migration **006** |
| **Impacto** | Ruído operacional |
| **Fase futura** | Confirmar DROP no Hosted; arquivar docs |

---

## 10. Plano de correção priorizado (Etapa 6 — sem implementação)

### 10.1 Funções a proteger

| Prioridade | Função / superfície | Ação proposta |
|------------|----------------------|---------------|
| P0 | `create_auth_user` | REVOKE EXECUTE PUBLIC/anon/auth; manter só `postgres` / service_role interno ou DROP |
| P0 | `insert_user_profile_after_signup` (se existir Hosted) | REVOKE anon; assert `auth.uid()` ou deprecar em favor do trigger |
| P1 | RPCs join / bootstrap / staff | Revisar EXECUTE; garantir gates `auth.uid()` |
| P2 | `update_own_profile` | JSONB schema (A38) |

### 10.2 Grants

- REVOKE column-level excessivo em `users` (H-A40-07).  
- Manter table GRANT mínimo compatível com RLS (SELECT/UPDATE own).  
- `service_role` apenas para Edge/webhooks.

### 10.3 Policies RLS

- Substituir INSERT **`WITH CHECK (true)`** por **`auth.uid() = id`**.  
- Revisar UPDATE admin-alunos: preferir RPC.  
- Avaliar FORCE RLS para defesa em profundidade (com teste de `service_role`).

### 10.4 Triggers

- Estender `trg_protect_users_billing_columns` para **INSERT OR UPDATE** (**046**).  
- Manter `handle_new_user` — **não remover** sem alternativa (Auth trigger + GUC **018**).  
- Diff Hosted vs **046** antes de apply.

### 10.5 Campos protegidos (cliente)

`gym_role`, `tenant_role`, `role`, `plan_type`, `subscription_status`, billing/voz/uso, `academy_id`/`gym_id`, `access_blocked` — já listados em trigger local; alinhar Hosted.

### 10.6 Fluxos que devem continuar

1. Auth `signUp` B2C.  
2. `handle_new_user` provisionando perfil mínimo.  
3. `redeem_company_join_code` para alunos.  
4. Edge Super Admin + `platform_bootstrap_company_owner`.  
5. `redeem_master_code` para owner.  
6. Confirmação e-mail (config Auth).

### 10.7 Riscos de regressão

- Signup quebrado se policy INSERT apertada sem trigger GUC.  
- Academias sem owner se Edge/bootstrap falhar.  
- Alunos sem vínculo se RPC join ausente.  
- Seeds manuais que dependiam de `create_auth_user`.

### 10.8 Ordem sugerida de implantação Hosted

1. Backup / PITR.  
2. **P0** REVOKE/DROP `create_auth_user`.  
3. Corrigir policy INSERT + deploy trigger **018/046** (mesma janela).  
4. REVOKE column grants.  
5. Validar `handle_new_user` (diff).  
6. Endurecer `invites` + RPC staff.  
7. Limpar código legado `authService.signUp` INSERT (fase código separada com GO).  
8. Testes smoke (§10.9).

### 10.9 Testes antes / depois (manual ou staging futuro)

| Caso | Esperado |
|------|----------|
| Signup aluno | Auth user + 1 linha `users` mínima |
| Join code | RPC ok; campos tenant corretos |
| Provision academia | Edge + bootstrap; owner membership |
| RPC `create_auth_user` como anon | **Negado** pós-correção |
| INSERT `users` com `id` alheio | **Negado** |
| UPDATE `plan_type` direto | **Negado** pelo trigger |
| Staff convite | Só via RPC / política esperada |

---

## 11. Pendências — consulta manual no Supabase

Usar `docs/sql/FASE_IA_A39_CONSULTAS_COMPLEMENTARES_READONLY.sql` e blocos A37-03 / A39-09:

1. Corpo e grants `create_auth_user`.  
2. Lista completa `pg_policies` em `users` (confirmar nome da policy `WITH CHECK (true)`).  
3. Timing INSERT do `trg_protect_users_billing_columns`.  
4. Existência e corpo `insert_user_profile_after_signup`.  
5. Corpo `handle_new_user` vs **018**.  
6. Existência e grants `link_staff_company_membership`, `redeem_company_join_code`, `platform_bootstrap_company_owner`.  
7. Config Auth: confirmação de e-mail obrigatória ou não.

---

## 12. Declaração de encerramento

| Regra | Cumprida |
|-------|----------|
| READ-ONLY | Sim |
| Sem alteração funcional | Sim |
| Sem SQL Hosted | Sim |
| Sem commit/push/deploy | Sim |
| Hosted vs local separados | Sim |
| `create_auth_user` sem uso no app registrado | Sim |

---

*Fase A40 — diagnóstico para decisão de hardening de criação/provisionamento com GO explícito e backup.*