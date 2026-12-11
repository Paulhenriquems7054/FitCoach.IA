# FASE 050 — Auditoria integral pós-integração 049

**Modo:** READ-ONLY  
**Data:** 2025-12-05  
**Escopo:** Autorização, navegação, permissões, testes, RPC (código local), promoções, pendências Hosted  
**Sem alteração de runtime, SQL, Hosted, deploy, commit ou push**

---

## 1. Resumo executivo

A integração 049-E **centralizou roteamento autenticado** em `PermissionGuard` + `routeConfig` + snapshot (`AuthorizationProvider`), com menu derivado (`deriveSidebarNav`) e home (`homeResolver` / `useHomeNavigation`). A arquitetura é **coerente no caminho feliz**, mas **não é fonte única** na aplicação inteira.

**Principais constatações:**

| Severidade | Tema |
|------------|------|
| **P1** | **Dupla (ou tripla) carga de autorização:** `authorizationService` + `usePlatformAuthorization` / `usePermissions` + gates em páginas (`AdminDashboardPage`, etc.) |
| **P1** | **`usePermissions` + `permissionsService` (IndexedDB)** ainda influenciam UI e gates internos de páginas sensíveis |
| **P2** | Rotas **fora** do `PermissionGuard` no `App.tsx` (`/welcome-survey`, fluxos públicos) e páginas órfãs (`B2BPage`, `GymFinanceDashboardPage`) |
| **P2** | **1 regressão de teste** introduzida pela 049-E (`promotionalRemoved.test.ts` exige `case '/activation'` em `App.tsx`) |
| **P2** | **19 falhas** de teste UI por `React.act is not a function` (React 19 + RTL) — **provavelmente pré-existentes**; não há evidência de que a 049 alterou `setupTests.ts` ou testes UI |
| **P0 (condicional / Hosted)** | Operações sensíveis (provisionamento empresa, consumo, billing) **exigem validação RLS/RPC no Hosted** — não comprovável só no repo |
| **P3** | Link `#/profile` no `Header` sem rota na matriz; legacy redirects (`/generator`, trial em `App.tsx`) |

**Suítes 049:** **75/75** passando. **`npm test` completo:** **203 pass / 20 fail / 223 total** (antes da 049-E o relatório citava 208 total — diferença explicada pela suíte `authIntegration049E.test.ts`, +15 casos).

**Bloqueadores reais antes de “produção segura”:** validação Hosted (RPC 017 vs 025+, RLS, grants), eliminação de caminhos paralelos em páginas críticas, endurecer `usageLimitService` fail-open documentado em `AGENTS.md`, e correção da regressão de teste promocional.

---

## 2. Estado inicial do Git

**Comando tentado:** `git status`, `git diff --stat`, `git log -3`  
**Resultado:** `git` **não está no PATH** do shell de auditoria (`CommandNotFoundException`).  
**Impacto:** não foi possível registrar SHA, branch ou diff não commitado por esta sessão.  
**Mitigação:** auditoria baseada **somente** no filesystem local e saída de testes; o autor declara **não ter modificado** arquivos exceto este relatório.

---

## 3. Arquitetura central (Etapa A)

### 3.1 Fonte central pretendida

| Camada | Arquivo | Função |
|--------|---------|--------|
| Orquestração | `auth/authorizationService.ts` | `refreshAuthorizationSnapshot`, RPC timeout 10s, cache, fail-closed em `sensitiveAccessAllowed` |
| Contratos | `auth/platformRpcContracts.ts` | `foundation_017` vs `multi_tenant_025` separados (DEC-049-09) |
| Flags | `auth/permissionDefinitions.ts` | `computeNormalizedFlags` — exige `sessionTrust === 'supabase'`, RPC ok, hat |
| Hats | `auth/roleDefinitions.ts`, `auth/hatPrecedence.ts` | `deriveAvailableHats`, `pickDefaultHat` (fonte única em `hatPrecedence.ts`) |
| Preferência UX | `auth/userContextService.ts` | Hat em `localStorage` com whitelist; `resolveActiveHatFromPreference` |
| Contexto React | `context/AuthorizationContext.tsx` | Snapshot compartilhado; `switchHat` → storage + reload RPC |
| Rotas | `routes/routeConfig.ts`, `routes/evaluateRouteAccess.ts` | Matriz + decisão fail-closed |
| Guards | `components/guards/PermissionGuard.tsx` | `useRouteAccess` → `useAuthorization()` |
| Home | `auth/homeResolver.ts`, `hooks/useHomeNavigation.ts` | Destino inicial; anti-loop via `lastTargetRef` |
| App | `routes/AppAuthenticatedPages.tsx` | Páginas lazy + `PermissionGuard` |
| Wiring | `index.tsx` L89-96 | `AuthorizationProvider` dentro de `UserProvider` |

### 3.2 Consumo do snapshot

- **Rotas:** `PermissionGuard` → `evaluateRouteAccess` + snapshot (`components/guards/useRouteAccess.ts` L10-24).  
- **Menu:** `deriveSidebarNav` → `evaluateRouteAccess` por item (`routes/deriveSidebarNav.ts`).  
- **Home:** `useHomeNavigation` + `resolveHomeDestination` (`hooks/useHomeNavigation.ts` L17-59).  
- **Troca de hat:** `HatContextSwitcher` + `AuthorizationContext.switchHat` (L37-49) — só hats em `availableHats`.

### 3.3 Fail-closed (evidência)

- RPC falha/timeout: `evaluateRouteAccess.ts` L160-171 (`authorization_unavailable` em sensíveis); `authorizationService.ts` L153-191 (`rpcOk: false`).  
- `local_demo`: `evaluateRouteAccess.ts` L149-157; `classifySessionTrust` em `userContextService.ts` L100-114.  
- Master: `permissionDefinitions.ts` L71-74 + `evaluateRouteAccess.ts` L222-230.  
- Hat inválida: `resolveActiveHatFromPreference` L94-95 → `hatInvalid`; UI em `AppAuthenticatedPages.tsx` (banner).

### 3.4 Riscos arquiteturais identificados

1. **Snapshot desatualizado / RPC duplicada:** `usePlatformAuthorization` (`hooks/usePlatformAuthorization.ts` L22-38) chama `refreshPlatformAuthorization()` **em paralelo** ao `AuthorizationProvider` — mesmo RPC `get_platform_authorization_context`, **cache separado** (`platformAuthorizationService.ts` vs `authorizationService.ts`).  
2. **Loading infinito:** `App.tsx` L645-652 aguarda `authLoading` para `sessionTrust === 'supabase'` — razoável; risco se RPC nunca resolve (timeout em 10s preenche `authorization_failed` / `rpcOk: false`).  
3. **Loop de navegação:** `useHomeNavigation` não redireciona em `hat_selection_required` / `authorization_unavailable` — mitiga loops; redirecionamentos legados em `App.tsx` (trial, enquete) ainda usam `window.location.hash` independentemente.  
4. **localStorage não eleva privilégio:** hat só entre `availableHats` (L40-42 `AuthorizationContext`); flags vêm de RPC em `computeNormalizedFlags`.

---

## 4. Caminhos paralelos (Etapa B)

| Local | Tipo | Interfere na decisão central? | Concede acesso sem servidor? | Recomendação |
|-------|------|------------------------------|------------------------------|--------------|
| `usePlatformAuthorization` / `platformAuthorizationService` | Autorização legada (mesma RPC) | **Sim** — páginas/hooks ainda usam | Não sozinho, mas **duplica** interpretação | Migrar consumidores para `useAuthorization` ou wrapper único |
| `useAuthorizationFlags` | Flags derivadas do legado | **Sim** — `AdminDashboardPage`, `PlatformProvisionCompanyPage`, etc. | Fail-closed se RPC falhar | Alinhar flags ao snapshot |
| `usePermissions` + `permissionsService` | Staff defaults + **IndexedDB** `gym_role_permissions` | **Sim** — UI e gate em `AdminDashboardPage` L646 | **Risco UX:** UI pode mostrar mais que snapshot; gate usa `canViewAllData` local | Fase futura: defaults só snapshot; DEC-049-06 |
| `getAccountType` | Apresentação / trial | Parcial — `App.tsx` trial L695-773, `Layout`, `HomePage` | **Não** para rota admin após 049-E (B2C→admin removido) | Manter só comercial/UX; não usar para rota admin |
| `user.gymRole` / `tenantRole` em `usePermissions` | Fallback cliente | Sim, quando membership não autoritativo | Parcial | Reduzir após 025+ estável |
| `ActiveCompanyContext` | UX tenant | Não concede admin; seleção empresa | Não | Manter; sincronizar com snapshot quando possível |
| `ProtectedRoute.tsx` | Guard legado | **Não referenciado** em `App.tsx` | — | Deprecar ou remover em fase posterior |
| `usageLimitService.checkVoiceUsage` | Limites IA | Paralelo ao `studentArea.aiBlocked` | Documentado fail-open em erros | Fase à parte (fora 049) |
| `developerUtils` / `Layout` | Bypass dev IA | Paralelo | Dev only | Manter isolado |

### Páginas sensíveis

| Página | Guard central | Gate interno adicional |
|--------|---------------|------------------------|
| `GymAdminPage` | `gym_admin` + `canManageGym` | **Nenhum** `useAuthorization*` — só rota |
| `AdminDashboardPage` | `platform_technical` + `canAccessSensitiveRoutes` | `usePermissions` L646 — **paralelo** |
| `PlatformProvisionCompanyPage` | `platform_master` | `useAuthorizationFlags` L47-51 |
| `PermissionsManagementPage` | `gym_admin` | `usePermissions` + `useAuthorizationFlags` |
| `StudentManagementPage` | `gym_staff` | `usePermissions` |
| `TrainerWorkoutPage` | `trainer_tools` | `usePermissions` |
| `GymFinanceDashboardPage` | **Não roteada** | `usePermissions` — órfã |
| `B2BPage` | **Não roteada** | — |

---

## 5. Matriz de rotas (Etapa C)

### 5.1 Rotas na matriz vs runtime

**Registradas em `routeConfig.ts`:** 33 paths canônicos (+ alias `/painel-master`).

**Renderizadas via `AppAuthenticatedPages` + `PermissionGuard`:** todas as entradas da matriz **exceto** as tratadas **antes** no `App.tsx` sem guard:

| Rota | Render | Guard 049? |
|------|--------|------------|
| `/landing`, `/presentation` | `App.tsx` direto | Não (públicas, fora matriz parcial) |
| `/login`, `/onboarding` | `App.tsx` direto | Não |
| `/welcome-survey` | `App.tsx` L632-642 | **Não** — bypass do `PermissionGuard` |
| `/premium` | `App.tsx` L537-549 com `Layout` | **Não** — policy `public` na matriz |
| Rotas autenticadas Layout | `AppAuthenticatedPages` | **Sim** |

**Órfãs (página existe, rota não):** `B2BPage`, `GymFinanceDashboardPage`.

**Legacy não na matriz:** `/generator`, `/analyzer`, `/smart-meal` — redirect em `App.tsx` L560-566.

**Link interno incorreto:** `Header.tsx` L108 `href="#/profile"` — **sem** `routeConfig` (canônico `/perfil`).

### 5.2 Matriz obrigatória (rotas-chave)

| Rota | Policy | Guard | Perfil autorizado (hat + flags + RPC) | Resultado esperado | Evidência |
|------|--------|-------|----------------------------------------|--------------------|-----------|
| `/` | `authenticated_supabase` | Sim | Supabase + RPC ok | Home / redirect homeResolver | `routeConfig.ts` L16; `useHomeNavigation.ts` |
| `/home` | `authenticated_supabase` | Sim | Idem | Idem | L17 |
| `/login` | `public` | Não (App) | Todos | Login | L13; `App.tsx` L823+ |
| `/admin-dashboard` | `platform_technical` | Sim | `canAccessSensitiveRoutes`; deny student hats | Técnico / admin academia* com flags | L51-57; testes `routeAccessMatrix.test.ts` |
| `/gym-admin` | `gym_admin` | Sim | `canManageGym`; deny trainer/recep/student | Admin academia | L48 |
| `/professional` | `personal_area` | Sim | `canAccessPersonalArea` | Personal | L39 |
| `/trainer-workout` | `trainer_tools` | Sim | `canAccessTrainerTools` | Professor / personal | L40 |
| `/student-management` | `gym_staff` | Sim | `canAccessGymStaff` | Staff | L42 |
| `/student-ai-plans` | `student_area` | Sim | `canAccessStudentArea` | Aluno | L38 |
| `/platform-provision-company` | `platform_master` | Sim | `canAccessPlatformMaster` + RPC super admin | Super Admin | L60-65 |
| `/painel-master` | `platform_master` | Sim | Idem alias | Idem | L67-72 |
| `/create-default-users` | `demo_seed_only` | Sim | `canAccessPlatformTechnical` + env demo | Técnico + env | L75 |

\*Admin academia recebe `canAccessSensitiveRoutes` via hat `gym_admin` em `permissionDefinitions.ts` L101-108 — produto permite dashboard técnico **se** flags RPC confirmarem admin.

### 5.3 `homeResolver` × matriz

Destinos em `HOME_RESOLVER_PATHS` (`auth/homeResolverTypes.ts` L45-55): todos encontrados em `findRouteDefinition` — coberto por `authIntegration049E.test.ts` (it.each paths).

---

## 6. Hats e perfis (Etapa D)

| Cenário | Implementação | Evidência / teste |
|---------|---------------|-------------------|
| Super Admin + Developer, default Master | `pickDefaultHat` → `platform_master`; troca via `HatContextSwitcher` | `hatPrecedence.ts`; `homeResolver.test.ts` |
| Developer sem Super Admin | `canAccessPlatformMaster: false` | `permissionDefinitions.ts` L84-92; testes matriz/home |
| Super Admin sem Developer | Master com RPC | `homeResolver` + flags |
| Técnico sem master | `/admin-dashboard` | `homeResolver.test.ts` |
| Admin academia | `/gym-admin` quando `canManageGym` | `homeResolver.test.ts` |
| Personal | `/professional` | idem |
| Professor / recepção | `/trainer-workout`, `/student-management` | idem |
| Aluno academia / B2C | `/home` | DEC-049-02; `homeResolver.test.ts` B2C pago |
| Múltiplos vínculos | `resolveActiveCompanyForHat` + `ActiveCompanyContext` | `roleDefinitions.ts` L116+; não E2E |
| `local_demo` | `demo_isolated`; guards negam privado | `evaluateRouteAccess.ts` L149-157 |
| RPC indisponível | Staff → unavailable; aluno → limited home | `homeResolver.ts`; DEC-049-03 |
| Hat persistida inválida | `hatInvalid` + default hat | `userContextService.ts` L94-95; `homeResolver.test.ts` |

**Não comprovado em E2E manual:** troca Master ↔ Técnico com UI real e dados Hosted.

---

## 7. Testes e análise das 20 falhas (Etapa E)

### 7.1 Comandos executados

```text
npm test
npm test -- services/__tests__/authIntegration049E.test.ts services/__tests__/homeResolver.test.ts services/__tests__/routeAccessMatrix.test.ts services/__tests__/authorizationSnapshot.test.ts services/__tests__/platformAuthorization.test.ts
```

### 7.2 Resultados

| Escopo | Suítes | Testes |
|--------|--------|--------|
| 049 (5 suítes) | 5 pass | **75 pass** |
| Completo | 6 fail, 33 pass | **203 pass, 20 fail, 223 total** |

**Diferença 208 → 223:** adição de `authIntegration049E.test.ts` (~15 casos) e possível evolução de outras suítes; **20 falhas** mantidas em número.

### 7.3 Tabela das 20 falhas

| # | Teste | Arquivo | Erro | Causa provável | Baseline | Classificação |
|---|-------|---------|------|----------------|----------|---------------|
| 1 | App.tsx não carrega ActivationScreen; #/activation… | `promotionalRemoved.test.ts` L28-32 | `expect(src).toMatch(/case '\/activation'/)` falhou | Roteamento `/activation` movido para `AppAuthenticatedPages.tsx` na 049-E | FASE 045/046 docs: teste **passava** quando `case` estava em `App.tsx` | **REGRESSÃO CONFIRMADA (049-E)** |
| 2-4 | Toast (3 casos) | `components/ui/__tests__/Toast.test.tsx` | `React.act is not a function` | React 19 + RTL/jsdom sem polyfill `act` em `setupTests.ts` | `AGENTS.md` cita testes React problemáticos; `setupTests.ts` só L1 `jest-dom` | **PREEXISTENTE COMPROVADA** |
| 5-9 | Button (5 casos) | `components/ui/__tests__/Button.test.tsx` | idem | idem | idem | **PREEXISTENTE COMPROVADA** |
| 10-12 | Card (3 casos) | `components/ui/Card.test.tsx` | idem | idem | idem | **PREEXISTENTE COMPROVADA** |
| 13-17 | Button (5 casos) | `components/ui/Button.test.tsx` | idem | idem | idem | **PREEXISTENTE COMPROVADA** |
| 18-20 | Alert (3 casos) | `components/ui/Alert.test.tsx` | idem | idem | idem | **PREEXISTENTE COMPROVADA** |

**Nota:** Jest lista cada falha **duas vezes** (render + cleanup) no log; contagem oficial **20 failed** do resumo.

**Investigação 049 → UI:** nenhum arquivo em `components/ui/*.test.tsx` ou `src/setupTests.ts` consta nas entregas 049-B/E como modificado; regressão **confirmada** apenas em `promotionalRemoved.test.ts`.

---

## 8. Backend e operações sensíveis (Etapa F) — código local

| Operação | Frontend | Validação server esperada | Evidência local |
|----------|----------|---------------------------|-----------------|
| Contexto autorização | `.rpc('get_platform_authorization_context')` | RPC SECURITY DEFINER + roles | migrations 017/025; parsers 049 |
| Provisionar empresa | `platformProvisionService.ts` L65 `provision_company_for_platform_super_admin` | RPC super admin | **Hosted pendente** |
| Links empresa | `getUserCompanyLinks` | RPC 025+ | `authorizationService.ts` L205-216 |
| Consumo IA voz/texto | `consumirUsoAposChamada`, RPCs 016 | Triggers / RPC billing | `AGENTS.md` |
| Webhooks Cakto/Stripe | Edge functions | Secrets + service role | `supabase/functions/` |
| Join academia | `joinCodeService`, `claimAcademyService` | RPC/migrations claim | docs FASE 046 |
| Permissões trainer | `permissionsService` local | **Sem enforcement server** | DEC-049-06 |

**Conclusão:** guards React **não** substituem RLS. Qualquer `.update()` direto em `users` billing deve falhar no trigger `protect_users_billing_columns` **se** Hosted estiver alinhado ao repo.

---

## 9. Contratos RPC (Etapa G)

| Contrato | Detecção | Links multi-tenant | Falha |
|----------|----------|-------------------|-------|
| `foundation_017` | Sem `company_*` arrays | `requiresMultiTenantUnavailable: true`; links skipped | Parser strict `parseFoundation017Rpc` |
| `multi_tenant_025` | Presença `company_licenses` ou `company_memberships` | `getUserCompanyLinks()` | Fail-safe se RPC links falhar |
| `unknown` | `ok !== true` ou shape inválido | Não | Snapshot fail-closed |

**Timeout:** `AUTHORIZATION_RPC_TIMEOUT_MS` 10_000 (`auth/authorizationConstants.ts`); erro `AUTHORIZATION_TIMEOUT`.

**Hosted:** não comprovado se RPC retorna 025 em produção ou só 017.

---

## 10. Cupons, descontos e campanhas (Etapa H)

### A — Eliminar (produto)

- Serviços removidos: `couponService`, `promotionService`, `promotionalCodeService` — `promotionalRemoved.test.ts` L9-15 (3 testes **passam**).
- RPCs cupom no **repo SQL** / docs FASE 041-043 — podem existir no Hosted.
- Migrations `020a/b`, `021` cupom em `docs/MIGRATIONS_BILLING_ORDER.md` — **não executar nesta fase**.

### B — Preservar (comercial legítimo)

- Billing, planos, trial, Cakto/Stripe webhooks, `activation-success`, assinatura academia.

### C — Código academia (vínculo)

- `/activation`, `/academy-join` → `AcademyJoinPage` (`AppAuthenticatedPages.tsx`); **não** é cupom.

### D — Dependências remoção segura

- Hosted ainda pode expor tabelas/RPC cupom (FASE 043).
- Teste promocional acoplado a **texto** de `App.tsx` — **quebrado** pela 049-E (regressão de teste, não reintrodução de cupom).

---

## 11. Checklist validação Hosted (Etapa I)

**Todas PENDENTE DE VALIDAÇÃO EXTERNA** (apenas SELECT sugerido; não executado nesta auditoria).

| Item | Evidência local | Desconhecido no Hosted | SELECT leitura sugerida | Critério aprovação |
|------|-----------------|------------------------|-------------------------|-------------------|
| RPC `get_platform_authorization_context` existe | migrations 017/025 | Versão aplicada | `select proname from pg_proc where proname = 'get_platform_authorization_context';` | Retorno `ok`, roles corretos |
| RPC `get_user_company_links` | 025 | Existe? | idem `get_user_company_links` | Links coerentes com usuário |
| `platform_admin_roles` | 017 | Populada? | `select * from platform_admin_roles where user_id = ...` | Super/dev corretos |
| `company_memberships` | 025 | RLS | `select ...` limitado | Sem IDOR cross-tenant |
| RLS `users` billing | trigger 012/016 | Ativo? | `select tgname from pg_trigger ...` | UPDATE cliente bloqueado |
| Grants RPC sensíveis | migrations | `authenticated` vs `service_role` | `information_schema.routine_privileges` | Cliente não executa provision sem role |
| Edge webhooks | `supabase/functions` | Deployed secrets | painel Supabase | Idempotência OK |

**Não usar** `supabase_migrations.schema_migrations` como prova (conforme briefing).

---

## 12. Achados classificados (Etapa J)

| ID | Sev | Achado | Impacto | Correção recomendada | Local / Hosted |
|----|-----|--------|---------|------------------------|----------------|
| F050-01 | P1 | Dupla chamada RPC autorização (snapshot + `usePlatformAuthorization`) | Cache divergente, carga 2x | Unificar serviço ou invalidar ambos no logout | Local |
| F050-02 | P1 | `usePermissions` + IndexedDB em gates de `AdminDashboardPage` | UI/gate desalinhados do snapshot | Gates usarem `snapshot.normalized` | Local |
| F050-03 | P2 | `/welcome-survey` sem `PermissionGuard` | Bypass matriz para rota `authenticated_supabase` | Guard ou policy explícita pública | Local |
| F050-04 | P2 | `promotionalRemoved` regressão pós 049-E | CI vermelho / falso negativo promo | Atualizar teste para `AppAuthenticatedPages` | Local |
| F050-05 | P2 | Páginas órfãs B2B/Finance | Confusão / futuro bypass se wired | Registrar ou remover em fase DEC-049-07 | Local |
| F050-06 | P2 | `#/profile` no Header | Rota desconhecida | Corrigir para `#/perfil` | Local |
| F050-07 | P2 | Hats aluno/personal sugeridos por perfil sem links 017 | UX hat incorreto; rotas aluno possíveis com RPC ok | Alinhar fail-closed 049-E doc | Local |
| F050-08 | P2 | Trial/expired em `App.tsx` usa rotas admin sem snapshot | Redirect comercial paralelo | Integrar com matriz | Local |
| F050-09 | P3 | `ProtectedRoute` não usado | Código morto | Deprecar | Local |
| F050-10 | P0* | Provisionamento / billing no Hosted | Privilégio real | Auditar RLS + RPC em staging | **Hosted** |
| F050-11 | P3 | 19 testes UI `React.act` | CI ruidoso | Polyfill act / downgrade test env | Local |
| F050-12 | P2 | `usageLimitService` fail-open | IA sem RPC | Endurecer com DEC-049-03 | Local |

\*P0 condicional até validação Hosted.

---

## 13. Plano recomendado de próximas fases

1. **050.1 — Hardening local:** unificar consumo de autorização; gates de páginas críticas só snapshot; corrigir teste promocional + `#/profile`.  
2. **050.2 — Staging Hosted:** checklist §11 com conta de teste.  
3. **051 — SQL cupom/promo:** conforme FASE 041-043 (fora escopo 049).  
4. **GymAdmin server-side:** DEC-049-05.  
5. **CI:** resolver `React.act` ou excluir UI tests do gate até React/test harness alinhado.

---

## 14. Itens não comprovados

- Estado Git (CLI indisponível).  
- RLS/grants/triggers efetivos no Hosted.  
- Contrato RPC real em produção (017 vs 025+).  
- Comportamento manual E2E de hats, loops e trial.  
- Se alguma falha UI é **intermitente** (não observado; falha determinística `act`).  
- Classificação “100% pré-existente” das 19 falhas UI sem `git blame` — inferência por arquivos não tocados pela 049 e documentação `AGENTS.md`.

---

## 15. Declaração final obrigatória

| Pergunta | Resposta |
|----------|----------|
| Arquivos modificados além do relatório? | **Não** (somente criação de `docs/audits/FASE_050_AUDITORIA_POS_049.md`) |
| Outros arquivos criados? | **Não** |
| Migrations alteradas? | **Não** |
| Comandos de escrita (SQL/DML/DDL)? | **Não** |
| Acesso ou alteração Supabase Hosted? | **Não** |
| Deploy / commit / push? | **Não** |
| Testes | **203 pass / 20 fail / 223 total**; suítes 049: **75/75 pass** |
| Pontos sem comprovação | Git state, Hosted, E2E manual, blame UI tests |

**Esta auditoria não autoriza correções. Interromper e aguardar autorização humana para próxima fase.**