# FASE A42 — Auditoria READ-ONLY de dependências e plano de correção (cadastro / `public.users`)

**Data:** 2025-12-10 (UTC-3)  
**Projeto:** FitCoach.IA (`D:\FitCoach.IA-main`)  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Dependências:** FASE A40, A41, A41.1; IA-A.3.9; FASE 040 (mapa legado)  
**Modo:** READ-ONLY — sem DDL/DML no Hosted, sem migrations novas, sem alteração de código funcional, sem commit/push/deploy  
**Artefato:** este relatório (único arquivo criado nesta fase)

---

## 1. Resumo executivo

| Dimensão | Conclusão |
|----------|-----------|
| **Objetivo da fase** | Mapear dependências de cadastro e mutações em `public.users` **antes** de qualquer correção no Hosted |
| **App (TS/Edge)** | Cadastro de produto: **`auth.signUp`** + espera **`handle_new_user`**; vínculos por RPC (`redeem_company_join_code`, `redeem_master_code`, `platform_bootstrap_company_owner`, `link_staff_company_membership`); perfil por **`update_own_profile`**; **não** chama `create_auth_user` nem `insert_user_profile_after_signup` |
| **Hosted (narrativa A40/A41)** | Superfície **P0** paralela ao app: `create_auth_user` EXECUTE amplo; INSERT RLS **`WITH CHECK (true)`**; trigger billing **só BEFORE UPDATE**; grants amplos tabela/coluna |
| **Repo vs Hosted** | Pacote **017–018–046–022+** descreve endurecimento **não presumido** aplicado; lacunas de paste SQL (A41/A41.1) impedem fechar diff byte-a-byte |
| **Legado local** | `authService.signUp` ainda **INSERT** cliente em `users`; `studentManagementService` cria/bloqueia alunos só em **IndexedDB**; `masterCodeService` existe mas **sem** import em páginas |

**Classificação de conclusão:** **APROVADO COM RESSALVAS** — inventário e matriz de fluxos suficientes para **planejar** correção; ressalvas: existência Hosted de `insert_user_profile_after_signup`, timing INSERT do trigger billing, RPCs join/provision (**022–033**) e paste A41/A41.1 ainda **PENDENTE**.

---

## 2. Evidências confirmadas no Hosted

Fonte: narrativa preservada nas fases A40, A41 e A41.1 (**não** reexecutada pelo agente nesta fase).

| ID | Evidência |
|----|-----------|
| H-01 | `create_auth_user(p_email, p_password, p_meta_data)` — SECURITY DEFINER, owner postgres, EXECUTE PUBLIC/anon/authenticated, insert em `auth.users`, e-mail auto-confirmado, sem `auth.uid()` no corpo inspecionado |
| H-02 | `handle_new_user()` — SECURITY DEFINER; trigger `auth.users.on_auth_user_created` AFTER INSERT **ativo** |
| H-03 | `public.users` — RLS **on**, FORCE RLS **off** |
| H-04 | Policy INSERT com **`WITH CHECK (true)`** |
| H-05 | Grants amplos de **tabela** e **coluna** para anon/authenticated (incl. `security_settings`, `subscription_status`, `tenant_role`, `username`, `data_permissions`) |
| H-06 | `protect_users_billing_columns` — trigger **somente BEFORE UPDATE**; **sem** trigger custom BEFORE INSERT em `public.users` |
| H-07 | Constraints em `role`, `tenant_role`, `gym_role`, `plan_type`, `subscription_status` |
| H-08 | App **sem** `.rpc('create_auth_user')` (confirmado por varredura A40 + A42) |

**Pendente no Hosted (não contradiz, falta paste):** corpo exato de `handle_new_user` vs **018**; existência/EXECUTE de `insert_user_profile_after_signup`; presença de `assert_users_self_service_insert`; definições/ACL de `redeem_company_join_code`, `provision_company_for_platform_super_admin`, `platform_bootstrap_company_owner`; TRUNCATE em anon/authenticated (citado em auditorias IA-A.3.5 — **confirmar** com A41.1-C); políticas UPDATE completas (lista de `policyname`).

---

## 3. Evidências confirmadas no repositório

### 3.1 Migrations relevantes (ordem lógica — **não** = Hosted)

| Migration / script | Papel em cadastro / `users` |
|--------------------|-----------------------------|
| `006_corrigir_rls_insert_users.sql` | Cria `insert_user_profile_after_signup` + GRANT anon/auth |
| `007_criar_trigger_perfil_automatico.sql` | `handle_new_user`; **DROP** `insert_user_profile_after_signup`; INSERT policy `WITH CHECK (true)` |
| `008_trigger_perfil_simples.sql` | Variante de trigger |
| `010_billing_security_phase1.sql` | `protect_users_billing_columns`; trigger **BEFORE UPDATE** |
| `017_platform_authorization_foundation.sql` | `update_own_profile`; trigger billing com GUC `profile_update` |
| `018_user_insert_privilege_hardening.sql` | `assert_users_self_service_insert`; trigger **INSERT OR UPDATE**; GUC `auth_profile_provision` em `handle_new_user`; policy INSERT `auth.uid() = id` |
| `019`–`022` + `022b`, `023`, `023b`, `026`–`029`, `033`, `041`–`049` | Join code, master redeem, provision Super Admin, bootstrap owner, trusted INSERT perfil |
| `032`, `046` | Corpos evoluídos de `protect_users_billing_columns` (+ `redeem_join`, schema-safe) |
| `create_default_users_complete.sql` | **`create_auth_user`** + seed manual (fora da cadeia numerada) |

Ver ordem operacional: `docs/MIGRATIONS_BILLING_ORDER.md`.

### 3.2 Runtime (frontend + Edge)

| Camada | Cadastro / mutação em `users` |
|--------|-------------------------------|
| `pages/LoginPage.tsx` | `signUp`; SELECT/UPDATE pontual; `acceptInvite`; join code no signup |
| `services/supabaseService.ts` | `authService.signUp` → Auth + **`.insert(users)`** legado; `saveUserToSupabase` → RPC |
| `components/LoginOrRegister.tsx` | `authService.signUp` |
| `services/joinCodeService.ts` | join RPCs |
| `pages/AcademyJoinPage.tsx` | join pós-login |
| `services/claimAcademyService.ts` | `redeem_master_code` |
| `pages/ClaimAcademyPage.tsx` | UI claim owner |
| `services/platformProvisionService.ts` | provision RPC + Edge invoke |
| `supabase/functions/platform-provision-gym-admin/index.ts` | `auth.admin.createUser` + `platform_bootstrap_company_owner` |
| `services/inviteService.ts` | staff: `link_staff_company_membership` + **UPDATE** `users` |
| `services/studentManagementService.ts` | create/block — **IndexedDB** (`databaseService`) |
| Webhooks (`cakto-webhook`, `stripe-webhook`, `check-subscription-renewals`) | service_role UPDATE `users` |

---

## 4. Inventário de dependências

Legenda de camadas: **FE** frontend, **SVC** serviço TS, **EDGE** Edge Function, **SQL-M** migration numerada, **SQL-S** script/manual, **DOC** documentação/auditoria, **ADM** processo operacional humano.

### 4.1 `create_auth_user`

| Camada | Ocorrências | Notas |
|--------|-------------|--------|
| FE / SVC / EDGE | **Nenhuma** `.rpc('create_auth_user')` | Superfície Hosted ≠ app |
| SQL-S | `supabase/create_default_users_complete.sql` (definição + seeds dev/admin); `create_default_users*.sql` indireto | Execução manual SQL Editor |
| SQL-M | **Não** em migrations 010–051 | Risco: script histórico aplicado no Hosted |
| DOC | A35, A36–A41, FASE_040_* | Evidência P0 |
| ADM | Seeds “usuário padrão” documentados em `CHECKLIST_VERIFICACAO.md` e similares | Alternativa desejada: **Auth Admin API** / `signUp` |

**Remoção / REVOKE EXECUTE:** não quebra fluxos **do app**; pode quebrar **seeds manuais** e integrações externas não inventariadas → exigir varredura catálogo + tráfego PostgREST antes de DROP.

### 4.2 `insert_user_profile_after_signup`

| Camada | Ocorrências |
|--------|-------------|
| FE / SVC | **Nenhuma** (LoginPage migrado para trigger; comentários legados em docs raiz) |
| SQL-M | `006` (CREATE + GRANT); `007` (**DROP**); scripts espelho `migration_criar_funcao_insert_user_profile.sql`, `grant_execute_funcao_rpc.sql` |
| SQL-S | testes `testar_funcao_rpc*.sql`, `docs/CRIAR_USUARIO_TESTE_V2.sql` |
| DOC | dezenas de `.md` na raiz (diagnóstico cadastro 2024) — **não** prova Hosted |

**Hosted:** existência **PENDENTE** (A41 Etapa C). Se existir com EXECUTE anon → **P0** adicional (corpo **006** aceita `p_plan_type`, `p_subscription_status`, `role` via `p_user_data` sem validar `auth.uid()`).

### 4.3 `handle_new_user`

| Camada | Ocorrências |
|--------|-------------|
| FE | `LoginPage.tsx` (aguarda trigger); `createDefaultUsers.ts` |
| SQL-M | `007`, `008`, **`018`** (GUC trusted INSERT) |
| Trigger | `auth.users` → `public.users` (**crítico** — não remover sem substituto Auth) |

### 4.4 `protect_users_billing_columns`

| Camada | Ocorrências |
|--------|-------------|
| SQL-M | `010`, `017`, `018`, `019`, `022`, `032`, `046` |
| SQL-S | `seed_default_platform_roles.sql`, `create_default_users_final.sql` (DISABLE/ENABLE trigger para seed) |
| SVC / EDGE | Indireto: mutações billing via RPC com GUC `app.trusted_billing_mutation`; webhooks service_role |
| FE | `inviteService` UPDATE tenant; `LoginPage` UPDATE `teste_sem_ia_inicio`; `authService.signUp` INSERT billing; limites (`subscriptionService`, `academiaLimitsService`) UPDATE contadores |

**Hosted narrativa:** só **UPDATE** → INSERT malicioso **não** passa por assert local **018/046**.

### 4.5 `assert_users_self_service_insert`

| Camada | Ocorrências |
|--------|-------------|
| FE / SVC | **Nenhuma** chamada direta |
| SQL-M | `018` (CREATE); chamada em corpo `protect_users_billing_columns` em **018/019/022/032/046** |

**Hosted:** existência **PENDENTE**.

### 4.6 `update_own_profile`

| Camada | Ocorrências |
|--------|-------------|
| SVC | `platformAuthorizationService.ts`, `supabaseService.saveUserToSupabase` |
| FE | `ProfilePage.tsx`, `WelcomeSurvey.tsx` |
| SQL-M | `017` |
| Testes | `services/__tests__/platformAuthorization.test.ts`, `supabase/tests/017_*` |

### 4.7 `platform_bootstrap_company_owner`

| Camada | Ocorrências |
|--------|-------------|
| EDGE | `platform-provision-gym-admin/index.ts` |
| SQL-M | `033` (REVOKE PUBLIC/anon; GRANT authenticated + service_role) |
| Interno | Chama `_redeem_master_code_apply` (**027+**) |

### 4.8 `redeem_company_join_code` / `preview_company_join_code`

| Camada | Ocorrências |
|--------|-------------|
| SVC | `joinCodeService.ts` |
| FE | `LoginPage.tsx`, `AcademyJoinPage.tsx` |
| SQL-M | `022`, `023`, `026`, `022b` (REVOKE PUBLIC em preview/redeem) |

**Hosted:** FASE 040 relatou RPCs join **ausentes** em momento anterior — **revalidar** paste A41.1-B; app **depende** delas para aluno.

### 4.9 `redeem_master_code`

| Camada | Ocorrências |
|--------|-------------|
| SVC | `claimAcademyService.ts` (**ativo**); `masterCodeService.ts` (**sem** uso em `pages/`) |
| FE | `ClaimAcademyPage.tsx`, hint em `LoginPage` |
| SQL-M | `023b`, `027`–`029`, `039`–`049` (evolução `_redeem_master_code_apply`) |

Fluxo: **proprietário** pós-pagamento / provisionamento; **não** substituto de join code para aluno (**024.7**).

### 4.10 `auth.signUp`

| Arquivo | Uso |
|---------|-----|
| `pages/LoginPage.tsx` | Cadastro principal B2C / aluno com join |
| `services/supabaseService.ts` | `authService.signUp` |
| `components/LoginOrRegister.tsx` | Registro alternativo |
| `services/createDefaultUsers.ts` | Demos |

### 4.11 INSERT / UPDATE diretos em `public.users` (TypeScript)

| Operação | Arquivo | Autenticação esperada | Campos sensíveis |
|----------|---------|------------------------|------------------|
| **INSERT** | `supabaseService.authService.signUp` | Sessão pós-signUp | `plan_type`, `subscription_status`, `expiry_date`, limites voz |
| **UPDATE** | `LoginPage.tsx` | `auth.uid() = id` | `teste_sem_ia_inicio` |
| **UPDATE** | `inviteService.acceptInvite` | convidado | `academy_id`, `tenant_role`, `academias_id`, contadores uso |
| **UPDATE** | `subscriptionService`, `trialLimitsService`, `academiaLimitsService` | titular | contadores voz/USO (billing-adjacent) |
| **UPDATE** | `accountDeletionService`, `subscriptionRenewalService` | titular / fluxo conta | perfil / status |
| **UPDATE** | Edge webhooks | service_role | billing |
| **SELECT** | Múltiplos serviços | RLS-dependent | leitura ampla se grants/policy fracos |

Nenhum outro `.insert` em `users` no TS de produção além de `authService.signUp` e exemplo `docs/CODIGO_WEBHOOK_LIMPO.ts`.

---

## 5. Matriz dos fluxos legítimos

Status: **Ativo** = chamada identificada no código atual; **Legado** = caminho paralelo ou só local; **Condicional** = depende de migrations/RLS no Hosted.

| # | Fluxo | Arquivo / função | Auth exigida | RPC / Edge | Campos `users` tocados | Autorização (desenho repo) | Triggers / GUC | Migrations chave | Status |
|---|-------|------------------|--------------|------------|-------------------------|----------------------------|----------------|------------------|--------|
| 1 | Cadastro aluno (com join) | `LoginPage.handleSignup` + `joinCodeService` | anon → authenticated | `auth.signUp`; `redeem_company_join_code` | INSERT trigger; join altera vínculos via RPC | Join: `auth.uid()` + rate limit (**022+**) | `handle_new_user`; `redeem_join` no trigger **046** | 007, 018, 022–026 | **Ativo**; join **Condicional** Hosted |
| 2 | Cadastro usuário comum B2C | `LoginPage` | anon → auth | `signUp` only | Perfil mínimo via trigger; UPDATE opcional `teste_sem_ia_inicio` | **018:** assert no INSERT | `auth_profile_provision` | 007, 018 | **Ativo** |
| 2b | Cadastro via `LoginOrRegister` | `authService.signUp` | anon | signUp + **client INSERT** | `plan_type`, `subscription_status`, `expiry_date`, voz | Duplica trigger; bypassa assert se policy true | INSERT billing trigger **ausente** no Hosted narrativa | 006 legado | **Legado ativo** |
| 3 | Admin academia (owner novo) | Edge `platform-provision-gym-admin` | Super Admin caller + service | `admin.createUser`; `platform_bootstrap_company_owner` | Owner: `_redeem_master_code_apply` | Gate Super Admin em **033** + Edge JWT | `trusted_user_provision` / `redeem_master` | 033, 027+ | **Ativo** |
| 4 | Provision academia Super Admin | `platformProvisionService` | platform_super_admin | `provision_company_for_platform_super_admin` | Indireto (company); pode criar owner separado | RPC gate **029** | N/A em `users` na provision só empresa | 026, 029 | **Ativo** |
| 5 | Entrada aluno código academia | `AcademyJoinPage` / signup | authenticated | `preview_*`, `redeem_*` | `gym_id`, espelhos, licença (**022/023**) | authenticated; não anon | `redeem_join` | 022–023 | **Ativo**; Hosted **Condicional** |
| 6 | Entrada owner código master | `ClaimAcademyPage` / `claimAcademyService` | authenticated | `redeem_master_code` | owner fields via `_redeem_master_code_apply` | Owner único; rate limit **029** | `redeem_master` | 027–029, 042+ | **Ativo**; `masterCodeService` **Legado** |
| 7 | Convite professor / staff | `inviteService.acceptInvite` | authenticated convidado | `link_staff_company_membership` + UPDATE | `tenant_role`, `academy_id`, `academias_id` | Convite + RPC **025b** | trigger UPDATE billing | 025b, 022 | **Ativo** |
| 8 | Convite recepcionista | Idem (`invitedRole`) | idem | idem | idem | idem | idem | idem | **Ativo** |
| 9 | Personal trainer | Convite staff `personal` / listagem | auth | RPC staff + SELECT clientes | `tenant_role`; heurística `plan_type` em `personalTrainerService` | Multi-academia staff | — | 022+ | **Ativo** (convite); vínculo clientes **heurístico** |
| 10 | Perfil auto trigger | DB `handle_new_user` | N/A (trigger) | — | INSERT mínimo `role=user`, metadata nome | GUC **018** | `on_auth_user_created` | 007, 018 | **Ativo** (Hosted H-02) |
| 11 | Atualização perfil próprio | `saveUserToSupabase` | authenticated | `update_own_profile` | allowlist perfil + JSONB | `auth.uid()` + SD **017** | `profile_update` GUC no trigger | 017 | **Ativo** |
| 12 | Bloqueio / desbloqueio aluno | `studentManagementService` | admin UI (local) | **Nenhuma** RPC | `access_blocked` etc. | **Somente IndexedDB** — **não** sincroniza Supabase na implementação atual | RPCs **050/051** leem `access_blocked` no servidor | schema `access_blocked` | **Legado local** / gap cloud |

**Fluxos administrativos sem Auth app:** `create_auth_user` (SQL script); seeds `create_default_users_*.sql` com DISABLE trigger; webhooks alteram billing com service_role.

---

## 6. Análise específica: `create_auth_user`

### 6.1 Usos inventariados

- **Produção app:** ausente.
- **Operacional:** `create_default_users_complete.sql` e variantes; possível aplicação histórica no Hosted (H-01).
- **Alternativa segura:** `supabase.auth.admin.createUser` (já usada em `platform-provision-gym-admin`) com service role **somente** na Edge; cadastro público via **`auth.signUp`** oficial.

### 6.2 Pode restringir EXECUTE ou remover?

| Critério | Avaliação |
|----------|-----------|
| Fluxos legítimos do produto | **Não dependem** |
| Scripts admin | **Dependem** até migrar para Admin API |
| Risco de quebra oculta | Médio — APIs externas não mapeadas; usar paste A41-EXTRA (dependências catálogo) antes de DROP |
| Recomendação de plano | **Fase 1 Hosted:** REVOKE EXECUTE de PUBLIC, anon, authenticated; manter postgres/service_role; documentar seeds; **não** DROP até período de observação |

---

## 7. Análise específica: `insert_user_profile_after_signup`

### 7.1 Chamadores e conflito com `handle_new_user`

| Aspecto | Detalhe |
|---------|---------|
| App atual | **Não chama** RPC |
| Migration **007** | Remove função em favor do trigger |
| Duplicidade | Se **Hosted** ainda tiver RPC + trigger: dois caminhos de INSERT; RPC **006** permite `p_user_id` arbitrário + `role`/`plan_type`/`subscription_status` parametrizados |
| `p_user_data` | JSONB merge em colunas de perfil incl. **`role`** default `'user'` mas overridable via JSON |
| Compatibilidade | Trigger **018** fixa `role='user'` no INSERT — **reduz** risco **se** Hosted = **018**; INSERT cliente (`authService.signUp`) pode **conflitar** com linha do trigger (duas linhas ou ON CONFLICT) |

### 7.2 Plano (sem execução)

1. Confirmar existência Hosted (A41 Etapa C).
2. Se existir: REVOKE anon/authenticated; deprecar; garantir trigger único.
3. Remover referências operacionais em scripts de teste após janela.

---

## 8. Análise da tabela `public.users` (Hosted narrativa × repo)

| Tópico | Hosted (narrativa) | Repositório (018/046) | Divergência |
|--------|-------------------|------------------------|-------------|
| RLS | ON, FORCE off | 007+ ON | Compatível (FORCE ainda off local) |
| INSERT policy | `WITH CHECK (true)` | `auth.uid() = id` (**018**) | **DIVERGENTE P0** |
| TRIGGER billing timing | BEFORE **UPDATE** only | BEFORE **INSERT OR UPDATE** (**018** → **046**) | **DIVERGENTE P0/P1** |
| `assert_users_self_service_insert` | Pendente | Presente **018** | **PENDENTE** |
| Column grants amplos | Confirmado narrativa | REVOKE progressivos em migrations recentes (parcial) | **DIVERGENTE P1** |
| TRUNCATE anon/auth | Citado em IA-A.3.5 — confirmar paste | Não desejado em repo | **PENDENTE / P1** |
| `update_own_profile` | Metadados A37-02 | **017** allowlist + JSONB | **Compatível** metadados; diff corpo pendente |
| Join / provision RPCs | Pendente paste | **022–033** | **Possível DIVERGENTE CRÍTICO** se nunca aplicados (FASE 040 EV-16) |

**Constraints:** ambos os lados citam CHECK em papéis/plano — alinhamento **parcial**; não substituem RLS/trigger.

---

## 9. Divergências Hosted × repositório (consolidado)

1. **P0 — PostgREST:** `create_auth_user` executável por anon.
2. **P0 — INSERT aberto:** policy true + ausência de ramo INSERT no trigger billing (narrativa).
3. **P1 — Pacote 018/046 não presumido:** assert, GUC `auth_profile_provision`, policy INSERT idêntica.
4. **P1 — Grants coluna** em campos de autorização/billing/JSONB.
5. **P1 — Cliente TS:** `authService.signUp` INSERT rico em billing; `inviteService` UPDATE tenant.
6. **P1/P2 — Join stack 022+:** estado Hosted inconcluso vs app atual.
7. **P2 — Bloqueio aluno:** UI grava `access_blocked` só IndexedDB; backend **050/051** espera coluna no Postgres.
8. **Legado — `studentManagementService.createStudent/Trainer`:** usuários só locais, não Auth.

---

## 10. Riscos por severidade

### P0 (corrigir antes de endurecer produção)

| ID | Risco | Dependência que impede ação brusca |
|----|-------|--------------------------------------|
| A42-P0-01 | RPC `create_auth_user` cria identidade confirmada sem Auth | Seeds manuais → migrar Admin API primeiro |
| A42-P0-02 | INSERT RLS `true` + sem assert INSERT no trigger Hosted | Cadastro legítimo via trigger **e** INSERT duplicado `authService` — ordem: trigger INSERT **antes** policy restrita, testar signUp |
| A42-P0-03 | `insert_user_profile_after_signup` se existir no Hosted | Verificar telemetria PostgREST |

### P1

| ID | Risco |
|----|-------|
| A42-P1-01 | Grants coluna em `tenant_role`, `subscription_status`, etc. |
| A42-P1-02 | UPDATE direto cliente em campos de tenant/billing contadores |
| A42-P1-03 | RPCs join/provision ausentes ou ACL fraca no Hosted |
| A42-P1-04 | `platform_bootstrap_company_owner` EXECUTE authenticated sem gate Hosted confirmado |

### P2

| ID | Risco |
|----|-------|
| A42-P2-01 | JSONB sem schema em `update_own_profile` (A38) |
| A42-P2-02 | Documentação raiz desatualizada (RPC signup) |
| A42-P2-03 | `masterCodeService` órfão vs `claimAcademyService` |
| A42-P2-04 | Heurística `personalTrainerService` para clientes |

### Potenciais (não comprovados)

- Exploração já ocorrida no Hosted.
- Integrações de terceiros chamando RPCs legadas.

---

## 11. Plano de correção priorizado (especificação — **sem SQL executável**)

### Onda 0 — Evidência (human-in-the-loop)

1. Executar `FASE_A41_CONSULTAS_READONLY_CADASTRO.sql` e `FASE_A41_1_CONSULTAS_COMPLEMENTARES_READONLY.sql` (blocos separados).
2. Arquivar resultados sanitizados; fechar PENDENTE de join RPCs e `insert_user_profile`.

### Onda 1 — Superfície P0 Hosted (sem mudar app ainda)

1. **REVOKE EXECUTE** `create_auth_user` de PUBLIC, anon, authenticated; reter service/postgres.
2. Se existir: **REVOKE** `insert_user_profile_after_signup` de anon/authenticated.
3. Monitorar erros 401/403 PostgREST 7 dias.

### Onda 2 — Integridade INSERT `public.users` (migration futura homologada)

1. Recriar trigger `trg_protect_users_billing_columns` com **INSERT OR UPDATE** alinhado a **046** (incl. `redeem_join`, `auth_profile_provision`, `trusted_user_provision`).
2. Garantir função `assert_users_self_service_insert` presente.
3. Substituir policy INSERT: **`WITH CHECK (auth.uid() = id)`** (ou equivalente estrito).
4. **REVOKE** privilégios de coluna desnecessários em anon/authenticated; remover TRUNCATE se confirmado.
5. Considerar **FORCE RLS** para role table owner bypass audit (avaliar impacto service_role).

**Preservar:** trigger `handle_new_user` (ajustar corpo se diff); GUC no trigger; RPCs join, master, bootstrap, provision com gates existentes.

### Onda 3 — Alinhamento aplicativo (após Hosted onda 2)

1. Remover **INSERT** cliente em `authService.signUp`; confiar em trigger + `getUserFromSupabase` retry (padrão `LoginPage`).
2. Revisar `inviteService` — preferir conclusão só via `link_staff_company_membership` sem UPDATE privilegiado cliente, ou garantir RLS que negue colunas de tenant.
3. Migrar contadores (`subscriptionService`, `academiaLimitsService`) para RPCs de consumo já existentes (**016**, `academy_consume_usage`) onde possível.
4. Implementar bloqueio aluno em Supabase (RPC admin ou UPDATE com RLS gym-admin) alinhado a `access_blocked`.

### Onda 4 — Limpeza legada

1. Arquivar scripts `create_auth_user` para ambiente dev somente.
2. Remover/DROP `insert_user_profile_after_signup` no Hosted após confirmação zero chamadas.
3. Avaliar remoção `masterCodeService` ou redirecionar para `claimAcademyService`.

### Onda 5 — Hardening secundário

1. Schema check JSONB em `update_own_profile` (opcional P2).
2. Sincronizar `PrivacyPage` com RPC (A38).

**Não fazer:** aplicar migrations 022–051 em produção sem staging e backup (A41 §12).

---

## 12. Testes de regressão (pós-correção — checklist)

| ID | Cenário | Resultado esperado |
|----|---------|-------------------|
| T-01 | SignUp B2C `LoginPage` | Auth user + linha `users` via trigger; sem INSERT cliente |
| T-02 | SignUp + join code com sessão | `redeem_company_join_code` ok; vagas/licença |
| T-03 | SignUp join sem sessão (email confirm) | Código pendente sessionStorage; redeem após login |
| T-04 | Super Admin provision company + Edge gym admin | Auth user + `platform_bootstrap_company_owner` ok |
| T-05 | Owner `redeem_master_code` | JSONB sucesso; sem segundo owner |
| T-06 | Convite recepcionista/treinador | `link_staff_company_membership` + perfil staff |
| T-07 | `update_own_profile` nome/foto/JSONB | Ok; username só via RPC |
| T-08 | UPDATE direto `subscription_status` como authenticated | **Negado** (trigger) |
| T-09 | INSERT `users` como anon com `role=admin` | **Negado** (policy + trigger) |
| T-10 | RPC `create_auth_user` como anon | **Negado** pós-Onda 1 |
| T-11 | Webhook Cakto/Stripe teste | billing via service_role |
| T-12 | `npm test` — `services/__tests__/platformAuthorization.test.ts`, `claimAcademyService.test.ts`, `joinCode` / billing suites relevantes | Verde |

---

## 13. Pendências e limitações

1. Nenhum SQL foi executado no Hosted nesta fase.
2. Estado real de migrations **022–051** no Hosted permanece **não comprovado** por paste completo.
3. Bloqueio de aluno e criação local de aluno/treinador **não** fazem parte do modelo Auth cloud — risco de falsa sensação de segurança na UI admin.
4. Ausência de chamada no frontend **não** prova que função SQL está sem uso (PostgREST, scripts, BI).
5. Plano acima **não** constitui aprovação de mudança; exige GO explícito + backup.

---

## 14. Critério de conclusão (reafirmação)

**Resultado:** **APROVADO COM RESSALVAS** — dependências e fluxos mapeados para planejar correção; lacunas Hosted listadas na §2 e §13 devem ser fechadas antes da Onda 2 em produção.

---

## 15. Registro de entrega (FASE A42)

| Item | Valor |
|------|--------|
| **Arquivos criados** | `docs/audits/FASE_A42_AUDITORIA_DEPENDENCIAS_CADASTRO.md` |
| **Arquivos funcionais modificados** | **Nenhum** |
| **Consultas Hosted executadas** | **Nenhuma** |
| **Alterações no Hosted** | **Nenhuma** |
| **Deploys / commits / pushes** | **Nenhum** |
| **Implementação da correção** | **Não iniciada** |