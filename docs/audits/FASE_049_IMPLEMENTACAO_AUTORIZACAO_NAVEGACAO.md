# FASE 049 — Implementação incremental da autorização e navegação

**Status geral:** **049-A/B/C/D/E concluídas** — aguardando aprovação para fases posteriores  
**Referência:** `docs/audits/FASE_048_ARQUITETURA_PAPEIS_E_PAINÉIS.md` (intacto)  
**Limites:** Sem SQL Hosted, migrations, deploy, commit ou alteração remota (conforme briefing Fase 049)

---

## Registro de execução por subfase

| Subfase | Descrição | Status |
|---------|-----------|--------|
| **049-A** | Dez decisões humanas (seção 11 da Fase 048) | **Aprovada** (2025-12-04) |
| **049-B** | `authorizationService` central | **Concluída** |
| **049-C** | `routeConfig` + guards | **Concluída** — ver `FASE_049C_ROTAS_E_GUARDS.md` |
| 049-D | `homeResolver` | **Concluída** — ver `FASE_049D_HOME_RESOLVER.md` |
| 049-E | Integração App / Sidebar / páginas | **Concluída** — ver `FASE_049E_INTEGRACAO.md` |

---

# PARTE 1 — FASE 049-A: Registro das dez decisões humanas

Fonte: **§11** de `FASE_048_ARQUITETURA_PAPEIS_E_PAINÉIS.md` (itens 1–10, transcrição fiel abaixo).

> **Aviso:** Recomendações neste documento são **técnicas**, não decisões aprovadas. Implementação (049-B em diante) depende de preenchimento do campo **Aprovação humana**.

---

## DEC-049-01

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-01 |
| **Questão original** | **Home default** com super_admin + developer simultâneos. |
| **Contexto técnico** | `platform_admin_roles` permite ambos os papéis ativos. `App.tsx` define `isDeveloper` antes de rotas e usa `developerAllowedRoutes` restrita (`/`, `/admin-dashboard`, `/billing`, `/perfil`, `/platform-provision-company`), bloqueando outras rotas com `PageLoader` mesmo se `isPlatformSuperAdmin` for verdadeiro. No `default` de `renderPage`, `if (isDeveloper)` retorna `AdminDashboardPage` antes de lógica de super admin. `useAuthorizationFlags` trata super admin em `canManageGym` e developer em `canPlatformOperations` separadamente. |
| **Problema** | Conta com os dois papéis pode ver menu/guards de **developer limitado** e perder rotas de master; home sempre dashboard técnico, não painel de provisionamento. UX e segurança percebida divergem do papel de Super Admin. |
| **Alternativas** | **A)** Precedência fixa: super admin sempre vence (ignora whitelist dev). **B)** Precedência fixa: developer sempre vence (status quo parcial). **C)** **Hat ativo** escolhido na sessão (`platform_master` vs `platform_technical`) com home e guards por hat. **D)** Dois logins proibidos na mesma sessão — forçar contas separadas. |
| **Recomendação** | **C)** Hat ativo com default **super admin** quando ambos existirem (operações de negócio > ferramentas técnicas), e UI explícita para alternar para modo developer sem herdar privilégios cruzados automaticamente. Evita que whitelist de dev corte super admin. |
| **Impacto** | `App.tsx` (developerAllowedRoutes, home default), futuro `homeResolver`, `Sidebar` (menu dev vs master), `PlatformProvisionCompanyPage` vs `AdminDashboardPage`. Usuários: contas bootstrap (ex. admin123 com ambos papéis). |
| **Risco** | **Segurança:** médio — confusão de escopo se hats misturarem dados. **Compatibilidade:** alto para quem já usa só developer. **Operação:** baixo se default for master e troca for visível. |
| **Status** | APROVADA |
| **Aprovação humana** | Hat ativo; padrão Super Admin; alternância explícita Master ↔ Técnico |

---

## DEC-049-02

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-02 |
| **Questão original** | **B2C pago:** confirmar remoção de redirecionamento para `AdminDashboardPage`. |
| **Contexto técnico** | Em `App.tsx`, `renderPage` no `case '/'` / `default`: se `getAccountType(user) === 'USER_B2C'` e `subscriptionStatus === 'active'` com `planType !== 'free'`, renderiza `AdminDashboardPage` em vez de `HomePage`. `AdminDashboardPage` exige `permissions.canViewAllData \|\| permissions.canManageGymSettings` — B2C pago geralmente falha no gate e vê “Acesso Negado”, mas a **intenção de roteamento** trata pago como administrativo. Briefing Fase 049 regra 13: assinatura B2C ≠ privilégio admin. |
| **Problema** | Violação do modelo de produto; UX confusa (home admin negada); risco de regressões se permissões B2C forem alteradas e abrirem dashboard. |
| **Alternativas** | **A)** Remover bloco B2C→AdminDashboard; home sempre `HomePage` para B2C. **B)** Manter redirecionamento mas renomear dashboard para “hub comercial” (não admin). **C)** Redirecionar só para `#/billing` ou `#/premium`. |
| **Recomendação** | **A)** Remoção no `homeResolver` / `App.tsx`; benefícios de plano via billing, wellness, limites IA — sem `AdminDashboardPage`. |
| **Impacto** | `App.tsx`, `homeResolver`, possivelmente onboarding pós-compra. Usuários B2C pagos; marketing que assumia “dashboard”. |
| **Risco** | **Segurança:** alto se mantido (superfície admin). **Compatibilidade:** médio — usuários que se acostumaram à URL `#/` como dashboard. **Operação:** baixo após comunicação. |
| **Status** | APROVADA |
| **Aprovação humana** | B2C pago permanece na área do aluno (remover redirect para AdminDashboard na 049-D/E) |

---

## DEC-049-03

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-03 |
| **Questão original** | **Política fail-closed RPC:** aluno pode usar app offline/read-only ou bloqueio total? |
| **Contexto técnico** | `usePlatformAuthorization`: `platformKnown = ready && ctx.ok`. RPC erro → `EMPTY_PLATFORM_AUTH` / `code: RPC_ERROR`. `useAuthorizationFlags` fail-closed para flags globais. Porém `isLoggedIn` pode ser true via IndexedDB; rotas aluno/wellness ainda renderizam; `usageLimitService.checkVoiceUsage` tem fail-open documentado em AGENTS.md. Aluno sem RPC pode misturar legacy `tenantRole` + links vazios. |
| **Problema** | Sem política única: admin negado mas aluno navega; ou bloqueio total frustra uso legítimo com rede instável; fail-open em voz contradiz fail-closed de navegação. |
| **Alternativas** | **A)** **Fail-closed total** após timeout RPC para qualquer rota privada (tela erro + retry). **B)** Fail-closed só rotas **sensíveis** (admin, platform, gym-admin); rotas aluno consumo local/IA com banner “modo limitado”. **C)** Fail-closed staff; aluno permite cache de vínculo **somente** se último snapshot RPC &lt; TTL e sessão Supabase válida. |
| **Recomendação** | **B)** alinhado a Fase 048 §5 (rotas sensíveis deny); rotas aluno com dados já no dispositivo e sem mutações admin — com **bloqueio de consumo IA** até RPC OK. Staff sempre fail-closed. |
| **Impacto** | `authorizationService`, guards, `Layout`, trial/consumo IA, `ActiveCompanyContext`. Todos os perfis em falha de rede. |
| **Risco** | **Segurança:** alto se fail-open amplo. **UX:** médio em offline. **Operação:** depende de mensagens claras e retry. |
| **Status** | APROVADA |
| **Aprovação humana** | Fail-closed em rotas sensíveis; área aluno limitada + aviso; IA bloqueada sem RPC OK |

---

## DEC-049-04

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-04 |
| **Questão original** | **Login dev123 / IndexedDB** em produção: proibir ou isolar rota demo? |
| **Contexto técnico** | `LoginPage.tsx`: credenciais `dev` / `dev123` / `Desenvolvedor` + senha `dev123` criam usuário sintético em IndexedDB (`id: 'dev123'`). `App.tsx` fallback `getCurrentUsername()` marca `isLoggedIn` sem Supabase. `createDefaultUsers.ts` / `#/create-default-users` guarded por `isDemoSeedEnvironmentAllowed()`. Comentário no login: não concede `platform_developer` sem RPC. |
| **Problema** | Em produção, sessão “logada” sem auth cloud abre superfície local (`GymAdminPage` local, permissões IndexedDB); confunde suporte (“sou dev mas dashboard negado”). |
| **Alternativas** | **A)** Proibir totalmente fora de `import.meta.env.DEV` ou flag explícita. **B)** Manter rota isolada `#/demo` com Layout reduzido e sem rotas admin/cloud. **C)** Manter login mas exigir Supabase também (dual). |
| **Recomendação** | **A)** em produção; **B)** opcional em staging com banner “DEMO LOCAL”. Nunca tratar IndexedDB como `isAuthenticated` para guards admin. |
| **Impacto** | `LoginPage`, `App.tsx` checkLogin, `databaseService`, demo seed page, testes manuais de campo. |
| **Risco** | **Segurança:** alto se login local em prod. **Compatibilidade:** demos e treinamentos offline. |
| **Status** | APROVADA |
| **Aprovação humana** | dev123 proibido em produção; demo isolada em dev/staging |

---

## DEC-049-05

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-05 |
| **Questão original** | **GymAdminPage:** descontinuar config local vs reescrever sobre `companies` server-side? |
| **Contexto técnico** | `GymAdminPage.tsx` não chama RPC nem `useAuthorizationFlags`; usa `loadGymConfig()` / `gymConfigService` (persistência local). Rota `#/gym-admin` em `adminAllowedRoutes` para staff mas **sem gate na página**. Fase 048 classifica risco R1. Modelo alvo multi-tenant usa `companies` + memberships (025+). |
| **Problema** | Página administrativa sem autorização real; branding/QR não reflete tenant cloud; divergência entre academias reais e config local. |
| **Alternativas** | **A)** **Fail-closed imediato (049-E):** guard gym staff + manter UI local só se RPC staff OK (dados ainda locais — débito técnico). **B)** Reescrever leitura/escrita via APIs/`companies` (exige backend — fora do escopo sem migration). **C)** Fundir em `AdminDashboardPage` / settings academia e deprecar rota. **D)** Modo somente leitura marketing até backend pronto. |
| **Recomendação** | **A)** na Fase 049-E (guard obrigatório, fail-closed); **B)** planejar fase SQL separada documentada; marcar página como **legado** no UI. Não deixar rota aberta sem guard. |
| **Impacto** | `GymAdminPage`, `gymConfigService`, `GymBrandingProvider`, Sidebar, `App.tsx`. Admins academia; alunos não devem acessar. |
| **Risco** | **Segurança:** crítico até guard. **Produto:** médio se branding local for usado em demo. **Backend:** B exige migrations/RLS — não executar na 049 sem aprovação SQL. |
| **Status** | APROVADA |
| **Aprovação humana** | Guard fail-closed na 049-E; reescrita server-side em fase própria |

---

## DEC-049-06

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-06 |
| **Questão original** | **Permissões trainer/recepção:** prazo para persistência em Supabase por tenant? |
| **Contexto técnico** | `permissionsService.ts`: chave `gym_role_permissions` em app settings / IndexedDB. `PermissionsManagementPage` grava localmente; `usePermissions` lê para trainer/receptionist. Qualquer admin no browser pode alterar; não há enforcement servidor para rotas. Fase 049 limita alteração SQL. |
| **Problema** | Permissões de staff não são autoritativas; discrepância entre dispositivos; não escala multi-tenant. |
| **Alternativas** | **A)** **049:** manter local mas guards usam apenas **defaults server-derived** (membership role) + deny admin flags; página permissions só afeta UX até SQL. **B)** Prazo fixo: migration tenant ACL na Fase 050+. **C)** Remover página permissions até existir backend. |
| **Recomendação** | **A)** na 049 com documentação de débito; **B)** aprovar cronograma (ex. “antes de GA multi-academia”); defaults por `staffRoleAtCompany` até tabela existir. |
| **Impacto** | `usePermissions`, `PermissionsManagementPage`, `TrainerWorkoutPage`, `StudentManagementPage`. Trainers e recepcionistas; admins que configuram permissões. |
| **Risco** | **Segurança:** médio-alto — UI pode mostrar mais que servidor permite se serviços não filtrarem. **Operação:** sem SQL, limitação consciente. |
| **Status** | APROVADA COM RESSALVA |
| **Aprovação humana** | Defaults por membership; local só UX; backend em fase própria |

---

## DEC-049-07

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-07 |
| **Questão original** | **Rotas órfãs:** integrar `GymFinanceDashboardPage` / `B2BPage` ou remover em fase própria? |
| **Contexto técnico** | `App.tsx` não importa `B2BPage` nem `GymFinanceDashboardPage`. Fase 036 e 048 listam órfãs. `GymFinanceDashboardPage` tem gate `usePermissions` interno. `B2BPage` tem dívida tsc (`lucide-react`). Links externos de vendas usam URL Vercel na Sidebar. |
| **Problema** | Código morto confunde implementação 049; reintegrar sem decisão pode expandir escopo ou duplicar `AdminDashboardPage` / vendas. |
| **Alternativas** | **A)** Integrar na matriz 049-C com rotas e guards (finance → gym admin/dev; B2B → público ou comercial). **B)** Adiar fase própria; não incluir em `routeConfig`. **C)** Remover arquivos (fora escopo “não remover funcionalidades” sem análise — preferir B). |
| **Recomendação** | **B)** para Fase 049; documentar em `routeConfig` como **não registradas**; fase comercial posterior. Se integrar finance, exigir DEC sobre quem acessa (admin vs platform). |
| **Impacto** | `routeConfig`, Sidebar, possíveis deps `lucide-react`. Produto comercial B2B. |
| **Risco** | **Baixo** se adiado. **Escopo:** alto se integrar agora. |
| **Status** | APROVADA |
| **Aprovação humana** | Adiar GymFinanceDashboardPage e B2BPage |

---

## DEC-049-08

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-08 |
| **Questão original** | **Nome/URL painel master:** manter `#/platform-provision-company` vs alias `#/painel-master`? |
| **Contexto técnico** | Painel master implementado em `PlatformProvisionCompanyPage` na rota `#/platform-provision-company`. `AdminDashboardPage` linka para essa hash. Usuários e docs às vezes buscam `#/painel-master` (cai em `default` → home resolver). |
| **Problema** | URLs incorretas geram experiência errada sem 404 claro; suporte e marketing usam nomes diferentes. |
| **Alternativas** | **A)** Manter apenas `#/platform-provision-company`. **B)** Adicionar alias `#/painel-master` → mesmo componente + guard super admin. **C)** Renomear canônico para `#/painel-master` com redirect do antigo. |
| **Recomendação** | **B)** alias com redirect transparente e entrada na matriz de rotas; canônico permanece `platform-provision-company` para links estáveis no código até deprecação explícita. |
| **Impacto** | `routeConfig`, `App.tsx`, links em `AdminDashboardPage`, documentação operacional. Super admins. |
| **Risco** | **Baixo** (roteamento). **SEO/bookmarks:** alias melhora UX. |
| **Status** | APROVADA |
| **Aprovação humana** | Alias `#/painel-master`; canônica `#/platform-provision-company` |

---

## DEC-049-09

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-09 |
| **Questão original** | **Drift migrations:** ordem mínima Hosted para auth (017 apenas vs 025+) antes de refactor frontend. |
| **Contexto técnico** | `017_platform_authorization_foundation.sql`: RPC sem `company_licenses` / `company_memberships`. `025_multi_tenant_usage_and_platform_links.sql`: estende RPC e adiciona `get_user_company_links`. Cliente (`platformAuthorizationService.parseRpcData`, `ActiveCompanyContext`, `usePermissions` com `isCompanyAdminFromContext`) espera campos 025+. Ambientes só com 017: vínculos vazios, `get_user_company_links` pode falhar se RPC/tabela ausente. Briefing: não presumir Hosted = repo. |
| **Problema** | Refactor frontend pode assumir multi-tenant completo e quebrar ou fail-closed em produção parcialmente migrada. |
| **Alternativas** | **A)** Implementar **camada compat** 017/025: detectar ausência de arrays no JSON e degradar para perfil `users` + RPC links opcional. **B)** Exigir 025+ no Hosted **antes** de deploy 049 (gate operacional). **C)** Feature flag `VITE_AUTH_SCHEMA_MIN=17|25`. |
| **Recomendação (original)** | Compat layer 017/025 (substituída pela deliberação humana). |
| **Deliberação aprovada** | **Não** presumir compatibilidade entre RPC 017 e 025+. Isolar contratos (`platformRpcContracts.ts`); incompatibilidade = falha segura; validação staging em fase específica. |
| **Impacto** | `authorizationService`, `userCompanyLinksService`, todos guards. Dev/staging/prod com drift. |
| **Risco** | **Alto** sem compat. **Operação:** exige checklist Hosted sem executar SQL nesta fase. |
| **Status** | APROVADA (reformulada) |
| **Aprovação humana** | Contratos isolados; sem camada de compat presumida; fail-safe |

---

## DEC-049-10

| Campo | Conteúdo |
|-------|----------|
| **ID** | DEC-049-10 |
| **Questão original** | **Hat `professional` + `gym_admin`:** UI de troca obrigatória ou preferência memorizada? |
| **Contexto técnico** | `getAccountType`: `role === 'professional'` ou `gym_role === 'trainer'` → `USER_PERSONAL`; `gym_role === 'student'` → `USER_GYM`; senão `USER_B2C`. Admin academia tipicamente `gym_role === 'admin'` sem `professional` — mas combinação possível. `usePermissions` pode dar admin via `isCompanyAdminFromContext` enquanto Sidebar usa `USER_PERSONAL` ou menus admin conflitantes. Fase 048 §4.1: contexto ativo multi-vínculo. `ActiveCompanyContext` persiste `ACTIVE_COMPANY_STORAGE_KEY` mas não “hat”. |
| **Problema** | Mistura menus personal vs gym admin; home incorreta; mutações no tenant errado. |
| **Alternativas** | **A)** **Troca obrigatória** no login quando múltiplos hats detectados (modal). **B)** Preferência memorizada por usuário (`localStorage` hat + companyId) com revalidação RPC a cada sessão. **C)** Rotas separadas (`#/professional` vs `#/gym`) sem troca — usuário usa bookmarks. |
| **Recomendação** | **B)** com validação servidor ao restaurar preferência; se hat inválido, forçar modal (**A** fallback). Integrar com `userContextService` na 049-B. |
| **Impacto** | `homeResolver`, Sidebar, Header selector, `getAccountType` (substituído por snapshot), personal + admins. |
| **Risco** | **Segurança:** médio se preferência local for confiada sem RPC. **UX:** melhor com troca clara. |
| **Status** | APROVADA |
| **Aprovação humana** | Preferência memorizada + revalidação RPC + modal se hat inválida |

---

## Conferência da lista orientativa (§2.3 do briefing 049)

| Assunto exigido na conferência | Decisão(ões) correspondente(s) |
|-------------------------------|--------------------------------|
| Precedência `platform_super_admin` e `platform_developer` | DEC-049-01 |
| Comportamento quando RPC falhar | DEC-049-03 |
| Destino `dev123` em produção | DEC-049-04 |
| Futuro `GymAdminPage` | DEC-049-05 |
| Permissões professor/recepcionista no servidor | DEC-049-06 |
| Compatibilidade RPC 017 vs 025+ | DEC-049-09 |
| B2C com assinatura ativa | DEC-049-02 |
| Separação papel global / academia / profissional | DEC-049-01, DEC-049-10 (e matriz 049-D após aprovação) |
| Contexto ativo com múltiplos vínculos | DEC-049-10, DEC-049-09 |
| Demais itens §11 Fase 048 | DEC-049-07, DEC-049-08 |

---

## Critério de encerramento 049-A

- [x] Seção 11 da Fase 048 lida integralmente (10 itens confirmados).
- [x] Dez registros DEC-049-01 … DEC-049-10 com campos obrigatórios.
- [x] Recomendações técnicas sem confundir com aprovação.
- [x] Aprovação humana registrada (2025-12-04).

**Próximo passo:** fases posteriores (ex. hardening SQL, GymAdmin server-side) — **aguardando autorização explícita**.

---

# PARTE 5 — FASE 049-E (resumo)

- `AuthorizationProvider` + `AppAuthenticatedPages` + `PermissionGuard` em todas as rotas autenticadas do Layout
- Sidebar: `deriveSidebarNav` (matriz = menu)
- `HatContextSwitcher` no Header (DEC-049-01/10)
- Removido B2C pago → `AdminDashboardPage` e whitelists dev/admin do `App.tsx`
- Testes 049: **75/75** | Build OK

---

# PARTE 4 — FASE 049-D (resumo)

- Resolvedor: `auth/homeResolver.ts` + `auth/homeResolverTypes.ts`
- Função: `resolveHomeDestination` (sessão → RPC → flags → hat → path)
- DEC-049-01/02/03/10 refletidas nos testes; comercial ignorado
- Testes: `homeResolver.test.ts` (23 casos) + regressão 049-B/C
- `App.tsx` / Sidebar: **não alterados**

---

# PARTE 3 — FASE 049-C (resumo)

- Matriz: `routes/routeConfig.ts` + `evaluateRouteAccess.ts`
- Guards: `components/guards/*` (não wired em `App.tsx`)
- Hardening: revalidação `isPlatformSuperAdmin` / `isPlatformDeveloper`; timeout 10s RPC; whitelist de hats no storage
- Testes: `routeAccessMatrix.test.ts` (16) + `authorizationSnapshot.test.ts` (10) = 27 pass
- Build: OK | Hosted/SQL/deploy/commit: intocados

---

# PARTE 2 — FASE 049-B: Relatório técnico

## Regras definitivas aplicadas no código novo

| DEC | Implementação em 049-B |
|-----|------------------------|
| 01 | `pickDefaultHat` prioriza `platform_master`; `deriveAvailableHats` expõe Master e Técnico; preferência em `userContextService` |
| 03 | `sensitiveAccessAllowed`, `studentArea.limitedMode`, `aiBlocked` no snapshot |
| 04 | `sessionTrust === 'local_demo'` → sem privilégios sensíveis |
| 06 | `computeNormalizedFlags` usa membership/RPC; não lê `permissionsService` |
| 09 | `parseFoundation017Rpc` / `parseMultiTenant025Rpc` separados; 017 não chama `get_user_company_links` |
| 10 | `resolveActiveHatFromPreference` + `hatInvalid` |

## Arquitetura implementada

Módulo **`auth/`** (raiz do repo, alinhado a `services/` / `hooks/`):

| Arquivo | Função |
|---------|--------|
| `auth/authorizationTypes.ts` | Estados de ciclo de vida, snapshot, flags normalizadas |
| `auth/platformRpcContracts.ts` | Classificação e parsers **isolados** 017 vs 025+ |
| `auth/roleDefinitions.ts` | Hats disponíveis, default, company ativa |
| `auth/permissionDefinitions.ts` | Flags normalizadas + lista de rotas sensíveis (ref. 049-C) |
| `auth/userContextService.ts` | Persistência de hat (UX) e classificação `sessionTrust` |
| `auth/authorizationService.ts` | `refreshAuthorizationSnapshot`, cache, fail-closed |
| `auth/index.ts` | Reexportações |
| `hooks/useAuthorizationSnapshot.ts` | Hook React para adoção gradual |

**Mecanismos legados mantidos** (sem remoção): `usePlatformAuthorization`, `useAuthorizationFlags`, `usePermissions`, `getAccountType`, `platformAuthorizationService`, `ActiveCompanyContext`. Nenhum consumidor foi migrado nesta subfase.

## Arquivos criados

- `auth/*` (7 arquivos)
- `hooks/useAuthorizationSnapshot.ts`
- `services/__tests__/authorizationSnapshot.test.ts`

## Arquivos modificados

- `jest.config.js` — `roots` inclui `<rootDir>/auth` para testes

## Fontes antigas **não** substituídas ainda

Toda UI e `App.tsx` continuam nos hooks/serviços anteriores até **049-E**.

## Testes executados

| Comando | Resultado |
|---------|-----------|
| `npm test -- services/__tests__/authorizationSnapshot.test.ts` | **9/9 pass** |
| `npm test -- services/__tests__/platformAuthorization.test.ts` | **10/10 pass** (regressão legado) |
| `npm run build` | **OK** |
| `tsc --noEmit` global | **Não executado** (dívida histórica no repo) |
| Hosted / staging | **Não validado** (conforme restrições) |

## Limitações e riscos remanescentes (049-B)

1. Snapshot **não** integrado ao roteador — risco de comportamento antigo até 049-C/E.
2. **DEC-049-09:** em ambiente só-017, admin por `company_memberships` **não** é inferido; apenas `gym_role` e papéis plataforma no contrato 017.
3. Hats `student_academy` ainda consideram perfil legado quando links não são autoritativos — necessário alinhar na integração (049-E) à política fail-closed.
4. `useAuthorizationSnapshot` não está montado em `App.tsx` (opt-in futuro).
5. Backend/RLS inalterados — guards futuros são organização de UI.

## Rollback (049-B)

- Remover pasta `auth/`, `hooks/useAuthorizationSnapshot.ts`, teste e entrada em `jest.config.js`.
- Zero impacto em runtime se hook não for importado.

---

*Atualizado após FASE 049-B. Sem SQL Hosted, migrations, deploy ou commit.*