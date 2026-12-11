# FASE 048 — Arquitetura de navegação, painéis e autorização por perfil

**Status:** READ-ONLY — diagnóstico e planejamento (sem alteração de código, SQL ou deploy)  
**Data:** 2025-12-04  
**Escopo:** Frontend (rotas hash, layouts, guards, hooks) + contratos Supabase referenciados no repositório (migrations 017, 025+, RPCs)

---

## 1. Diagnóstico da arquitetura atual

### 1.1 Visão geral

O FitCoach.IA usa **roteamento por hash** (`#/rota`) centralizado em `App.tsx`, com **lazy loading** de páginas e um **Layout global** (`components/layout/Layout.tsx`) que envolve quase todas as rotas autenticadas (sidebar, header, assistente de IA, checkers de trial/bloqueio).

A decisão de **quem é quem** e **o que pode ver** é **híbrida e distribuída**:

| Camada | Onde | Natureza |
|--------|------|----------|
| Sessão / perfil | `UserContext`, `authService.getCurrentUserProfile()`, IndexedDB | Cliente (+ Supabase Auth) |
| Papéis globais SaaS | `platform_admin_roles` → RPC `get_platform_authorization_context` | Servidor (se migration aplicada) |
| Papel na academia (legado) | `users.gym_role`, `users.gym_id`, `users.tenant_role`, `users.academy_id` | Servidor (perfil) + cliente |
| Vínculos multi-tenant | `company_licenses`, `company_memberships` → RPCs `get_user_company_links` / campos na RPC de contexto (025+) | Servidor (se tabelas/RPC existirem) |
| Tipo lógico de conta | `getAccountType()` | **Somente cliente** (heurística em `users`) |
| Permissões de UI | `usePermissions`, `useAuthorizationFlags`, listas em `App.tsx` e `Sidebar.tsx` | Cliente (parcialmente RPC) |
| Permissões de trainer/recepção | `permissionsService` → IndexedDB/local (`gym_role_permissions`) | **Somente cliente** |
| Login demo | `LoginPage` + `createDefaultUsers` (dev123) | IndexedDB, **sem** papéis de plataforma |

Não existe hoje um **único serviço** que responda: contexto ativo, home inicial, matriz de rotas e menu. Várias páginas reimplementam gates com critérios diferentes (`usePermissions` vs `useAuthorizationFlags` vs `user.gymRole` vs `tenantRole`).

### 1.2 Fluxo de entrada (simplificado)

```mermaid
flowchart TD
  A[Hash #/rota] --> B{Inicializado?}
  B -->|não| L[PageLoader]
  B -->|sim| C{Rota pública?}
  C -->|landing/login/premium/presentation| P[Página sem Layout ou parcial]
  C -->|privada| D{isLoggedIn}
  D -->|Supabase ou IndexedDB| E[App.tsx guards]
  D -->|não| P
  E --> F{trial / enquete / dev / admin lists}
  F --> G[Layout + renderPage switch]
  G --> H[Gate na própria página]
```

### 1.3 Problemas estruturais (resumo)

1. **Fontes de verdade múltiplas** para “aluno”, “admin”, “desenvolvedor” e “personal”.
2. **Guards em `App.tsx`** incompletos: várias rotas administrativas **não** estão na lista de bloqueio para alunos; `GymAdminPage` **sem gate** na página.
3. **Home (`#/`)** decide entre `HomePage` e `AdminDashboardPage` com regras que **elevam B2C pago** ao dashboard administrativo.
4. **Desenvolvedor de plataforma** (`platform_developer`) tem **lista branca restrita** em `App.tsx` que pode **cortar** super admin com ambos os papéis.
5. **`usePlatformAuthorization.isGymAdmin`** = apenas `gym_role === 'admin'` no RPC; admin por `company_memberships` depende de `usePermissions` + `ActiveCompanyContext`, não do hook de plataforma.
6. **Drift Hosted vs código:** cliente espera RPC enriquecida (025: `company_licenses` / `company_memberships`); migration **017** no repositório define RPC **sem** esses campos. Ambiente com só 017 ≠ comportamento previsto pelo frontend atual.
7. **Permissões de trainer/receptionist** persistidas localmente — não há equivalência servidor para guards de rota.
8. **Rotas órfãs** (`B2BPage`, `GymFinanceDashboardPage`) e hash **`#/home`** usado em links mas **sem case** no switch (cai em `default`).
9. Bloqueio de aluno em rota admin em `App.tsx` retorna **`PageLoader` sem redirecionamento** documentado no mesmo arquivo (comentário menciona useEffect que **não implementa** redirect para esse caso).

---

## 2. Inventário de papéis e fontes de identidade

Para cada mecanismo: localização, responsabilidade, dados, origem (servidor/cliente), dependentes e conflitos.

### 2.1 Servidor (Supabase / Postgres)

| Mecanismo | Arquivo / objeto | Responsabilidade | Dados | Origem | Páginas / consumidores | Conflitos |
|-----------|------------------|------------------|-------|--------|------------------------|-----------|
| `platform_admin_roles` | `supabase/migrations/017_platform_authorization_foundation.sql` | Papéis globais `platform_super_admin`, `platform_developer` | `user_id`, `role`, `status` | Servidor | RPC abaixo; sem SELECT direto para `authenticated` | Coexiste com `users.role === 'developer'` legado no tipo TS |
| `get_platform_authorization_context` | 017 (base); **025** estende com licenças/memberships | Pacote de autorização do usuário autenticado | Papéis plataforma, `gym_role`, `tenant_role`, `gym_id`, `academy_id`; em 025+ JSON de vínculos | Servidor | `platformAuthorizationService.ts`, `usePlatformAuthorization`, `useAuthorizationFlags`, `developerUtils` | Se Hosted só tem 017, `company_*` vazios no parser mas `get_user_company_links` pode falhar se RPC/tabela ausente |
| `grant_platform_role_service` | 017 | Bootstrap de papéis (service_role) | — | Servidor | Operação manual / edge | SQL Editor com role errada → `forbidden` |
| `users.gym_role` | Perfil `public.users` | Papel legado na academia: admin, trainer, receptionist, student | Coluna perfil | Servidor (perfil) + cache cliente | `App.tsx`, `Sidebar`, `usePermissions`, RPC | Pode divergir de `company_memberships.role` |
| `users.gym_id` | `public.users` | Identificador legado de academia | string | Servidor + cliente | `AdminDashboardPage` (fallback `'default-gym'`), `useAcademyLinkedStudent` legacy | **Não** substitui `company_id` multi-tenant |
| `users.tenant_role` / `users.academy_id` | `public.users` | Modelo B2B2C (aluno academia) | tenant | Servidor + cliente | Trial IA, enquete, `StudentAiPlansPage`, guards parciais | Aluno com licença ativa mas perfil desatualizado |
| `company_licenses` / `company_memberships` | migrations 023–029 | Vínculos aluno/equipe por tenant | `company_id`, roles, status | Servidor | `userCompanyLinksService`, `ActiveCompanyContext`, `usePermissions` (admin por membership) | Ausência no DB → fail-closed ou legacy |
| `get_user_company_links` | 025+ | Lista vínculos para UI/consumo | licenses + memberships | Servidor | `ActiveCompanyContext` | Erro RPC → links vazios; fallback legado em hooks |
| Academy RPCs (ativação) | 013–015 (AGENTS.md) | Ativação código academia, acesso aluno | — | Servidor | `academyAccessService`, páginas join/activation | Não integrados ao roteador central |
| RLS / triggers billing | 012/016 | Impede UPDATE cliente em colunas sensíveis | — | Servidor | Indireto (perfil via RPC/webhook) | Trigger vs colunas ausentes no Hosted (drift) |

### 2.2 Cliente — serviços e hooks

| Mecanismo | Arquivo | Responsabilidade | Dados | Origem | Dependentes | Conflitos |
|-----------|---------|------------------|-------|--------|-------------|-----------|
| `platformAuthorizationService` | `services/platformAuthorizationService.ts` | Cache RPC; `isCompanyAdminFromContext`, `staffRoleAtCompany` | RPC JSON | Servidor via RPC | Hooks, `usePermissions` | Fail-closed: `ok !== true` → sem privilégio |
| `usePlatformAuthorization` | `hooks/usePlatformAuthorization.ts` | Loading + `platformKnown` (= `ready && ctx.ok`) | RPC | Servidor | `App.tsx`, flags | `isGymAdmin` **só** `gym_role === 'admin'` — ignora membership admin |
| `useAuthorizationFlags` | `hooks/useAuthorizationFlags.ts` | UI fail-closed: `canManageGym`, `canPlatformOperations` | Derivado da RPC | Servidor | `Sidebar`, `AdminDashboardPage`, `PlatformProvisionCompanyPage`, Settings | `canManageGym` inclui super admin; developer **não** incluído em `canManageGym` |
| `usePermissions` | `hooks/usePermissions.ts` | Matriz booleana para páginas/menus | RPC + `users.gymRole` + `ActiveCompany` + IndexedDB role perms | Misto | `StudentManagement`, `TrainerWorkout`, `AdminDashboard`, Sidebar parcial | Durante loading, trainer/receptionist recebem permissões **otimistas**; admin via `isCompanyAdminFromContext` **ou** `isPlatformSuperAdmin` |
| `useAcademyLinkedStudent` | `hooks/useAcademyLinkedStudent.ts` | “É aluno de academia?” | Links RPC **ou** legacy tenant/gym | Misto | **Só** `App.tsx` (bloqueio admin) | `Sidebar` usa `user.gymRole === 'student'` — **diverge** |
| `getAccountType` | `utils/accountType.ts` | `USER_B2C` \| `USER_GYM` \| `USER_PERSONAL` | `gymRole`, `role` | **Cliente** | `App.tsx` (home, enquete), `HomePage`, `Sidebar`, `Layout` | `gym_role=admin` → **USER_B2C**; `role=professional` + `gym_role=admin` → **USER_PERSONAL** |
| `developerUtils` | `utils/developerUtils.ts` | Bypass IA / checks técnicos | Cache RPC `platform_developer` | Servidor (cache) | `usageLimitService`, chatbot, `Layout`, premium | Username dev123 **não** passa aqui sem RPC |
| `ActiveCompanyContext` | `context/ActiveCompanyContext.tsx` | Academia ativa na sessão UI | `localStorage` + RPC links | Misto | Consumo IA, permissões staff | Troca de contexto **não** revalidada em `App.tsx` |
| `permissionsService` | `services/permissionsService.ts` | Permissões trainer/receptionist | IndexedDB / app settings (`gym_role_permissions`) | **Cliente** | `PermissionsManagementPage`, `usePermissions` | Qualquer usuário admin local pode alterar; **não** é autorização servidor |
| `authService` / `UserContext` | `services/supabaseService.ts`, `context/UserContext.tsx` | Sessão e perfil `User` | Supabase + merge IndexedDB | Misto | Global | Perfil local pode divergir do cloud |
| `databaseService` / `getCurrentUsername` | `services/databaseService.ts` | Sessão offline / demo | IndexedDB | **Cliente** | `App.tsx` login check fallback | Trata como logado **sem** Supabase → RPC falha ou ausente |
| `createDefaultUsers` / seed | `services/createDefaultUsers.ts`, `pages/CreateDefaultUsersPage.tsx` | Contas demo `dev123` / `admin123` | IndexedDB | Cliente | Login legado | **Não** cria `platform_admin_roles` |

### 2.3 Guards e listas de rota (cliente)

| Mecanismo | Arquivo | Responsabilidade | Conflitos |
|-----------|---------|------------------|-----------|
| `publicRoutes` | `App.tsx` | `/premium`, `/presentation`, `/login`, `/landing` | Premium com Layout mesmo deslogado |
| Bloqueio aluno admin | `App.tsx` | `adminRoutes`: gym-admin, student-management, professional; `restrictedRoutes`: privacy, settings | **Não** inclui `/admin-dashboard`, `/permissions`, `/platform-provision-company`; loader sem redirect |
| `developerAllowedRoutes` | `App.tsx` | Whitelist curta para `platform_developer` | Aplica-se **também** se usuário for dev **e** super admin |
| `adminAllowedRoutes` | `App.tsx` | Whitelist para gym admin / super admin (não dev) | Admin não acessa wellness etc. pelo guard — redirecionamento por loader |
| `legacyNutritionRoutes` | `App.tsx` | Redireciona para `#/wellness` | OK |
| Sidebar whitelists | `Sidebar.tsx` | `studentAllowedRoutes`, `adminAllowedRoutes`, menu dev completo | Critério `isStudent` ≠ `useAcademyLinkedStudent` |
| Gates por página | Várias `pages/*` | Ver tabela de rotas (§3) | Inconsistente |

### 2.4 Login legado e demonstração

| Mecanismo | Local | Comportamento | Risco |
|-----------|-------|---------------|-------|
| `dev` / `dev123` / `Desenvolvedor` + senha `dev123` | `LoginPage.tsx` (~681) | Cria sessão **IndexedDB**, usuário sintético | Parece “desenvolvedor”; **sem** RPC de plataforma |
| `CreateDefaultUsersPage` | `#/create-default-users` | Só se `isDemoSeedEnvironmentAllowed()` | Rota existe no switch; ambiente produção bloqueia UI |
| `LandingPage` / flags localStorage | `fitcoach.landing.seen`, presentation seen | Fluxo marketing | Não é autorização |
| Onboarding | `#/onboarding` | Cria user local `role: user` | Fora do modelo SaaS |

### 2.5 Páginas que dependem de cada fonte (amostra crítica)

- **RPC plataforma:** `PlatformProvisionCompanyPage`, `AdminDashboardPage` (parcial), `useAuthorizationFlags` em Settings/Profile.
- **`usePermissions`:** `AdminDashboardPage`, `StudentManagementPage`, `TrainerWorkoutPage`, `GymFinanceDashboardPage` (órfã), Sidebar (trainer).
- **`getAccountType`:** Home default indireto, Sidebar menus, enquete welcome-survey.
- **`user.gymRole` direto:** Sidebar `isStudent`/`isTrainer`, `Layout` blocked student, várias heurísticas trial.
- **IndexedDB gym config:** `GymAdminPage` (`gymConfigService` load local).

---

## 3. Inventário de rotas e páginas

Convenção: **URL** = hash sem domínio (`#/path`). **Layout** = `Layout` global salvo exceções.

### 3.1 Rotas registradas em `App.tsx`

| URL | Página | Layout | Perfil permitido (intenção atual) | Guard em App.tsx | Fonte de autorização | Sem autorização | Problemas |
|-----|--------|--------|-----------------------------------|------------------|----------------------|-----------------|-----------|
| `#/landing` | `LandingPage` | Não | Público | Antes de auth | localStorage | — | OK |
| `#/presentation` | `VideoPresentationPage` | Não | Público | localStorage seen | Cliente | Redirect login/home | OK |
| `#/login` | `LoginPage` | Não | Público | Retorno dedicado | Auth + IndexedDB | — | Login local ≠ Supabase |
| `#/premium` | `PremiumPage` | Sim | Público (lista publicRoutes) | `isPublicRoute` | — | — | Com layout mesmo anônimo |
| `#/welcome-survey` | `WelcomeSurveyPage` | Parcial | Aluno academia (forçado) | Pós-login | `tenantRole`+`academyId`+localStorage | Loader → redirect survey | B2C não deveria ver; guard por perfil incompleto |
| `#/onboarding` | `Onboarding` | Não | Fluxo legado | Case dedicado | IndexedDB | — | Desalinhado SaaS |
| `#/` (home) | `HomePage` **ou** `AdminDashboardPage` | Sim | Todos logados; home **resolvida** | Múltiplos | `isDeveloper`, `isAdmin`+`isGymAdmin`, B2C ativo | — | B2C pago → AdminDashboard; dev → AdminDashboard |
| `#/reports` | `ReportsPage` | Sim | Logado | Dev whitelist; admin whitelist | — | Loader | Aluno pode acessar URL direta se não bloqueado |
| `#/desafios` | `ChallengesPage` | Sim | Logado | Idem | — | Loader/admin | — |
| `#/biblioteca` | `LibraryPage` | Sim | Logado | Idem | — | — | — |
| `#/perfil` | `ProfilePage` | Sim | Logado | Dev permitido | `auth.canManageGym` labels | — | — |
| `#/configuracoes` | `SettingsPage` | Sim | Logado | Aluno bloqueado (loader) | Misto | Loader | Gate página fraco |
| `#/configuracoes/ia`, `#/minha-ia` | `AiCredentialsPage` | Sim | Logado | Não específico | BYOK services | — | — |
| `#/wellness` | `WellnessPlanPage` | Sim | Logado | Admin bloqueado (whitelist) | — | Loader | — |
| `#/analysis` | `AnalysisPage` | Sim | Logado | Idem | — | — | Sidebar esconde analysis p/aluno mas rota abre |
| `#/privacy` | `PrivacyPage` | Sim | Logado | Aluno bloqueado | — | Loader | — |
| `#/professional` | `ProfessionalDashboardPage` | Sim | Logado | Aluno bloqueado | **Nenhum na página** | Loader aluno | Página = Dashboard genérico |
| `#/gym-admin` | `GymAdminPage` | Sim | **Efetivamente qualquer logado** | Admin whitelist parcial | **localStorage** gym config | — | **Sem gate RPC**; risco alto |
| `#/student-management` | `StudentManagementPage` | Sim | Staff com `canViewStudents` | Aluno bloqueado App | `usePermissions` | Alert negado | App não bloqueia URL p/B2C |
| `#/trainer-workout` | `TrainerWorkoutPage` | Sim | Trainer/admin | Parcial App | `usePermissions` | Alert negado | — |
| `#/admin-dashboard` | `AdminDashboardPage` | Sim | Admin/dev com permissões | Dev OK; **não** em adminRoutes aluno | `usePermissions` + `useAuthorizationFlags` | Alert negado | Aluno pode abrir URL (só gate página) |
| `#/platform-provision-company` | `PlatformProvisionCompanyPage` | Sim | Super admin | Dev whitelist | `isPlatformSuperAdmin` RPC | Alert negado | Dev na whitelist mas página exige **só** super admin |
| `#/claim-academy` | `ClaimAcademyPage` | Sim | Logado | Nenhum | claim RPCs (página) | UI login | — |
| `#/permissions` | `PermissionsManagementPage` | Sim | Gym admin | Admin whitelist | `auth.canManageGym` | Alert negado | Permissões salvas localmente |
| `#/student-ai-plans` | `StudentAiPlansPage` | Sim | `tenantRole === student` | Trial aluno | Perfil users | Alert negado | Ignora vínculo só por licença |
| `#/activation`, `#/academy-join` | `AcademyJoinPage` | Sim | Logado/público parcial | — | activation services | — | — |
| `#/activation-success` | `ActivationSuccessPage` | Sim | Pós-ativação | — | — | — | — |
| `#/subscription-status` | `SubscriptionStatusScreen` | Sim | Logado | — | billing | — | — |
| `#/change-plan` | `ChangePlanPage` | Sim | Logado | — | billing | — | — |
| `#/billing` | `BillingPage` | Sim | Logado | Dev permitido | subscription | — | — |
| `#/plans` | `PlansPage` | Sim | Logado | Não em whitelists | — | Pode loader admin/dev | — |
| `#/calendar` | `CalendarPage` | Sim | Logado | Parcial | — | — | — |
| `#/treinos-pre-configurados` | `PreconfiguredWorkoutsPage` | Sim | Logado | Parcial | — | — | — |
| `#/create-default-users` | `CreateDefaultUsersPage` | Sim | Demo env | Guard demo | `demoSeedGuard` | Card aviso | — |
| `#/generator`, `#/analyzer`, `#/smart-meal` | — | — | Legado | Redirect `#/wellness` | — | — | OK |

### 3.2 Rotas **não** registradas (órfãs ou links quebrados)

| URL referenciada | Situação | Comportamento atual |
|------------------|----------|---------------------|
| `#/home` | Usada em `AcademyJoinPage` | **default** → mesma lógica que `#/` |
| `#/painel-master` | Expectativa de produto | **default** → home/admin conforme §3.1 |
| `B2BPage` | Arquivo existe, sem case | Inacessível pelo router |
| `GymFinanceDashboardPage` | Arquivo existe, sem case | Inacessível; tem gate interno se importado |
| Rotas desconhecidas | Qualquer outro path | **default** do switch → home resolver (pode surpreender) |

### 3.3 Layout e chrome

- **`Layout.tsx`:** Header, Sidebar, `TrainingCoachAssistant`, `AccessBlockChecker`, `TrialExpiredChecker`, paywall trial IA, auto-logout 30 min.
- **Sidebar:** Deriva itens de `getAccountType`, `user.gymRole`, `useAuthorizationFlags`, `usePermissions` — **não** usa a mesma lista que `App.tsx`.
- **Sem layouts separados** por área (plataforma, academia, aluno, personal).

---

## 4. Matriz oficial proposta (papéis × produto)

> **Nota:** Papéis abaixo são **dimensões** que podem coexistir; a UI deve usar **contexto ativo** (qual academia / qual hat) validado no servidor. Não substitui decisões de produto marcadas como **PENDENTE**.

Legenda: **Home** = primeira tela após login; **Área** = conjunto de rotas/menus.

| Papel (dimensão) | Home proposta | Áreas permitidas | Restrições | Fonte de verdade desejada |
|------------------|---------------|------------------|------------|---------------------------|
| **A. Super Admin / Master** | `#/platform` (novo) ou `#/platform-provision-company` | Provisionamento tenants, operações globais explícitas, auditoria | Sem acesso automático a dados de aluno como “aluno”; sem herdar menu B2C | `platform_super_admin` RPC + RLS 021-B |
| **B. Platform Developer** | `#/developer` (novo) ou `#/admin-dashboard` técnico | Diagnóstico, métricas, ferramentas concedidas | **Não** herdar Super Admin; lista por `platform_developer` + grants finos | RPC + tabela de escopos **PENDENTE** |
| **C. Admin academia** | `#/gym` dashboard | Alunos, equipe, vagas, config academia, treinos conforme policy | Sem painel master plataforma; escopo **company_id** ativo | `company_memberships` (owner/admin) + RLS |
| **D. Professor / Trainer (academia)** | `#/trainer` ou `#/trainer-workout` | Alunos autorizados, planos, biblioteca | Sem settings globais academia; permissões granulares | membership role + RPC servidor **PENDENTE** migrar de IndexedDB |
| **E. Recepcionista** | `#/reception` **PENDENTE** | Check-in, cadastros limitados | Somente flags explícitas | Idem D |
| **F. Personal Trainer (B2C/B2B)** | `#/professional` | Próprios clientes, treinos | Sem admin academia salvo membership staff separado | `role=professional` + vínculos |
| **G. Aluno vinculado** | `#/` home aluno | Wellness, biblioteca, desafios, calendário, billing próprio | Sem admin/staff; contexto academia para consumo IA | `company_licenses` + RPC aluno |
| **H. Aluno B2C** | `#/` home B2C | Funcionalidades do plano | Assinatura **não** concede admin | `users` billing + RPC consumo B2C |

### 4.1 Contexto ativo (multi-vínculo)

- **Regra:** Uma sessão tem `activeTenantId` (company) e `activeHat` ∈ { platform, gym_staff, trainer, student, personal } escolhidos só entre hats **comprovados** na RPC unificada.
- **Troca de contexto:** UI chama servidor para listar hats; ao trocar, invalida cache e refaz menus/guards.
- **PENDENTE produto:** Ordem de precedência quando usuário abre link deep com hat incompatível (negar vs redirecionar vs oferecer troca).

### 4.2 Mapeamento rotas atuais → área proposta

| Área proposta | Rotas atuais |
|---------------|--------------|
| Plataforma | `platform-provision-company`, partes de `admin-dashboard` |
| Developer | `admin-dashboard` (modo técnico), `create-default-users` (só não-prod) |
| Gym admin | `student-management`, `permissions`, `gym-admin` (deve migrar p/ server), `claim-academy` |
| Trainer | `trainer-workout`, `student-management` (limitado) |
| Aluno | `wellness`, `biblioteca`, `desafios`, `calendar`, `reports`, `analysis` (se produto permitir) |
| Comercial | `premium`, `billing`, `plans`, `change-plan`, `student-ai-plans` |

---

## 5. Arquitetura centralizada recomendada

Proposta avaliativa (não ordem de implementação nesta fase).

### 5.1 Componentes lógicos

1. **`authorizationService`** — única porta: carrega RPC(s), normaliza hats, expõe `AuthorizationSnapshot` (ok, hats, activeContext, errors, platformKnown).
2. **`permissionDefinitions` / `roleDefinitions`** — matriz estática **declarativa** rota → requisito (hat + permission key).
3. **`homeResolver(snapshot)`** — função pura: home por hat prioritário **configurável** (sem hardcode B2C → admin).
4. **Guards reutilizáveis** — compõem: autenticado → snapshot carregado → hat → permission → render ou `AccessDenied`.
5. **Layouts por área** — reduzir condicionais no Sidebar; menu = `deriveNav(snapshot)`.
6. **Tratamentos padrão**
   - Acesso negado: página única com código e CTA (trocar contexto / voltar home).
   - Sessão expirada: limpar cache RPC + redirect `#/login`.
   - RPC falhou: **fail-closed** para rotas sensíveis; home segura read-only **PENDENTE** para rotas aluno.
   - Identidade incompleta: wizard onboarding servidor (claim/join), não IndexedDB.

### 5.2 Estrutura de pastas sugerida

```
src/auth/
  authorizationService.ts      # fetch + cache + merge 017/025 RPCs
  userContextService.ts          # activeTenant + activeHat persistence
  roleDefinitions.ts
  permissionDefinitions.ts
  homeResolver.ts

components/guards/
  AuthenticatedGuard.tsx
  PlatformGuard.tsx
  GymGuard.tsx
  TrainerGuard.tsx
  StudentGuard.tsx
  PermissionGuard.tsx

layouts/
  PlatformLayout.tsx
  DeveloperLayout.tsx
  GymLayout.tsx
  TrainerLayout.tsx
  StudentLayout.tsx

routes/
  routeConfig.ts                 # lista única path → component → guard → layout
  index.ts                       # registerHashRouter
```

### 5.3 Princípios

- **Mesma matriz** para Sidebar e `App.tsx`.
- **Guards no router**, gates nas páginas só como defesa em profundidade.
- **Servidor** valida toda mutação e leitura cross-tenant (RLS já existente; alinhar com hats).
- **IndexedDB** apenas UX offline, nunca `isAdmin`.

### 5.4 Evolução RPC (planejamento, sem SQL nesta fase)

- Unificar `get_platform_authorization_context` (025+) com contrato versionado (`schema_version`).
- Opcional: RPC `resolve_active_context(hat, company_id)` que valida hat **antes** de setar sessão UI.
- Migrar `gym_role_permissions` para tabela tenant-scoped **PENDENTE** priorização.

---

## 6. Conflitos identificados e comportamentos (§7 do briefing)

| # | Caso | Comportamento atual | Risco | Recomendado | Regra | Decisão humana |
|---|------|---------------------|-------|-------------|-------|----------------|
| 1 | `platform_super_admin` + `platform_developer` | `isDeveloper` ativa whitelist restrita; home dev → AdminDashboard | Super admin perde rotas e menu completo | Separar hats: super admin **não** passa por dev whitelist unless hat=developer | Precedência por **hat ativo**, não por flag booleana | Prioridade hat default quando ambos? |
| 2 | `role=professional` + `gym_role=admin` | `getAccountType` → USER_PERSONAL; `useAuthorizationFlags` pode dar `canManageGym` | Menus de personal vs admin inconsistentes | Dois hats: `personal` e `gym_admin`; home conforme hat ativo | Não usar `getAccountType` único | Admin academia que é personal: qual home default? |
| 3 | Múltiplos vínculos academia + personal | `ActiveCompanyContext` escolhe company; permissões misturam membership + `users.gymRole` | Dados de tenant errado no consumo IA | Snapshot lista hats; troca explícita; queries sempre com `company_id` | Servidor valida vínculo em cada RPC | UI multi-academia: selector sempre visível? |
| 4 | Aluno B2C assinatura ativa | `#/` → `AdminDashboardPage` se plano ativo | **Privilégio administrativo aparente** | Home B2C sempre `HomePage`; billing em `#/billing` | Assinatura ≠ staff | Confirmar remoção regra App.tsx L947–957 |
| 5 | `gym_role=trainer` | Sidebar menu trainer; `usePermissions` pode dar view students | Acesso URL admin se não bloqueado App | Guard `TrainerHat` + permissões servidor | Trainer ≠ admin | — |
| 6 | Sem `gym_id` | Admin dashboard usa `'default-gym'` ou ActiveCompany | Dados incorretos / vazamento lógico | Bloquear staff sem `company_id` resolvido | Fail-closed | Fallback `default-gym` ainda necessário legado? |
| 7 | RPC indisponível | `platformKnown=false` → negar flags; `usePermissions` sem super admin; **GymAdmin** abre | Super admin vê “acesso negado” no dashboard mas gym-admin local | Rotas sensíveis: deny; exibir erro recovery; **não** abrir painéis locais | Fail-closed consistente | Mensagem UX e retry? |
| 8 | IndexedDB logado sem Supabase | `isLoggedIn=true`; RPC falha | Falso staff / dados locais | Exigir sessão Supabase para rotas além de demo offline | Demo flag separado | Manter login local só em dev? |
| 9 | Vínculo removido/suspenso | Links RPC vazios; legacy `academyId` pode manter enquete/trial | Aluno fantasma | Invalidar sessão hat; redirect join; negar consumo (já em academy_consume) | Servidor manda | Grace period? |
| 10 | URL administrativa direta | Muitas rotas só com gate página ou nenhum (`gym-admin`) | Bypass menu | Router guard obrigatório | Deny before render | — |

**Aluno + rota admin em App.tsx:** retorna `PageLoader` **sem** mudar hash — UX travada; não é deny seguro se outro bug liberar render.

---

## 7. Segurança (camadas)

| Camada | Exemplos atuais | Suficiente? |
|--------|-----------------|-------------|
| Ocultar menu | Sidebar `show`, filtros | **Não** |
| Guard router | `App.tsx` whitelists parciais | **Parcial** |
| Gate página | `AdminDashboardPage`, `StudentManagement`, `PlatformProvision` | **Parcial** — inconsistência |
| Serviços cliente | Checks em `usageLimitService`, academy access | Apoio; não substitui RLS |
| Supabase RLS/RPC | `platform_admin_roles` sem SELECT user; consume RPCs | **Autoridade** para dados cloud |
| Multi-tenant | `company_id` em 025+ | Depende migrations aplicadas no ambiente |

### 7.1 Páginas sensíveis (auditoria)

| Página | Proteção real hoje | GAP |
|--------|-------------------|-----|
| `GymAdminPage` | Nenhuma RPC; dados `gymConfigService` local | Qualquer logado; **não** é isolamento tenant |
| `AdminDashboardPage` | `usePermissions` (fail se não admin) | URL direta antes de RPC OK; consultas dev a `companies` dependem RLS real |
| `PlatformProvisionCompanyPage` | `isPlatformSuperAdmin` + RPC provision (026+) | RPC pode não existir no Hosted |
| `PermissionsManagementPage` | `canManageGym`; grava IndexedDB | Alteração afeta todos trainers **no browser** |
| `ProfessionalDashboardPage` | Nenhum | Aluno bloqueado só no App (loader) |
| Operações em `studentManagementService` | Variável; assumir filtros por gym | Revisar em fase implementação com RLS |

### 7.2 localStorage / IndexedDB como prova de acesso

- `fitcoach.device.info`, flags landing/survey, `ACTIVE_COMPANY_STORAGE_KEY`, `gym_role_permissions`, gym branding config — **não** devem gates administrativos.
- Login `dev123` — apenas demonstração; deve estar **desabilitado** em produção (**PENDENTE** política).

### 7.3 Classificação de riscos

| ID | Risco | Severidade | Probabilidade |
|----|-------|------------|---------------|
| R1 | `#/gym-admin` sem guard RPC | Alta | Alta |
| R2 | B2C pago roteado para AdminDashboard | Média | Alta |
| R3 | Divergência aluno App vs Sidebar | Média | Média |
| R4 | Permissões trainer só no cliente | Alta | Média |
| R5 | Drift RPC 017 vs 025 no Hosted | Alta | Média (evidência em ambientes parciais) |
| R6 | Super admin bloqueado por fail-closed enquanto gym-admin local abre | Alta | Média |
| R7 | Deep link rota default → painel errado | Média | Alta |
| R8 | IndexedDB session como logado | Média | Baixa prod / Alta dev |

---

## 8. Plano incremental de implementação

Cada fase: implementação **futura** (após aprovação humana deste documento).

### Fase 048.1 — Inventário congelado e feature flags

- **Objetivo:** Baseline de testes manuais/automáticos sem mudar comportamento.
- **Arquivos:** `docs/audits/*` (este doc), possíveis snapshots de `routeConfig` esboço.
- **Dependências:** Nenhuma.
- **Riscos:** Baixo.
- **Testes:** Smoke rotas por perfil mock.
- **Aceite:** Matriz de testes §9 executável.
- **Rollback:** N/A.

### Fase 048.2 — `authorizationService` + snapshot único

- **Objetivo:** Centralizar RPC + links; expor hooks finos (`useAuthorizationSnapshot`).
- **Arquivos:** novo `src/auth/*`, adaptar `usePlatformAuthorization`, `ActiveCompanyContext`.
- **Dependências:** RPC 025+ no staging (**verificar** Hosted).
- **Riscos:** Regressão loading; mitigar com compat 017.
- **Testes:** `services/__tests__/` mocks RPC.
- **Aceite:** Uma chamada orquestrada por sessão; `platformKnown` documentado.
- **Rollback:** Feature flag `VITE_AUTH_V2=false`.

### Fase 048.3 — `routeConfig` + guards

- **Objetivo:** Substituir switch/guards dispersos em `App.tsx`.
- **Arquivos:** `App.tsx`, `routes/routeConfig.ts`, `components/guards/*`.
- **Dependências:** 048.2.
- **Riscos:** Loops redirect; trial/enquete.
- **Testes:** E2E rotas proibidas por perfil.
- **Aceite:** Nenhuma rota admin sem guard; aluno deny explícito.
- **Rollback:** Flag roteador v1.

### Fase 048.4 — `homeResolver` + correção B2C/admin

- **Objetivo:** Homes por hat; remover B2C → AdminDashboard.
- **Arquivos:** `App.tsx` default case, `HomePage`, `AdminDashboardPage`.
- **Dependências:** 048.3.
- **Riscos:** Usuários existentes acostumados com dashboard.
- **Testes:** Perfil H/G na matriz §9.
- **Aceite:** B2C pago permanece aluno.
- **Rollback:** Flag home legacy.

### Fase 048.5 — Menus derivados da matriz

- **Objetivo:** Sidebar única fonte com `deriveNav`.
- **Arquivos:** `Sidebar.tsx`, layouts opcionais.
- **Dependências:** 048.3.
- **Riscos:** Baixo.
- **Testes:** Snapshot menu por hat.
- **Aceite:** Menu ≡ guards.

### Fase 048.6 — Hardening páginas críticas

- **Objetivo:** `GymAdminPage` exige gym staff RPC; permissions server-side **ou** mínimo fail-closed.
- **Arquivos:** `GymAdminPage`, `permissionsService`, migrations **futuras** (fora escopo até aprovação).
- **Dependências:** RLS revisada.
- **Riscos:** Alto sem SQL — coordenar com DBA.
- **Testes:** Pen test URLs admin.
- **Aceite:** R1/R4 mitigados.
- **Rollback:** Manter read-only local gym config atrás de flag dev.

### Fase 048.7 — Context switch multi-tenant

- **Objetivo:** UI troca academia/hat com validação servidor.
- **Arquivos:** `userContextService`, Header, consumo IA.
- **Dependências:** 025+ estável.
- **Testes:** Dois vínculos sem mistura dados.
- **Aceite:** Caso 3 da §6.
- **Rollback:** Single company automático.

### Preservação obrigatória

Contas, vínculos, histórico treinos, assinaturas Stripe/Cakto, permissões válidas no servidor, módulo nutrição residual (redirect wellness), BYOK.

**Sem migração de dados** salvo necessidade demonstrada (ex.: mover `gym_role_permissions` → Postgres).

---

## 9. Matriz de testes (planejamento)

| ID | Cenário | Passos | Resultado esperado |
|----|---------|--------|-------------------|
| T01 | Super admin home | Login admin123 com RPC OK | Home plataforma/provision; menu master |
| T02 | Developer sem super | Só `platform_developer` | Painel técnico; **sem** provision |
| T03 | Super + developer | Ambos papéis | Hat default conforme decisão §6.1 |
| T04 | Gym admin | `gym_role=admin` + membership | `#/gym` ou student-management; sem platform provision |
| T05 | Trainer | gym_role trainer | trainer-workout; negado permissions |
| T06 | Recepcionista | gym_role receptionist | Rotas limitadas conforme matriz |
| T07 | Personal | role professional | professional; sem gym-admin |
| T08 | Aluno vinculado | licença ativa | Home aluno; negado admin-dashboard URL |
| T09 | Aluno B2C trial | individual sem tenant | Home B2C; sem admin |
| T10 | Aluno B2C pago | subscription active | **Home B2C** (pós 048.4); billing OK |
| T11 | URL `#/gym-admin` aluno | Digitar hash | Deny / redirect; não loader infinito |
| T12 | URL `#/platform-provision-company` trainer | Digitar hash | Acesso negado |
| T13 | RPC falha | Simular erro RPC | Admin fail-closed; rotas aluno **PENDENTE** política |
| T14 | Multi vínculo | 2 companies | Troca contexto; dados isolados |
| T15 | Vínculo revogado | Licença suspensa | Perda acesso; CTA rejoin |
| T16 | Sessão expirada | Auth logout | Redirect login; admin inacessível |
| T17 | Menu vs rota | Comparar sidebar | Mesmo conjunto permitido |
| T18 | Rota inválida `#/foo` | Navegar | 404/fallback amigável |
| T19 | dev123 local | Login IndexedDB | Sem privilégios plataforma; demo isolado |
| T20 | Sessão IndexedDB sem Supabase | Offline user | Sem rotas cloud admin |

---

## 10. Critérios de conclusão da FASE 048 (esta auditoria)

- [x] Rotas relevantes inventariadas (§3)
- [x] Fontes de autorização identificadas (§2)
- [x] Conflitos entre papéis documentados (§6)
- [x] Matriz proposta consistente com multi-vínculo (§4)
- [x] Arquitetura futura especificada (§5)
- [x] Riscos classificados (§7.3)
- [x] Decisões pendentes explicitadas (tabelas §4, §6)
- [x] Nenhum código ou recurso remoto alterado nesta fase

---

## 11. Decisões pendentes (aprovação humana)

1. **Home default** com super_admin + developer simultâneos.
2. **B2C pago:** confirmar remoção de redirecionamento para `AdminDashboardPage`.
3. **Política fail-closed RPC:** aluno pode usar app offline/read-only ou bloqueio total?
4. **Login dev123 / IndexedDB** em produção: proibir ou isolar rota demo?
5. **GymAdminPage:** descontinuar config local vs reescrever sobre `companies` server-side?
6. **Permissões trainer/recepção:** prazo para persistência em Supabase por tenant?
7. **Rotas órfãs:** integrar `GymFinanceDashboardPage` / `B2BPage` ou remover em fase própria?
8. **Nome/URL painel master:** manter `#/platform-provision-company` vs alias `#/painel-master`?
9. **Drift migrations:** ordem mínima Hosted para auth (017 apenas vs 025+) antes de refactor frontend.
10. **Hat `professional` + `gym_admin`:** UI de troca obrigatória ou preferência memorizada?

---

## 12. Arquivos prováveis na implementação futura

| Prioridade | Arquivos |
|------------|----------|
| P0 | `App.tsx`, `components/layout/Sidebar.tsx`, `hooks/usePermissions.ts`, `hooks/usePlatformAuthorization.ts`, `hooks/useAuthorizationFlags.ts`, `services/platformAuthorizationService.ts` |
| P0 | `pages/GymAdminPage.tsx`, `pages/AdminDashboardPage.tsx`, `pages/PlatformProvisionCompanyPage.tsx` |
| P1 | `context/ActiveCompanyContext.tsx`, `hooks/useAcademyLinkedStudent.ts`, `utils/accountType.ts`, `utils/developerUtils.ts` |
| P1 | `pages/LoginPage.tsx`, `context/UserContext.tsx`, `services/permissionsService.ts` |
| P2 | `components/layout/Layout.tsx`, páginas staff/aluno listadas em §3 |
| P2 | Novos: `src/auth/*`, `src/routes/*`, `src/layouts/*`, `components/guards/*` |
| SQL (fase separada, aprovação) | `supabase/migrations/025+` alinhamento Hosted, eventual tabela permissões tenant |

---

## 13. Referências de código (evidências)

- Roteamento e guards: `App.tsx` (publicRoutes, developerAllowedRoutes, adminAllowedRoutes, `renderPage` default).
- RPC base: `supabase/migrations/017_platform_authorization_foundation.sql`.
- RPC estendida: `supabase/migrations/025_multi_tenant_usage_and_platform_links.sql` (`get_platform_authorization_context` com vínculos).
- Flags UI: `hooks/useAuthorizationFlags.ts`.
- `GymAdminPage` sem verificação de papel: `pages/GymAdminPage.tsx` (carrega `loadGymConfig()` direto).

---

**Próxima fase sugerida:** **FASE 049 — Implementação controlada** começando por 048.2–048.4 (serviço de autorização + roteador + homeResolver), com staging validando RPC 025+ e matriz de testes §9 automatizada onde possível (`services/__tests__/`).

---

*Documento gerado em modo READ-ONLY. Nenhum arquivo de aplicação, migration ou ambiente Hosted foi modificado.*