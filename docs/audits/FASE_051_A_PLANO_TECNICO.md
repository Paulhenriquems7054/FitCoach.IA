# FASE 051-A — Planejamento técnico de correções e consolidação (pós-auditoria 050)

**Projeto:** FitCoach.IA  
**Modalidade:** READ-ONLY — planejamento para futura **051-B**  
**Referências:** Fases 048–049, `docs/audits/FASE_050_AUDITORIA_POS_049.md`  
**Data:** 2025-12-05  

---

## 1. Resumo executivo

A integração **049-E** estabeleceu um eixo válido de **navegação** (`AuthorizationProvider` → `PermissionGuard` → `routeConfig` → `deriveSidebarNav` / `homeResolver`), com **75/75** testes das suítes 049 aprovados. A Fase **050** confirmou que **caminhos paralelos** de autorização persistem e que **segurança efetiva de operações** continua dependente do **Supabase Hosted** (não auditado nesta sessão).

Este plano propõe uma **sequência de fases pequenas (051-B.1 … 051-B.n)** para:

1. Consolidar **contexto de UI** no snapshot sem big-bang.  
2. Migrar **gates internos** de páginas admin para flags do snapshot (mantendo backend como autoridade).  
3. Corrigir **rotas/aliases** e o **teste promocional** (regressão 049-E comprovada).  
4. Diagnosticar **falhas `React.act`** sem presumir origem sem Git.  
5. Planejar **remoção promocional no Hosted** em fase SQL separada (sem tocar comercial legítimo nem código de vínculo academia).

**Não autoriza implementação.** Aguardar aprovação humana para **051-B**.

---

## 2. Estado inicial do repositório

| Verificação | Resultado |
|-------------|-----------|
| Pasta `.git` | **Existe** em `d:\FitCoach.IA-main\.git` |
| CLI `git` no PATH | **Indisponível** (`where.exe git` sem resultado) |
| `git status` / diff / log | **Não executável** nesta auditoria |
| Alterações locais não commitadas | **Não comprovável** sem CLI |
| Arquivos modificados nas fases 049-E / 050 | Evidência indireta: código atual contém `AppAuthenticatedPages`, `AuthorizationProvider`, relatório 050; **não há snapshot Git** |

**Limitação registrada:** classificações “pré-existente” de testes UI **não podem ser comprovadas por blame**; ver §9.

**Testes executados nesta 051-A (somente leitura):**

```text
npm test → Test Suites: 6 failed, 33 passed, 39 total
         → Tests: 20 failed, 203 passed, 223 total
```

(Alinhado ao relatório 050.)

---

## 3. Revisão dos achados da Fase 050

| ID F050 | Descrição | Arquivos | Evidência atual (reconferida) | Válido? | Parcialmente resolvido? | Impacto funcional | Impacto segurança | Dependências | Recomendação 051-B |
|---------|-----------|----------|-------------------------------|---------|-------------------------|-------------------|-------------------|--------------|-------------------|
| F050-01 | RPC autorização duplicada | `authorizationService.ts`, `platformAuthorizationService.ts`, `usePlatformAuthorization.ts`, `AuthorizationContext.tsx` | Dois caches + dois `refresh*` na mesma RPC `get_platform_authorization_context` (grep consumidores) | **Sim** | Não | Loading duplo, possível divergência de cache | Baixo direto; médio operacional | Nenhuma Hosted para leitura | Adaptador único / invalidação conjunta (051-B.2) |
| F050-02 | `usePermissions` + IndexedDB em admin | `usePermissions.ts`, `permissionsService.ts` L76-144, `AdminDashboardPage.tsx` L646 | Gate `canViewAllData` / `canManageGymSettings` após guard de rota | **Sim** | Não | UI/gate pode divergir do menu | **Médio** (falsa sensação de acesso; rota já guardada) | DEC-049-06; Hosted staff ACL futuro | Migrar gate para `snapshot.normalized` (051-B.3) |
| F050-03 | `/welcome-survey` fora do guard | `App.tsx` L632-642, `routeConfig.ts` L35 | Render direto sem `PermissionGuard`; policy `authenticated_supabase` na matriz | **Sim** | Não | Aluno/admin acessam enquete sem checagem snapshot | Médio (dados enquete; heurística `gymRole` na página) | Fluxo onboarding | Policy + guard ou rota dedicada (051-B.5) |
| F050-04 | Regressão `promotionalRemoved` | `promotionalRemoved.test.ts` L28-32, `AppAuthenticatedPages.tsx` L103-105 | Teste exige `case '/activation'` em `App.tsx`; rota está em `AppAuthenticatedPages` | **Sim** | Não | CI falha | Nenhum (intenção promo preservada) | 049-E | Atualizar asserção (051-B.6) |
| F050-05 | Órfãs B2B / Finance | `pages/B2BPage.tsx`, `GymFinanceDashboardPage.tsx` | Sem import em `App` / `AppAuthenticatedPages` | **Sim** | Não | Inacessíveis | Baixo até wired | DEC-049-07 | Manter órfãs; decisão produto (051-B.8) |
| F050-06 | `#/profile` no Header | `Header.tsx` L108, `routeConfig` só `/perfil` | Link quebrado → `unknown_route` no guard | **Sim** | Não | UX | Baixo | — | Alias `/profile` ou corrigir link (051-B.5) |
| F050-07 | Hats aluno/personal via perfil sem links 017 | `roleDefinitions.ts` L104-111 | `deriveAvailableHats` adiciona `student_*` / `personal` do perfil | **Sim** | Não | Hat/contexto incorreto com RPC OK | Baixo–médio navegação | DEC-049-03/10 | Endurecer após Hosted 025+ (051-B.9) |
| F050-08 | Trial em `App.tsx` paralelo à matriz | `App.tsx` L695-773, L359-409 | `allowedRoutes` inclui `/admin-dashboard` por `accountType` | **Sim** | Não | Redirect comercial ≠ auth | Baixo se guard segura rota | Comercial | Integrar com `evaluateRouteAccess` (051-B.5) |
| F050-09 | `ProtectedRoute` morto | `components/ProtectedRoute.tsx` | Não referenciado no `App.tsx` | **Sim** | Não | Nenhum | Nenhum | — | Depreciar doc + remover em fase tardia |
| F050-10 | Provisionamento / billing Hosted | `platformProvisionService.ts`, migrations | RPC existe no código local | **Não comprovado** no Hosted | Não | N/A | **Potencial P0** | Staging | Checklist §12 (051-B.10) |
| F050-11 | 19× `React.act` | `components/ui/*.test.tsx`, `setupTests.ts` L1 | React `^19.2.0`, RTL `^16.3.0`, setup só `jest-dom` | **Sim** (falhas reproduzidas) | Não | CI ruidoso | Nenhum runtime | — | Diagnóstico §9 (051-B.7) |
| F050-12 | `usageLimitService` fail-open | `usageLimitService.ts` | Comentários fail-open em erro | **Sim** (doc AGENTS.md) | Não | IA sem RPC | Médio | DEC-049-03 | Fase própria pós-consolidação nav |

---

## 4. Arquitetura atual de autorização

### 4.1 Eixo central (navegação — **A**)

```
index.tsx (AuthorizationProvider)
  → useAuthorizationSnapshot → refreshAuthorizationSnapshot
  → AuthorizationContext
  → PermissionGuard / deriveSidebarNav / homeResolver / HatContextSwitcher
```

**Autoridade para abrir rota:** `evaluateRouteAccess` + `snapshot.normalized` + RPC ok + hat.

### 4.2 Eixo legado (paralelo)

```
usePlatformAuthorization → refreshPlatformAuthorization (mesma RPC)
  → useAuthorizationFlags
  → usePermissions (+ permissionsService IndexedDB)
  → gates em AdminDashboardPage, StudentManagementPage, etc.
```

### 4.3 Separação conceitual (obrigatória na 051-B)

| Conceito | O que é | Fonte alvo | Não confundir com |
|--------|---------|------------|-------------------|
| **A. Navegação** | Ver rota/menu/home | `routeConfig` + snapshot | Plano comercial |
| **B. Operações backend** | RPC mutate, webhooks | Postgres RLS + RPC SECURITY DEFINER | Guard React |
| **C. Tenant ativo** | Qual academia/personal | `ActiveCompanyContext` + `activeCompanyId` no snapshot | Hat |
| **D. Preferência UX** | Hat memorizado, tema | `userContextService` localStorage | Privilégio |

**Proposta de arquitetura alvo (051-B+):**

- **Servidor:** autoridade final (inalterada neste plano).  
- **Snapshot:** única fonte de **flags normalizadas** e **hats disponíveis** para UI e navegação.  
- **Adaptadores:** `useAuthorizationFlags` e `usePlatformAuthorization` leem snapshot (INTEGRAR), não segunda RPC.  
- **`usePermissions`:** defaults derivados do snapshot + membership; IndexedDB só **rótulos UX** trainer/recepção até ACL Hosted (DEC-049-06).  
- **Troca de hat:** só `availableHats`; reload RPC obrigatório (já implementado).  
- **Falha RPC:** fail-closed rotas sensíveis; aluno limited (DEC-049-03) — já no código; validar E2E.

---

## 5. Matriz de mecanismos (consolidação)

| Mecanismo | Responsabilidade | Fonte de dados | Validação servidor | Dependentes (amostra) | Destino |
|-----------|------------------|----------------|--------------------|------------------------|---------|
| `authorizationService` | Snapshot, hats, flags, links 025 | RPC + parsers 017/025 | Sim | `AuthorizationContext`, testes | **MANTER** (fonte) |
| `AuthorizationContext` | Provider React, `switchHat` | `authorizationService` | Via reload RPC | Guards, Sidebar, App | **MANTER** |
| `useAuthorizationSnapshot` | Hook interno provider | Idem | Sim | `AuthorizationContext` | **MANTER** |
| `permissionDefinitions` | Flags por hat | Snapshot inputs | Sim | Snapshot | **MANTER** |
| `platformRpcContracts` | Parse 017 vs 025 | RPC JSON | Sim | `authorizationService` | **MANTER** |
| `hatPrecedence` / `roleDefinitions` | Hats + empresa ativa | RPC + perfil (limitado) | Parcial | Snapshot | **MANTER** + endurecer perfil (051-B.9) |
| `userContextService` | Hat/empresa em storage | localStorage/sessionStorage | Revalidação RPC | Snapshot | **MANTER** (UX) |
| `routeConfig` + `evaluateRouteAccess` | Matriz rotas | Snapshot | Indireta | Guards, menu | **MANTER** |
| `homeResolver` | Home inicial | Snapshot | Indireta | `useHomeNavigation` | **MANTER** |
| `deriveSidebarNav` | Menu | Matriz + snapshot | Indireta | Sidebar | **MANTER** |
| Guards (`PermissionGuard`) | Bloqueio rota | `evaluateRouteAccess` | Indireta | `AppAuthenticatedPages` | **MANTER** |
| `usePlatformAuthorization` | Contexto plataforma legado | **RPC duplicada** | Sim | `usePermissions`, premium, AI gate | **INTEGRAR** → snapshot |
| `useAuthorizationFlags` | Flags admin UI legado | Deriva de legado | Parcial | Várias `pages/*` | **ADAPTADOR** sobre `useAuthorization` |
| `usePermissions` | Permissões staff UI | RPC + **IndexedDB** + `user.gymRole` | Parcial | Admin, trainer, permissions | **INTEGRAR** flags; IndexedDB **UX only** |
| `permissionsService` | Persistência local staff | IndexedDB `gym_role_permissions` | **Não** | `PermissionsManagementPage` | **REESCREVER FASE PRÓPRIA** (Hosted ACL) |
| `ActiveCompanyContext` | Empresa ativa consumo | `get_user_company_links` | Sim (links) | Header selector, limites | **MANTER**; sync com snapshot `activeCompanyId` |
| `platformAuthorizationService` | RPC cache legado | RPC | Sim | Hooks legados | **DEPRECIAR** após adaptadores |
| Gates páginas admin | Segunda linha defesa | Misto | Inconsistente | Ver §7 | **INTEGRAR** snapshot |
| `ProtectedRoute` | Guard antigo | `usePermissions` | Não usado | — | **DEPRECIAR** |
| `getAccountType` | Comercial/UX | Perfil local | Não | App trial, Home, Layout | **MANTER** (não auth rota) |

---

## 6. Páginas administrativas e sensíveis

*Nota:* Não existe `ProfessionalPage`; canônico `ProfessionalDashboardPage.tsx`.*

| Página | Guard central | Gate interno | Fonte permissões | IndexedDB/LS | Ops sensíveis | Backend | Divergência menu/rota/op | RPC 017/025 | Risco | Ação planejada |
|--------|---------------|--------------|------------------|--------------|---------------|---------|---------------------------|-------------|-------|----------------|
| `AdminDashboardPage` | `platform_technical` + flags | Sim L646 `usePermissions` | `useAuthorizationFlags` + IndexedDB | Via permissions | Links gestão, dados agregados | Parcial UI | Possível | Ambos | P1 | Gate só `snapshot.normalized` |
| `GymAdminPage` | `gym_admin` | **Não** | Nenhum | `gymConfigService` local | Branding/QR local | **Não** server | Rota ok, dados locais | 017 gym_role | P1 produto (DEC-049-05) | Guard ok; server rewrite fase SQL |
| `PlatformProvisionCompanyPage` | `platform_master` | `useAuthorizationFlags` L47-51 | Legado RPC | Não | `provision_company_*` RPC | **Sim** (se Hosted) | Dupla checagem | 017+ | P1 Hosted | Alinhar gate ao snapshot |
| `PermissionsManagementPage` | `gym_admin` | Sim L205 | `permissionsService` grava IndexedDB | **Sim** | Altera permissões **locais** | **Não** | Menu vs operação real | 025 staff | P2 | UX-only + aviso; ACL futuro |
| `StudentManagementPage` | `gym_staff` | Sim L900 | `usePermissions` + flags | Parcial | CRUD alunos services | RPC/RLS esperado | Sim | 025 | P1 | Gate snapshot + validar RPCs |
| `TrainerWorkoutPage` | `trainer_tools` | Sim L173 | `usePermissions` | Parcial | Planos treino | Gemini + limites | Sim | Ambos | P2 | Flags snapshot |
| `ProfessionalDashboardPage` | `personal_area` | Não (só Dashboard) | — | — | Baixo | — | Baixo | Perfil | P3 | Opcional banner |
| `StudentAiPlansPage` | `student_area` | Não explícito | `aiAccessService` | — | Comercial IA | trial/billing | Baixo | B2C/B2B2C | P2 | Manter; alinhar IA fail-closed |
| `GymFinanceDashboardPage` | **Nenhuma** (órfã) | `usePermissions` | Legado | Não | Financeiro | Desconhecido | N/A | — | P2 | Não integrar até decisão 049-07 |
| `B2BPage` | **Nenhuma** (órfã) | Não | — | — | Comercial | — | N/A | — | P3 | Manter órfã |
| `AcademyJoinPage` | `authenticated_supabase` | Lógica join | `joinCodeService` RPC | — | **redeem_company_join_code** | **Sim** | Código vínculo ≠ cupom | 025 | P2 | Preservar; documentar |

---

## 7. Matriz de rotas e navegação

### 7.1 Rotas com tratamento especial no `App.tsx` (fora `PermissionGuard`)

| Rota | Matriz `routeConfig` | Render atual | Policy recomendada (planejamento) | Ação 051-B |
|------|---------------------|--------------|-----------------------------------|------------|
| `/landing` | `public` | App direto | `public` | MANTER fora Layout ou registrar fluxo |
| `/presentation` | `public` | App direto | `public` | MANTER |
| `/login` | `public` | App direto | `public` | MANTER |
| `/onboarding` | `public` | App direto | `public` | MANTER |
| `/premium` | `public` | App + Layout | `public` | MANTER; opcional guard público |
| `/welcome-survey` | `authenticated_supabase` | App **sem** guard | **Autenticado + hat aluno** ou fluxo dedicado | **Corrigir** — ver §7.2 |
| Legacy nutrition | Não na matriz | Redirect `App` → wellness | N/A | Registrar alias ou manter redirect |
| Demais autenticadas | Sim | `AppAuthenticatedPages` + guard | Conforme matriz | MANTER |

### 7.2 Rotas-chave (confronto)

| Rota | Policy | Guard | Perfil esperado | Resultado atual | Evidência | Destino planejado |
|------|--------|-------|-----------------|-----------------|-----------|-------------------|
| `/` | `authenticated_supabase` | Sim | Supabase+RPC | Home + homeResolver | `routeConfig` L16 | MANTER |
| `/home` | idem | Sim | idem | idem | L17 | MANTER |
| `/login` | `public` | Não (App) | Todos | Login | L13 | MANTER |
| `/admin-dashboard` | `platform_technical` | Sim | Flags sensíveis | Guard + gate página | L51-57 | Consolidar gate |
| `/gym-admin` | `gym_admin` | Sim | `canManageGym` | Guard; dados locais na página | L48 | MANTER guard |
| `/professional` | `personal_area` | Sim | `personal` hat | Guard | L39 | MANTER |
| `/trainer-workout` | `trainer_tools` | Sim | Trainer/personal | Guard + gate página | L40 | Consolidar gate |
| `/student-management` | `gym_staff` | Sim | Staff | Guard + gate | L42 | Consolidar |
| `/student-ai-plans` | `student_area` | Sim | Aluno | Guard | L38 | MANTER |
| `/platform-provision-company` | `platform_master` | Sim | Super Admin | Guard + gate página | L60-65 | Alinhar gate |
| `/painel-master` | `platform_master` | Sim | idem | Alias + guard | L67-72 | MANTER |
| `/create-default-users` | `demo_seed_only` | Sim | Técnico + env | Guard | L75 | MANTER |
| `/activation` | `authenticated_supabase` | Sim | Logado | `AcademyJoinPage` via `AppAuthenticatedPages` L103-105 | Não cupom | MANTER |
| `/profile` | **Ausente** | N/A | — | **unknown** se usado | `Header` L108 | Alias → `/perfil` |

### 7.3 `welcome-survey` (investigação)

| Pergunta | Evidência |
|----------|-----------|
| Pública ou autenticada? | Matriz: `authenticated_supabase`. App: render **sem** exigir `PermissionGuard`; fluxo `App` redireciona alunos logados (L787-866). |
| Manipula dados? | `WelcomeSurvey` / `WelcomeSurveyPage` — respostas em storage local (fluxo legado). |
| Dados privados? | Perfil aluno; não expõe admin. |
| Entrada | Pós-login aluno academia (`tenantRole` + `academyId` heurística no App). |
| Gate na página | `WelcomeSurveyPage.tsx` L12-17: redireciona se **não** `gymRole`/`tenantRole` student — **heurística perfil**, não snapshot. |
| Recomendação | Policy dedicada `student_onboarding` ou manter `authenticated_supabase` mas **render via** `AppAuthenticatedPages` + flag `canAccessStudentArea`; fail-closed se RPC down. |

### 7.4 Órfãs

| Página | Referências código | Links UI | Recomendação |
|--------|-------------------|----------|--------------|
| `B2BPage` | Só docs + arquivo | Nenhum router | **Manter órfã** até decisão comercial (DEC-049-07) |
| `GymFinanceDashboardPage` | Docs + arquivo | Nenhum | **Manter órfã**; reintegrar só com policy finance definida |

### 7.5 `homeResolver` × matriz

Destinos `HOME_RESOLVER_PATHS` — testados em `authIntegration049E.test.ts` contra `findRouteDefinition`. **Continua válido.**

---

## 8. Hats e perfis (planejamento de validação 051-B)

| # | Cenário | Código / teste | Gap planejado |
|---|---------|----------------|---------------|
| 1 | Super Admin + Developer, default Master | `hatPrecedence`, `homeResolver.test.ts` | E2E troca UI |
| 2 | Developer sem Super Admin | `permissionDefinitions`, matriz | E2E |
| 3 | Super Admin sem Developer | idem | Hosted roles |
| 4 | Técnico sem master | idem | E2E |
| 5 | Admin academia | `canManageGym`, gym_admin hat | 017 vs membership 025 |
| 6 | Personal | `personal_area` | Perfil vs RPC |
| 7 | Professor | `gym_trainer`, trainer_tools | `usePermissions` local |
| 8 | Recepção | `gym_receptionist`, gym_staff | idem |
| 9 | Aluno academia | student hats | Perfil sem links |
| 10 | Aluno B2C | DEC-049-02 | Confirmar sem admin redirect (removido 049-E) |
| 11 | Múltiplos vínculos | `resolveActiveCompanyForHat`, `ActiveCompanyContext` | E2E empresa ativa |
| 12 | `local_demo` | `classifySessionTrust` | Manual dev123 |
| 13 | RPC down | `evaluateRouteAccess`, DEC-049-03 | E2E rede |
| 14 | Hat LS inválida | `hatInvalid` | E2E |

**Não presumir:** suporte 025 em Hosted até checklist §12.

---

## 9. Diagnóstico das 20 falhas de teste

### 9.1 Resumo

| Grupo | Quantidade | Suítes |
|-------|------------|--------|
| Promocional | **1** | `promotionalRemoved.test.ts` |
| `React.act` | **19** | Alert (3), Card (3), Button×2 (10), Toast (3) |
| **Total** | **20** | 6 failed suites |

*(Contagem bate com `npm test` 051-A.)*

### 9.2 Falha promocional — investigação

| Aspecto | Evidência |
|---------|-----------|
| Intenção do teste (FASE 042) | Arquivos promo removidos; Login sem RPC cupom; `/activation` → academia não `ActivationScreen` |
| Estado `/activation` | `AppAuthenticatedPages.tsx` L103-105 → `AcademyJoinPage` (**vínculo academia**) |
| `App.tsx` | **Sem** `case '/activation'` (causa da falha) |
| Cupons no TS app | **Nenhuma** referência runtime além do próprio teste (grep) |
| Classificação | **C. Regressão de organização de rotas (049-E)** + **A. Teste desatualizado** (asserção frágil em `App.tsx`) |
| **Não é** | D. Dependência promocional ativa no frontend |

**Recomendação 051-B.6 (preservar intenção):**

- Assertar que **nenhum** arquivo roteador principal importa `ActivationScreen`.  
- Assertar que rota `/activation` resolve para `AcademyJoinPage` em `AppAuthenticatedPages.tsx` (ou via `routeConfig.page`).  
- Manter asserts de arquivos removidos e `LoginPage` sem cupom.  
- **Não** remover asserção de vínculo academia.

### 9.3 Falhas `React.act` — investigação

| Fator | Versão / estado |
|-------|-----------------|
| `react` / `react-dom` | `^19.2.0` (`package.json` L43-44) |
| `jest` | `^29.7.0` |
| `@testing-library/react` | `^16.3.0` |
| `setupTests.ts` | Apenas `import '@testing-library/jest-dom'` — **sem** polyfill `act` |
| Erro | `TypeError: React.act is not a function` em render/cleanup RTL |
| Alterações 049 em setup/UI tests | **Não observadas** nesta revisão (arquivos não listados nas entregas 049) |
| Git blame | **Indisponível** |

**Classificação por teste (19):**

| Classificação | Justificativa |
|---------------|---------------|
| **CAUSA NÃO DETERMINADA (origem temporal)** | Sem Git, não provar pré-existência |
| **FALHA DE AMBIENTE (provável)** | Incompatibilidade conhecida ecossistema React 19 + jest/jsdom + RTL sem `act` import de `react` |

**Plano 051-B.7 (grupos):**

1. **Diagnóstico:** documentar matriz de compatibilidade RTL/React 19/jest-environment-jsdom 30.  
2. **Opções (escolha humana):** (a) import global `act` em `setupTests.ts`; (b) `@testing-library/react` versão compatível documentada; (c) excluir UI tests do gate CI até fix; (d) downgrade React só em testes — **alto risco**, evitar sem aprovação.  
3. **Não** mascarar falhas promocionais com skip global.

**Regressão 049 neste grupo:** **Não comprovada**; **também não refutada** sem histórico Git.

---

## 10. Cupons, descontos e campanhas (plano de remoção segura)

### 10.1 Estado frontend (evidência)

| Grupo | Estado | Ação futura |
|-------|--------|-------------|
| A. Código promo frontend | Serviços removidos; teste guardião | Manter teste atualizado (051-B.6) |
| B. Hooks/serviços | Ausentes em `.ts/.tsx` | Nenhuma |
| C. Rotas | `/activation` = academia | **Preservar** |
| D. Banco/RPC | Migrations cupom no repo (`020a/b`, `021`, docs 041-043) | Fase SQL **051-C** ou posterior |
| E. Edge Functions | **Sem** match `coupon`/`promo` em `supabase/functions` (grep) | Validar Hosted |
| F–H. Stripe/Cakto/webhooks | Fluxo assinatura/recarga | **Não alterar** em 051-B |
| I. Testes | `promotionalRemoved` | Corrigir asserção |
| J. Docs | FASE 041-043 | Atualizar após SQL |
| K. Dados/benefícios existentes | N/A local | Congelar até inventário Hosted |

**Código academia (join):** `joinCodeService` (`preview_company_join_code`, `redeem_company_join_code`) — **preservar**.

**Pré-requisitos remoção SQL promo:** staging, backup, idempotência webhooks, não revogar benefícios pagos legítimos.

---

## 11. Contratos RPC e multi-tenant

### 11.1 `foundation_017`

| Aspecto | Implementação local |
|---------|---------------------|
| Detecção | Sem arrays `company_licenses` / `company_memberships` (`platformRpcContracts.ts` L27-34) |
| Campos | `gym_role`, `tenant_role`, `gym_id`, `academy_id`, flags super/dev |
| Links | **Não** chama `get_user_company_links` (`authorizationService` L217-224) |
| Membership admin | Só via `gym_role === 'admin'` ou super admin |
| Personal/aluno extra | Perfil em `deriveAvailableHats` (risco F050-07) |

### 11.2 `multi_tenant_025`

| Aspecto | Implementação local |
|---------|---------------------|
| Detecção | Presença arrays company (*`platformRpcContracts.ts` L31-32) |
| Links | `getUserCompanyLinks()` após RPC ok |
| Admin academia | Membership + `membershipImpliesSensitiveStaff` |
| Timeout | 10s `AUTHORIZATION_RPC_TIMEOUT_MS` |
| Erro links | `links.ok false` → admin por membership indisponível |

### 11.3 Cenários multi-vínculo (suporte **no código**)

| Cenário | Suportado? | Nota |
|---------|------------|------|
| Aluno + academia + personal (hats) | Parcial | Múltiplos hats; empresa ativa via storage + links |
| Personal tenant próprio | Parcial | Hat `personal`; company opcional |
| Personal em academia | Sim | Múltiplos hats DEC-049-10 |
| Professor/recepção | Sim | Hats staff; permissões locais DEC-049-06 |
| Aluno sem vínculo | Sim | `student_b2c` |
| Aluno B2C legado | Sim | Sem promoção admin |

**Plano compatibilidade (sem misturar contratos):** manter DEC-049-09; feature flag operacional `VITE_AUTH_SCHEMA_MIN` opcional em 051-B.9; **DEPENDE DE VALIDAÇÃO HOSTED** qual contrato está live.

---

## 12. Checklist backend / Hosted (validação manual futura)

| Operação / tema | Validação no código local | Dependência Hosted | Risco se não validado | Evidência necessária |
|-----------------|---------------------------|--------------------|-----------------------|----------------------|
| `get_platform_authorization_context` | Parsers + testes | RPC existe, retorno | Navegação errada | SELECT `pg_proc`; resposta staging |
| `get_user_company_links` | `userCompanyLinksService` | 025 | Admin por membership falha | RPC + RLS |
| `provision_company_for_platform_super_admin` | `platformProvisionService` | Super admin only | **P0** elevação | GRANT + teste negativo |
| `consume_b2c_*` / `academy_consume_usage` | `usageLimitService`, academia | Trigger billing | Abuso IA | RPC negado sem quota |
| `redeem_company_join_code` | `joinCodeService` | Tenant bind | IDOR cross-tenant | Teste outro user |
| `apply_paid_recharge` / webhooks | Edge cakto/stripe | Secrets | Fraude pagamento | Logs idempotência |
| RLS `users` billing columns | Migrations 012/016 | Trigger ativo | Cliente altera plano | UPDATE direto falha |
| `permissionsService` | Só browser | Sem tabela ACL | Staff inconsistente | Inventário schema |
| Cupons DB | SQL legado | Tabelas/RPC | Superfície promo | `information_schema` |

**Critério de aprovação Hosted:** cada item com evidência em staging documentada (screenshot/log/SQL read-only) anexada à futura Fase 051-B.10.

---

## 13. Achados priorizados (051-A)

| ID | P | Tipo | Achado | Fase sugerida |
|----|---|------|--------|---------------|
| 051A-01 | P1 | Confirmado | RPC duplicada snapshot vs `usePlatformAuthorization` | 051-B.2 |
| 051A-02 | P1 | Confirmado | Gates admin usam `usePermissions`/IndexedDB | 051-B.3 |
| 051A-03 | P1 | Potencial | Operações provisionamento sem prova Hosted | 051-B.10 |
| 051A-04 | P2 | Confirmado | `/welcome-survey` bypass guard + heurística perfil | 051-B.5 |
| 051A-05 | P2 | Confirmado | `#/profile` link inválido | 051-B.5 |
| 051A-06 | P2 | Confirmado | Regressão teste `promotionalRemoved` | 051-B.6 |
| 051A-07 | P2 | Não comprovado | 19× React.act (ambiente) | 051-B.7 |
| 051A-08 | P2 | Confirmado | Órfãs B2B/Finance | 051-B.8 |
| 051A-09 | P2 | Confirmado | Trial redirects paralelos em `App.tsx` | 051-B.5 |
| 051A-10 | P2 | Confirmado | `GymAdminPage` dados locais pós-guard | 051-C (SQL) |
| 051A-11 | P3 | Confirmado | `ProtectedRoute` morto | 051-B.11 |
| 051A-12 | P2 | Confirmado | Hats via perfil sem links 017 | 051-B.9 |

---

## 14. Sequência recomendada de implementação

### 051-B.1 — Adaptador `useAuthorizationFlags` → snapshot

- **Objetivo:** Uma interpretação de flags para páginas admin.  
- **Escopo:** `hooks/useAuthorizationFlags.ts` lê `useAuthorization().snapshot`.  
- **Arquivos:** hook, testes serviço.  
- **Fora:** remover `usePlatformAuthorization`.  
- **Testes:** 75 suítes 049 + páginas admin smoke.  
- **Aceite:** Nenhuma página admin sem mudança de comportamento em mocks RPC.

### 051-B.2 — Unificar fetch RPC plataforma

- **Objetivo:** Uma chamada `get_platform_authorization_context` por sessão.  
- **Escopo:** `usePlatformAuthorization` delega ao snapshot ou invalida caches juntos.  
- **Risco:** Regressão premium/AI gates.  
- **Testes:** `platformAuthorization.test.ts` + `authorizationSnapshot.test.ts`.

### 051-B.3 — Migrar gates internos admin

- **Objetivo:** `AdminDashboardPage`, `StudentManagementPage`, `TrainerWorkoutPage`, `PermissionsManagementPage`, `PlatformProvisionCompanyPage` usam `snapshot.normalized`.  
- **Fora:** SQL ACL staff.  
- **Aceite:** Negar UI quando guard nega; alinhar mensagens `RouteAccessFallback`.

### 051-B.4 — `usePermissions` modo UX

- **Objetivo:** Documentar e restringir IndexedDB a toggles visuais; defaults = snapshot membership.  
- **Dependência:** 051-B.2/3.  
- **Aceite:** `PermissionsManagementPage` exibe aviso “não autoritativo”.

### 051-B.5 — Rotas e navegação

- **Objetivo:** `/welcome-survey` sob guard ou policy explícita; alias `/profile`; revisar trial redirects.  
- **Arquivos:** `App.tsx`, `routeConfig.ts`, `Header.tsx`.  
- **Testes:** `routeAccessMatrix` + novo caso welcome-survey.

### 051-B.6 — Teste promocional

- **Objetivo:** Corrigir `promotionalRemoved.test.ts` sem enfraquecer FASE 042.  
- **Aceite:** 4/4 no arquivo; suíte verde.

### 051-B.7 — Diagnóstico React.act

- **Objetivo:** Matriz compatibilidade + fix escolhido (setup ou CI scope).  
- **Fora:** Upgrade major React produção.  
- **Aceite:** Documento de decisão + CI verde ou UI tests quarantined explicitamente.

### 051-B.8 — Órfãs comercial

- **Objetivo:** Decisão documentada B2B/Finance (integrar vs arquivo).  
- **Fora:** implementação sem DEC humana.

### 051-B.9 — Endurecer hats perfil (pós-Hosted)

- **Objetivo:** Reduzir `student_*`/`personal` só de perfil quando contrato 017 ou sem links.  
- **Dependência:** Checklist §12 contrato real.

### 051-B.10 — Execução checklist Hosted (humano)

- **Objetivo:** Preencher evidências staging; **somente SELECT**.  
- **Fora:** migrations.

### 051-C — Remoção promocional SQL + GymAdmin server (futuro)

- **Objetivo:** FASE 041-043; DEC-049-05 server-side gym.  
- **Fora:** 051-B (local apenas).

---

## 15. Critérios de aceitação (próximas fases)

| Fase | Critérios |
|------|-----------|
| 051-B global | 75/75 suítes 049; zero regressão intencional em home/guards; documentação atualizada |
| 051-B.3 | Nenhum gate admin crítico usa só IndexedDB para **negar/permitir rota** |
| 051-B.6 | `promotionalRemoved` verde |
| 051-B.10 | Checklist Hosted ≥80% itens com evidência ou “N/A documentado” |
| Produção “segura” | **Não** declarar sem 051-B.10 + P0 Hosted fechados |

---

## 16. Itens sem comprovação

- Estado Git (CLI ausente).  
- RLS/grants/triggers efetivos no Hosted.  
- Contrato RPC live (017 vs 025).  
- Pré-existência temporal dos 19 testes `React.act`.  
- Comportamento E2E manual hats/trial/welcome-survey.  
- Benefícios cupom históricos no banco (Hosted).

---

## 17. Declaração final obrigatória

| Item | Resposta |
|------|----------|
| 1. Arquivos analisados | Módulos `auth/`, `routes/`, `context/AuthorizationContext.tsx`, `components/guards/`, `components/auth/`, hooks citados, `App.tsx`, `index.tsx`, `Sidebar.tsx`, `Header.tsx`, `services/permissionsService.ts`, `platformAuthorizationService.ts`, páginas §7, testes §9, `supabase/functions` (grep), docs FASE 040-050 |
| 2. Arquivos criados | **Somente** `docs/audits/FASE_051_A_PLANO_TECNICO.md` |
| 3. Arquivos modificados | **Nenhum** (exceto criação do relatório) |
| 4. Alteração de código | **Não** |
| 5. Alteração de testes | **Não** |
| 6. Alteração de migrations | **Não** |
| 7. SQL de escrita | **Não** |
| 8. Hosted | **Não** |
| 9. Deploy / commit / push | **Não** |
| 10. Testes | `npm test`: **203 pass, 20 fail, 223 total** |
| 11. Limitações | Git CLI; Hosted; E2E; blame UI tests |
| 12. Relatório | `docs/audits/FASE_051_A_PLANO_TECNICO.md` |

**A Fase 051-A não autoriza implementação. Interromper e aguardar autorização humana para a Fase 051-B.**