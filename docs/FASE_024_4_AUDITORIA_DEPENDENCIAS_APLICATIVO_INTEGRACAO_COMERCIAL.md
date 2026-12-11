# FASE 024.4 — Auditoria de dependências do aplicativo e integração comercial

**Projeto:** FitCoach.IA  
**Tipo:** Auditoria técnica READ-ONLY (repositório local)  
**Data:** 2026-11-24  
**Continuidade:** FASE 024.1, 024.2, 024.3, C4.1–C4.2  
**Escopo Hosted:** apenas evidências declaradas pelo usuário (§2.2); o agente **não** conectou ao Supabase.

---

## 1. Resumo executivo

O aplicativo mantém **três trilhas paralelas** de vínculo academia–aluno:

1. **`companies` + `company_licenses` + RPC `validate_master_code` / `redeem_master_code`** (migration `011`) — usada em `LoginPage` via `masterCodeService` e provisionada pelo **Cakto** (`cakto-webhook`).
2. **`invites` + `invite_usages`** — validação e resgate **no cliente** (`inviteService`), sem controle transacional de vagas; reforçada pelo webhook Cakto (convite 6 caracteres) e pela UI pós-compra (`ActivationSuccessPage`).
3. **`academy_subscriptions` + `student_academy_links` + RPC 013/014** — consumida por `activationCodeService`, `academyAccessService` e `subscriptionService`; UI principal limitada a `ActivationScreen`.

**Pagamentos academia (B2B):** o fluxo **ativo no código** para criar `companies` é o **Cakto** (`supabase/functions/cakto-webhook/index.ts`). **Stripe** atualiza sobretudo `user_subscriptions` (B2C); **sem** referência direta a `companies` no `stripe-webhook` analisado.

**Conclusão central:** o produto **desejado** (código compartilhado, vagas no servidor, multi-vínculo) está **parcialmente** implementado em RPC 011, mas o app **ainda assume um único tenant** em `users.gym_id` / `users.academy_id`, bloqueia segunda academia em `inviteService`, e usa **convites de uso único** sem consumir `company_licenses`. Divergência **repositório vs Hosted** em ACL de `validate_master_code` (repo: só `authenticated`; Hosted reportado: também `anon`) — **PENDENTE** confirmação de deploy.

**Classificação de prontidão para migração B2B consistente:** **baixa** sem decisão de FSOT, unificação de fluxos de signup e redesign de campos singulares em `users`.

---

## 2. Ambiente e limitações da auditoria

| Item | Situação |
|------|----------|
| Acesso ao repositório | `REPOSITÓRIO — CONFIRMADO` |
| SQL / RPC no Hosted | **Não executado** (`NÃO VERIFICADO` pelo agente) |
| Evidências Hosted (usuário) | Citadas com marcador `HOSTED — CONFIRMADO PELO USUÁRIO` (§1.2 do brief) |
| Migrations aplicadas no Hosted | **NÃO VERIFICADO** (ex.: `schema_migrations` ausente no Hosted, conforme fases anteriores) |
| Testes automatizados executados | **Não executados** (política READ-ONLY / risco de side effects) |
| Secrets | Não solicitados nem exibidos |

---

## 3. Metodologia

1. Busca estruturada (`rg`) por símbolos, tabelas, RPCs e rotas.
2. Leitura pontual de serviços, páginas críticas, Edge Functions e migration `011`.
3. Cruzamento com documentação interna 024.1–024.3 (`DOCUMENTAÇÃO — CONFIRMADO`).
4. Classificação ATIVO / LEGADO / PARCIAL com evidência de arquivo e linhas.
5. Separação explícita repositório vs Hosted.

**Arquivos analisados (amostra representativa):** ~**96** arquivos `.ts`, `.tsx`, `.sql` em `services/`, `pages/`, `supabase/`, `hooks/`, `components/`, testes em `services/__tests__/`.  
**Dependências / arestas mapeadas:** ~**82** (consumidor → estrutura ou RPC).

---

## 4. Inventário de tabelas e serviços (Escopo A)

### 4.1 Matriz principal

| Estrutura | Arquivos consumidores (principais) | Leitura | Escrita | Fluxo | Situação |
|-----------|-----------------------------------|---------|---------|-------|----------|
| `companies` | `companyService.ts` (L122–431), `cakto-webhook/index.ts` (L385–405, L1150+), `academiaLimitsService.ts` (L221), `subscriptionValidationMiddleware.ts` (L31), `ActivationSuccessPage.tsx` (L43–48) | Sim | Sim (cliente + Edge service role) | Contratação Cakto; admin; pós-pagamento | **PARCIALMENTE ATIVO** |
| `company_licenses` | `companyService.ts` (L280–491), RPC `redeem_master_code` em `011` (L147–148), `StudentManagementPage.tsx` (stats via `getCompanyLicenseStats`) | Sim | Sim (cliente `insert/update` + RPC) | Resgate master; gestão manual | **PARCIALMENTE ATIVO** |
| `academy_subscriptions` | Migrations 012b/013; **app TS:** indireto via RPC apenas | RPC | RPC (servidor) | Ativação código academia 013 | **LEGADO / PARALELO** (sem ref. direta `.from` no app) |
| `student_academy_links` | Migrations 013–015; testes confidencialidade | RPC | RPC | Resgate 013 | **LEGADO / PARALELO** |
| `invites` | `inviteService.ts` (L68–227), `cakto-webhook` (L441–452), `ActivationSuccessPage.tsx` (L61–68), `LoginPage.tsx` | Sim | Sim (cliente) | Signup `?invite=`; pós-Cakto | **ATIVO** (domina UX aluno) |
| `invite_usages` | `inviteService.ts` (L256–305) | Sim | Sim (cliente) | Auditoria convite | **PARCIALMENTE ATIVO** |
| `users` (campos tenant) | `inviteService.ts` (L203–206), RPC `redeem_master_code` `011` (L153–162), `supabaseService.ts`, `platformAuthorizationService.ts` (L43–46) | Sim | Sim | Todo vínculo | **ATIVO** |
| `master_code` | `masterCodeService.ts`, `LoginPage.tsx` (L295–309, L691–710), `ActivationSuccessPage.tsx` (L45–57), `companyService.ts`, `cakto-webhook` | Sim / RPC | Edge insert | Signup + provisionamento | **PARCIALMENTE ATIVO** |
| `activation_code` (013) | `activationCodeService.ts` (L41–81), `personalTrainerService.ts` (legado `activation_codes`) | RPC | RPC | `ActivationScreen` | **LEGADO AINDA UTILIZADO** |
| `max_licenses` | `companyService`, `cakto-webhook`, RPC 011, `addCompanyLicense` count | Sim | Sim | Vagas | **ATIVO** |
| `licenses_used` (academy_subscriptions) | Migrations 013; **sem** uso TS direto | RPC | RPC | Modelo 012b | **LEGADO** |
| `get_active_licenses_count` | `011_phase1_gap_closure.sql` (L77, L129); chamado só no SQL | — | — | Vagas companies | **ATIVO** (servidor) |
| `validate_master_code` | `masterCodeService.ts` (L32–34), `LoginPage` (pré e pós signup) | RPC | — | Preview vagas/nome | **ATIVO** |
| `redeem_master_code` | `masterCodeService.ts` (L84–86) | — | RPC | Vínculo transacional | **ATIVO** |
| `preview_academy_activation_code` | `activationCodeService.ts` (L41) | RPC | — | Ativação 013 | **LEGADO AINDA UTILIZADO** |
| `redeem_academy_activation_code` | `activationCodeService.ts` (L76) | — | RPC | Ativação 013 | **LEGADO AINDA UTILIZADO** |

### 4.2 Detalhe por RPC / migration (triggers auxiliares)

| Artefato | Localização | Evidência |
|----------|-------------|-----------|
| `validate_master_code` | `supabase/migrations/011_phase1_gap_closure.sql` L53–98 | `REPOSITÓRIO — CONFIRMADO` |
| `redeem_master_code` | idem L100–169 | Atualiza `gym_id`, `academy_id`, `gym_role`, `tenant_role`, `is_gym_managed`; INSERT `company_licenses` para não-admin |
| `GRANT validate_master_code` | idem L97–98 | Apenas `authenticated` no repo |
| `GRANT redeem_master_code` | idem L168–169 | `authenticated` |
| `preview/redeem_academy_*` | `013_academy_activation_security.sql` (referenciado por testes/serviços) | `REPOSITÓRIO — CONFIRMADO` (não relido integral nesta fase) |
| `get_student_academy_access` | `academyAccessService.ts` L14 | `REPOSITÓRIO — CONFIRMADO` |
| `generate_master_code` | `companyService.ts` L110; `cakto-webhook` L354 | `REPOSITÓRIO — CONFIRMADO` |
| `get_platform_authorization_context` | `platformAuthorizationService.ts` L60 | `REPOSITÓRIO — CONFIRMADO` (migration 021-A citada no código) |

### 4.3 Divergência repositório vs Hosted (ACL master code)

| Função | Repositório (011) | Hosted (usuário, brief 1.2) |
|--------|-------------------|----------------------------|
| `validate_master_code` | `GRANT` → `authenticated` apenas | Executável por `anon` também |
| `get_active_licenses_count` | Definida em migrations companies | `SECURITY INVOKER`, EXEC `anon`/`authenticated`/`service_role` |

**Consequência:** o frontend pode depender de comportamento Hosted **diferente** do versionado localmente. **Classificação:** `PENDENTE` até diff de funções no Hosted.

---

## 5. Fluxo de cadastro e vínculo (Escopo B)

### 5.1 Diagrama conceitual (estado atual no app)

```mermaid
flowchart TD
  A[Landing / Login] --> B{Código na URL?}
  B -->|invite=XXX| C[validateInvite - SELECT invites]
  B -->|campo signup| D[validateMasterCode RPC]
  B -->|campo signup| E[validateCoupon RPC/cliente]
  C --> F[Signup Supabase Auth]
  D --> F
  E --> F
  F --> G{Pós-signup}
  G -->|master válido| H[redeem_master_code RPC]
  G -->|cupom| I[applyCouponToUser]
  G -->|invite| J[acceptInvite UPDATE users + invites]
  H --> K[users singulares + company_licenses]
  J --> L[users singulares SEM company_licenses]
```

### 5.2 Passo a passo com evidências

| # | Etapa | Arquivo / função | Linhas (aprox.) | Tabela/RPC | Evidência |
|---|--------|------------------|-----------------|------------|-----------|
| 1 | Cadastro auth | `pages/LoginPage.tsx` | signup handlers | `auth.users` | `REPOSITÓRIO — CONFIRMADO` |
| 2 | Validação pré-signup master | `LoginPage.handleValidateCoupon` | L295–309 | `validate_master_code` | Nome da empresa exposto em toast (L304) |
| 3 | Validação convite URL | `LoginPage` + `validateInvite` | L93+, `inviteService` L90–127 | `invites` SELECT | Cliente |
| 4 | Pós-signup resgate master | `LoginPage` | L691–710 | `redeem_master_code` | Falha não bloqueia cadastro (L704) |
| 5 | Pós-signup convite | `LoginPage` | L782–784 | `acceptInvite` | UPDATE direto `users` |
| 6 | Provisionamento pós-pagamento | `cakto-webhook` | L353–466 | `companies`, `gyms`, `invites` | Loga `master_code` em console (L412) |
| 7 | Tela pós-compra | `ActivationSuccessPage` | L43–73 | SELECT `companies`, `invites` | Exibe `master_code` e convite 6 chars |
| 8 | Ativação legada 013 | `pages/ActivationScreen.tsx` | via `activationCodeService` | RPC 013 | Rota separada |
| 9 | Sessão / perfil | `UserContext`, sync em `supabaseService` | — | `users` | Carrega `gymId`, `gymRole` do perfil |
| 10 | Assinatura academia aluno | `subscriptionService.ts` | L329+ | `get_student_academy_access` | Paralelo ao modelo companies |

### 5.3 Campos singulares em `users` (Escopo B + §6 do relatório)

| Campo | Escritores principais | Leitores principais | Risco multi-vínculo |
|-------|----------------------|---------------------|---------------------|
| `gym_id` | `redeem_master_code` (011 L155), `inviteService` indireto via `academy_id` | `platformAuthorizationService` (RPC), `TrainerWorkoutPage` L138 | **CRÍTICO** — último resgate sobrescreve |
| `academy_id` | `redeem_master_code`, `acceptInvite` L178 | `inviteService` guard L158, `subscriptionService` | **CRÍTICO** — bloqueio segunda academia no invite |
| `academias_id` | `acceptInvite` L181 | Poucas refs TS | **INFERÊNCIA** — não substitui modelo relacional |
| `gym_role` | RPC redeem, convite (indireto `tenant_role`) | `usePermissions.ts` L38–40 | Um papel global |
| `tenant_role` | `acceptInvite`, redeem | `platformAuthorizationService` | Um papel global |
| `is_gym_managed` | RPC redeem L159 | Limites IA (`academiaLimitsService`) | Um flag global |

**Verificação obrigatória — aluno com uma só academia?**

- **`REPOSITÓRIO — CONFIRMADO`:** `inviteService.acceptInvite` rejeita se `users.academy_id` existente ≠ novo (L157–166).
- **`REPOSITÓRIO — CONFIRMADO`:** `redeem_master_code` faz `UPDATE users SET gym_id, academy_id = comp.id` (011 L153–157) — **não** preserva vínculo anterior.
- **`HOSTED — CONFIRMADO PELO USUÁRIO`:** índice `idx_student_academy_one_active` — no máximo um link `active` global por aluno no modelo 013.
- **`INFERÊNCIA`:** `company_licenses` permite `(company_id, user_id)` único — **múltiplas empresas** seriam possíveis no SQL, mas campos singulares em `users` impedem UX coerente.

**Uso de `maybeSingle` / `single`:** `companyService`, `ActivationSuccessPage`, `validateInvite` — pressupõem **0 ou 1** registro por critério (ex.: uma empresa por email na página de sucesso).

---

## 6. Análise multi-tenant e autorização (Escopo C)

### 6.1 Mecanismos no app

| Mecanismo | Arquivo | Comportamento | Backend? |
|-----------|---------|---------------|----------|
| `ProtectedRoute` | `components/ProtectedRoute.tsx` L17–55 | Checa `usePermissions()` | **Não** — só UI |
| `usePermissions` | `hooks/usePermissions.ts` L28–80 | `gymRole`, `usePlatformAuthorization` | Parcial — admin via RPC plataforma |
| `usePlatformAuthorization` | `hooks/usePlatformAuthorization.ts` | Cache RPC `get_platform_authorization_context` | **Sim** (se RPC deployada) |
| `permissionsService` | `services/permissionsService.ts` | Permissões trainer/receptionist | Config remota |
| Guards em `App.tsx` | trial, login hash | Roteamento | UI |
| Filtro tenant em queries | Espalhado (`gym_id` em alguns serviços) | Inconsistente | RLS **NÃO VERIFICADO** nesta fase no app |

**Nota:** `PlatformProtectedRoute` **não encontrado** no repositório (`SEM REFERÊNCIA ENCONTRADA`).

### 6.2 Matriz de acesso (síntese — autorização **efetiva** mista UI + RPC + RLS)

| Perfil | Recursos acessíveis (app) | Fonte da autorização | Limitações |
|--------|---------------------------|----------------------|------------|
| Super Admin | `AdminDashboard`, permissões, desenvolvedor | RPC plataforma + usernames em policies SQL (Hosted) | UI pode divergir do Postgres |
| Proprietário academia | `StudentManagement`, códigos, financeiro parcial | `gym_role=admin`, `companies.owner_id` / email match no redeem | Sem multi-tenant switcher |
| Administrador academia | Idem admin via redeem | `redeem_master_code` admin branch | |
| Professor / Trainer | Dashboard treinos, alunos limitados | `gymRole===trainer` + `permissionsService` | `TrainerWorkoutPage` usa `gym_id` singular |
| Aluno | Home, IA com limites academia ou B2C | `gymRole===student`, `subscriptionService`, limites RPC | Um `academy_id` |
| Personal trainer | Convite `invited_role=personal` | `acceptInvite` | `personalTrainerService` ainda referencia `activation_codes` legado |

### 6.3 Respostas às verificações específicas

| # | Pergunta | Situação atual | Evidência |
|---|----------|----------------|-----------|
| 1 | Multi-academia sem sobrescrever | **Não** | Campos singulares + invite guard |
| 2 | PT com tenant próprio | **Parcial** | Modelo convite `personal`; sem `company_licenses` |
| 3 | PT dentro de academia | **Sim** (convite) | `inviteService` L197–200 |
| 4 | Aluno academia + PT simultâneo | **Não conclusivo** | Sem modelo relacional explícito no TS |
| 5 | Permissões por vínculo | **Não** | Um `gymRole` global |
| 6 | Histórico treinos por vínculo | **Não verificado** | Treinos usam `gym_id` pontual |
| 7 | Cross-tenant leak | **Risco médio** | `invites`/cupons sem RLS no Hosted; SELECT cliente |
| 8 | Papel admin validado no backend | **Parcial** | Redeem server-side; invite UPDATE cliente |

---

## 7. Integração Cakto (Escopo D)

| Evento comercial | Origem | Arquivo/função | Tabela alterada | Campos afetados | Evidência |
|------------------|--------|----------------|-----------------|-----------------|-----------|
| Compra plano academia | Checkout Cakto | `cakto-webhook/index.ts` ~L350–470 | `companies`, `gyms`, `invites`, pagamentos | `master_code`, `max_licenses`, `status`, `payment_status`, `expires_at` | `REPOSITÓRIO — CONFIRMADO` |
| Geração master | RPC | `generate_master_code` | — | string `ACADEMIA-XXX` | `HOSTED — CONFIRMADO PELO USUÁRIO` (formato) |
| Convite padrão aluno | Edge pós-compra | L434–466 | `invites` | código 6 chars, 1 ano | `REPOSITÓRIO — CONFIRMADO` |
| E-mail confirmação | Edge | L946–1077 | — | URL `/#/login?invite=` + códigos | `REPOSITÓRIO — CONFIRMADO` |
| Renovação / upgrade academia | Edge (handlers adicionais) | L1100+ (empresa manual) | `companies` | `REPOSITÓRIO — CONFIRMADO` (trecho lido parcial) |
| B2C / recargas | Mesmo webhook | vários handlers | `users`, `recharges`, `user_subscriptions` | Via `trusted_billing` | `DOCUMENTAÇÃO — CONFIRMADO` (AGENTS.md) |

**FSOT comercial academia:** campos em **`companies`** (`status`, `payment_status`, `expires_at`, `max_licenses`, `plan_type`, `subscription_id`). **Não** há sync automático visível para `academy_subscriptions` no webhook (`REPOSITÓRIO — CONFIRMADO` grep Edge).

**Inadimplência / bloqueio:** RPC `validate_master_code` filtra `status = 'active'` (011 L70); **`payment_status` / `expires_at` não checados** na RPC versionada — `INFERÊNCIA` de gap comercial.

---

## 8. Integração Stripe (Escopo D)

| Evento | Arquivo | Tabelas | Relação com B2B `companies` |
|--------|---------|---------|----------------------------|
| Checkout sessão | `create-checkout-session`, `stripeCheckoutService.ts` | — | B2C / planos app |
| Webhook | `supabase/functions/stripe-webhook/index.ts` L147–212 | `user_subscriptions` | **Sem** `companies` no trecho analisado |
| UI | `BillingPage`, `PremiumPage`, `PlansPage` | — | B2C |

**Conclusão:** Stripe é **fonte primária B2C**; academias no modelo atual **dependem do Cakto** para `companies`. `REPOSITÓRIO — CONFIRMADO`.

---

## 9. Cupons e convites (Escopo E)

| Estrutura | Páginas | Serviços | Classificação |
|-----------|---------|----------|---------------|
| `coupons` / `user_coupon_links` | `LoginPage`, `LandingPage` | `couponService.ts`, `supabaseService` auth flow | **LEGADO AINDA UTILIZADO** (produto pretende aposentar) |
| `invites` | `LoginPage`, `ActivationSuccessPage` | `inviteService`, `cakto-webhook` | **NECESSÁRIO E ATIVO** (UX atual) |
| `invite_usages` | — | `inviteService` | **PARCIAL** (opcional se tabela ausente) |
| RPC cupom | — | `validate_and_apply_coupon` (migrations; Hosted C4.2) | **LEGADO** |
| `academy_subscriptions` | `ActivationScreen` (indireto) | `activationCodeService` | **CANDIDATO À DESCONTINUAÇÃO** após migração |

**Substituição convite único → código compartilhado:** quebrará fluxos que hoje usam `?invite=` (Login L93+, e-mail Cakto L994) se não houver período de transição. `master_code` já cobre vagas no servidor mas **não** é a mensagem principal pós-compra (convite 6 chars ainda é gerado).

---

## 10. Segurança do código compartilhado (Escopo F)

| Tópico | Achado | Evidência | Classificação |
|--------|--------|-----------|---------------|
| Geração | RPC `generate_master_code` | `companyService` L110 | `REPOSITÓRIO — CONFIRMADO` |
| Entropia | Prefixo + 3 hex (Hosted) | Brief 1.2 | **Risco médio** — enumeração facilitada vs código longo |
| Armazenamento | Coluna `companies.master_code` UNIQUE | migrations companies | `REPOSITÓRIO — CONFIRMADO` |
| Exibição frontend | `ActivationSuccessPage` L57, cópia UI | SELECT autenticado/anônimo conforme RLS | `REPOSITÓRIO — CONFIRMADO` |
| Logs | `cakto-webhook` `console.log` com `master_code` L412 | Edge logs | **Risco médio** |
| Validação antes resgate | `LoginPage` chama `validateMasterCode` antes e depois signup | L295, L691 | `REPOSITÓRIO — CONFIRMADO` |
| Enumeração | `validate_master_code` retorna `name`, `planType`, contagem vagas | 011 L83–92 | **Risco médio** — vazamento comercial |
| Rate limit | Não encontrado no TS/SQL 011 | — | **AUSENTE** `REPOSITÓRIO — CONFIRMADO` |
| Brute force | Convite 6 chars + master previsível | `inviteService` L64; Hosted formato master | **Risco alto** convites |
| Auth no redeem | `redeem_master_code` exige `auth.uid()` | 011 L115–117 | `REPOSITÓRIO — CONFIRMADO` |
| ACL validate | Repo: authenticated; Hosted: anon | Divergência §4.3 | **CRÍTICO** se anon em produção |

**Proposta conceitual futura (não implementada):** código alta entropia, rotação, throttle por IP/user, preview mínimo (boolean), resgate idempotente com lock, checagem `payment_status`/`expires_at`, sem retornar PII da empresa em erros.

---

## 11. Testes existentes e lacunas (Escopo G)

| Arquivo de teste | Cobertura | Lacuna |
|------------------|-----------|--------|
| `phase1GapClosure.test.ts` | RPC 011 / billing trusted | Não cobre ACL Hosted |
| `activationCodeService.test.ts` | RPC 013 redeem/preview | UI `ActivationScreen` não E2E |
| `academyAccessConfidentiality.test.ts` | Sem `activation_code` no payload | Não valida `companies` path |
| `subscriptionService.academyAccess.test.ts` | Mock `fetchStudentAcademyAccess` | Não integra `masterCodeService` |
| `platformAuthorization.test.ts` | RPC plataforma | Migration 021 deploy |
| `couponArchitecture.test.ts` | Cupons | Legado |
| `caktoWebhookSecret.test.ts` | Segredo webhook | Não testa insert `companies` |
| `billingSecurity.test.ts` | Colunas protegidas | — |
| `createDefaultUsers.test.ts` | Seeds | — |

**Cenários críticos ausentes:** concorrência em `redeem_master_code`, multi-academia, substituição invite→master, rate limit brute force, consistência `company_licenses` vs `inviteService` sem licença.

**Testes não executados nesta fase** por política do brief.

---

## 12. Matriz de compatibilidade futura (Escopo H)

| Requisito futuro | Situação atual | Dependências afetadas | Complexidade | Risco |
|------------------|----------------|----------------------|--------------|-------|
| Aluno em múltiplas academias | Campos singulares; guards invite; índice 013 | `users`, `inviteService`, RPC 011, UI tenant | **MUITO ALTA** | **CRÍTICO** |
| PT com tenant próprio | Convite `personal`; legado `activation_codes` | `inviteService`, `personalTrainerService` | **ALTA** | **ALTO** |
| PT em academia | Suportado via convite | `tenant_role` | **MÉDIA** | **MÉDIO** |
| Aluno academia + PT | Sem modelo dual explícito | Todos vínculos | **MUITO ALTA** | **ALTO** |
| Código compartilhado por academia | RPC + coluna existem; UX mista | `LoginPage`, Cakto e-mail, `ActivationSuccessPage` | **MÉDIA** | **MÉDIO** |
| Código rotativo/revogável | Sem rotação no app | `companies`, RPC | **ALTA** | **ALTO** |
| Controle vagas por assinatura | RPC 011 + `company_licenses`; invite ignora | `inviteService`, `addCompanyLicense` duplicado | **MÉDIA** | **CRÍTICO** (bypass convite) |
| Bloqueio inadimplência | Parcial `status`; não `payment_status` na RPC | `companies`, webhooks | **MÉDIA** | **ALTO** |
| Renovação assinatura | Cakto atualiza `expires_at` (Edge); Stripe B2C | Webhooks | **MÉDIA** | **MÉDIO** |
| Histórico treinos por vínculo | `gym_id` singular em gravações | Treinos, IndexedDB | **ALTA** | **MÉDIO** |
| Permissões por relacionamento | Um `gymRole` | `usePermissions`, RPC plataforma | **MUITO ALTA** | **ALTO** |

---

## 13. Matriz de impacto e ações futuras (Escopo I)

| Componente | Situação atual | Ação futura sugerida | Dependências | Pré-requisitos |
|------------|----------------|---------------------|--------------|----------------|
| `companies` | FSOT candidata; alimentada Cakto | **ADAPTAR** como FSOT comercial | Webhooks, RPC preview/redeem | Decisão FSOT aprovada |
| `company_licenses` | RPC + cliente `addCompanyLicense` | **ADAPTAR** — só via RPC | Trigger billing, RLS | Unificar com invite |
| `academy_subscriptions` | Paralelo 013; vazio Hosted | **DESCONTINUAR APÓS MIGRAÇÃO** | Migrations 013–015 | Migração dados |
| `student_academy_links` | RPC 013 | **DESCONTINUAR APÓS MIGRAÇÃO** | idem | idem |
| `invites` | UX dominante | **SUBSTITUIR** gradualmente por master/join | Login, Cakto e-mail | Código compartilhado UX |
| `coupons` | Signup legado | **DESCONTINUAR APÓS MIGRAÇÃO** | C4.2 cupons | Produto |
| `user_coupon_links` | Triggers Hosted | **DESCONTINUAR APÓS MIGRAÇÃO** | SQL C4.2 | idem |
| `master_code` | Funcional; naming confuso | **ADAPTAR** (join_code / rotação) | RPC, docs | Spec 024.3 |
| `gym_id` / `academy_id` | Singulares | **SUBSTITUIR** por membership table + contexto ativo | Toda app | Fase autorização |
| Cakto | Cria companies + invites | **ADAPTAR** mensagens só join code | Edge | Comunicação |
| Stripe | B2C | **MANTER**; avaliar B2B depois | — | — |

---

## 14. Plano conceitual de transição (ordem segura)

1. **Fundação autorização** — RPC única de contexto com lista de memberships; fail-closed; remover dependência de UPDATE cliente em `users` billing/tenant.
2. **FSOT comercial** — decidir `companies` vs `academy_subscriptions`; documentar sync `payment_status`/`expires_at`.
3. **Modelo vínculos múltiplos** — tabela membership (academia/aluno/PT); deprecar campos singulares gradualmente.
4. **RPC preview/resgate** — unificar `redeem_master_code` + vagas + idempotência; rate limit; checagem comercial completa.
5. **Migração dependências** — desligar `acceptInvite` para alunos; redirecionar Cakto para master apenas.
6. **Cakto/Stripe** — garantir `max_licenses` sempre do catálogo; upgrade/downgrade auditável.
7. **Frontend** — tenant switcher, remover SELECT direto `invites`/`companies.master_code` onde inseguro.
8. **Testes** concorrência e segurança.
9. **Rollback** — feature flags por fluxo (invite vs master).
10. **Descontinuação** — `invites` aluno, 013, cupons.

**Não iniciar FASE 024.5** sem aprovação explícita.

---

## 15. Riscos críticos

1. **Bypass de vagas** via `acceptInvite` sem `company_licenses` (`REPOSITÓRIO — CONFIRMADO` `inviteService` L177–206).
2. **UPDATE `users` no cliente** pode falhar ou ser bloqueado por trigger `protect_users_billing_columns` — convite depende disso (`INFERÊNCIA` + testes billing).
3. **`validate_master_code` para `anon`** no Hosted permite enumeração sem conta (`HOSTED — CONFIRMADO PELO USUÁRIO`).
4. **Dupla FSOT de vagas** (`get_active_licenses_count` vs `academy_subscriptions.licenses_used`) (`DOCUMENTAÇÃO — CONFIRMADO` 024.2).
5. **Exposição `master_code`** em página pós-compra, logs Edge, toast com nome academia (`REPOSITÓRIO — CONFIRMADO`).
6. **RLS desabilitada** em `invites`/cupons no Hosted (`HOSTED — CONFIRMADO PELO USUÁRIO`).
7. **Divergência deploy** migrations 011 vs ACL real no Hosted (`PENDENTE`).

---

## 16. Decisões que precisam de aprovação

1. Confirmar **FSOT B2B** = `companies` + `company_licenses` (candidata 024.2) vs manter 013 em paralelo.
2. Aprovar **aposentadoria** de convites 6 caracteres e cupons no signup.
3. Definir se **`master_code`** será renomeado/rotacionado (`join_code`) e política de entropia.
4. Aprovar redesign **multi-tenant** (tabela membership vs campos singulares).
5. Confirmar **Stripe** futuro para academias ou Cakto exclusivo.
6. Aprovar endurecimento ACL: **revogar `anon` em `validate_master_code`** se existir no Hosted.
7. Prioridade de migration **021-A** `get_platform_authorization_context` em produção.

---

## 17. Conclusão técnica

O repositório contém **peças suficientes** para um modelo B2B com código compartilhado e vagas server-side (`011`, `company_licenses`, webhook Cakto), mas o **fluxo de produto ainda prioriza convites de uso único e campos singulares em `users`**, com **trilha legada 013** ainda acoplada a assinatura e testes. A integração comercial academia está **concentrada no Cakto**; Stripe não alimenta `companies`. Multi-vínculo e PT independente exigem **redesign estrutural**, não ajustes pontuais.

Evidências Hosted indicam estrutura B2B **presente porém vazia de consumo** (sem licenças/links), o que **não prova** qual fluxo os primeiros clientes usarão sem métricas de produção — classificação **NÃO CONCLUSIVO** para adoção real.

**Pendências que impedem implementação imediata (024.5):** decisão FSOT; plano de transição invite→master; diff funções SQL Hosted vs repo; política multi-academia; testes de concorrência; fechamento Apêndice A (024.3) pelo usuário se necessário.

---

## Apêndice — Referências de arquivo (amostra)

```27:66:services/masterCodeService.ts
export async function validateMasterCode(
    masterCode: string
): Promise<MasterCodeValidationResult> {
    // ... RPC validate_master_code
}
```

```153:162:supabase/migrations/011_phase1_gap_closure.sql
    UPDATE users
    SET
        gym_id = comp.id::text,
        academy_id = comp.id::text,
        gym_role = v_gym_role,
        tenant_role = CASE WHEN v_gym_role = 'admin' THEN 'admin_academy' ELSE 'student' END,
        is_gym_managed = true,
```

```157:166:services/inviteService.ts
  if (existingUser?.academy_id && existingUser.academy_id !== academyId) {
    throw new Error(
      'Você já está vinculado a outra academia. ' +
```

```43:57:pages/ActivationSuccessPage.tsx
      const { data: company, error: companyError } = await supabase
        .from('companies')
        .select('id, master_code, name, email')
        // ...
      setMasterCode(company.master_code);
```

---

*Fim do relatório FASE 024.4 — somente diagnóstico; aguarda autorização para fases subsequentes.*