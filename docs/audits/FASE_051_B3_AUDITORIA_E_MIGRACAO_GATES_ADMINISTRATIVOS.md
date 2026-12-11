# FASE 051-B.3 — Auditoria e migração local dos gates administrativos

**Data:** 2025-12-06  
**Classificação:** **CONCLUÍDA LOCALMENTE** (com pendências documentadas abaixo)

---

## A. Diagnóstico inicial (Etapa A — READ-ONLY)

### A.1 Arquitetura de referência (051-B.2)

```
AuthorizationProvider
  → useAuthorizationSnapshot / refreshAuthorizationSnapshot
  → authorizationService (RPC única)
  → snapshot central + snapshot.normalized
  → adaptadores (usePlatformAuthorization, useAuthorizationFlags)
  → consumidores (PermissionGuard, gates de página)
```

### A.2 Fontes de autorização encontradas

| Fonte | Papel | Pode conceder admin sozinha? |
|-------|--------|------------------------------|
| `AuthorizationProvider` + `snapshot.normalized` | **Autoridade frontend** | Sim (derivada de RPC + hats) |
| `PermissionGuard` + `routeConfig` (049-C/E) | Rotas sensíveis | Sim (fail-closed) |
| `useAuthorizationFlags` | Adaptador para UI | Não isolado — lê snapshot |
| `usePermissions` + `permissionsService` (IndexedDB) | UX staff + toggles locais | **Não** (pós-B.3 para bloqueio de entrada) |
| `user.gymRole` / `localStorage` | Perfil demo / legado | Não como gate primário |
| `ActiveCompanyContext` | Tenant ativo | Complementa membership, não substitui RPC |
| `developerUtils` | Bypass dev | Snapshot (051-B.2) |

### A.3 Matriz de auditoria (gates administrativos)

| Página/componente | Gate atual (pré-B.3) | Fonte de autorização | Usa snapshot central? | Risco | Ajuste necessário |
|-------------------|----------------------|----------------------|------------------------|-------|-------------------|
| `PermissionGuard` / `routeConfig` | Políticas 049 (`platform_technical`, `gym_admin`, etc.) | `evaluateRouteAccess` + flags normalizadas | **Sim** | P2 | Manter; já alinhado |
| `AdminDashboardPage` | `usePermissions` (`canViewAllData` / `canManageGymSettings`) | IndexedDB + flags | Parcial (`useAuthorizationFlags`) | **P1** | Gate entrada → `admin_dashboard` snapshot |
| `StudentManagementPage` | `permissions.canViewStudents` | IndexedDB + membership | Parcial | **P1** | Gate entrada → `gym_staff` + permissão fina UX |
| `PermissionsManagementPage` | `auth.canManageGym` | Adaptador snapshot | Sim | P2 | Gate explícito `gym_admin` + loading |
| `GymAdminPage` | *(nenhum)* | Apenas `gymConfigService` local | **Não** | **P0** | Fail-closed `gym_admin` |
| `TrainerWorkoutPage` | `user.gymRole === 'trainer'` + IndexedDB admin | Local + permissions | Não | **P1** | `trainer_tools` snapshot |
| `PlatformProvisionCompanyPage` | `auth.isPlatformSuperAdmin` | Adaptador | Sim | P2 | `platform_master` gate (dupla checagem RPC role) |
| `GymFinanceDashboardPage` | IndexedDB permissions | Local | Não | P1 | **Adiada** (DEC-049-07) |
| `B2BPage` | — | — | — | — | **Adiada** (DEC-049-07) |
| `ProtectedRoute.tsx` | `usePermissions` | IndexedDB | Não | P3 | Morto; não referenciado no App |
| `Sidebar` / `deriveSidebarNav` | Filtro por flags + permissions | Misto | Parcial | P2 | Fora escopo B.3 (navegação) |
| `SettingsPage` / `ProfilePage` | `useAuthorizationFlags` | Snapshot | Sim | P3 | Apresentação; sem operação sensível isolada |

### A.4 Achados detalhados por severidade

#### P0

1. **`GymAdminPage` sem gate de entrada**  
   - **Arquivo:** `pages/GymAdminPage.tsx`  
   - **Comportamento:** Qualquer usuário que passasse pelo guard de rota (ou rota aberta) via branding local sem confirmação RPC.  
   - **Esperado:** Fail-closed até `snapshot.normalized.canManageGym`.  
   - **Correção local:** `useAdminPageGate('gym_admin')`.  
   - **Hosted:** RLS nas operações reais de empresa continua obrigatória.

#### P1

2. **`AdminDashboardPage` gate IndexedDB** — `canViewAllData` / `canManageGymSettings` podiam liberar UI após guard, desalinhado de `platform_technical`.  
3. **`TrainerWorkoutPage` gate `gymRole` local** — Professor falso via perfil local sem snapshot.  
4. **`StudentManagementPage` só IndexedDB** — Staff gate sem snapshot na página.  
5. **`GymFinanceDashboardPage`** — Ainda IndexedDB (pendência DEC-049-07).

#### P2

6. Dupla verificação loading (`auth.loading` + gate) em páginas que usam flags e gate.  
7. `PermissionsManagementPage` sem estado loading explícito antes da migração.

#### P3

8. `ProtectedRoute.tsx` legado.  
9. Permissões IndexedDB em `PermissionsManagementPage` para **edição UX** de trainer/receptionist (DEC-049-06 preservado).

### A.5 Dependências externas (não resolvidas nesta fase)

- ACL staff persistida no Postgres / RLS para operações CRUD sensíveis.  
- Contrato multi-tenant 025 completo para alguns links `ActiveCompany`.  
- Páginas adiadas `GymFinanceDashboardPage` e `B2BPage`.

---

## B. Migração executada (Etapa B)

### B.1 Arquivos criados

| Arquivo | Função |
|---------|--------|
| `auth/adminPageGates.ts` | Funções puras fail-closed por área admin |
| `hooks/useAdminPageGate.ts` | Hook React ligado ao `AuthorizationProvider` |
| `services/__tests__/adminPageGates051B3.test.ts` | Testes unitários dos gates |

### B.2 Arquivos modificados

| Arquivo | Alteração |
|---------|-----------|
| `hooks/usePermissions.ts` | `isAdmin` e matriz negada durante loading/RPC fail; staff menos permissivo |
| `pages/AdminDashboardPage.tsx` | Gate `admin_dashboard`; removido bloqueio primário IndexedDB |
| `pages/StudentManagementPage.tsx` | `gym_staff` + loading; IndexedDB só granulação `canViewStudents` |
| `pages/PermissionsManagementPage.tsx` | `gym_admin` + loading |
| `pages/GymAdminPage.tsx` | Gate `gym_admin` fail-closed |
| `pages/TrainerWorkoutPage.tsx` | Gate `trainer_tools` |
| `pages/PlatformProvisionCompanyPage.tsx` | Gate `platform_master` |

### B.3 Gates migrados (kind → função)

| Kind | Função | Flags / regras |
|------|--------|----------------|
| `admin_dashboard` | `canEnterAdminDashboard` | `canAccessPlatformTechnical` **ou** `canAccessPlatformMaster` (não `canManageGym` isolado) |
| `gym_admin` | `canEnterGymAdminArea` | `canManageGym` |
| `gym_staff` | `canEnterGymStaffArea` | `canAccessGymStaff` |
| `trainer_tools` | `canEnterTrainerToolsArea` | `canAccessTrainerTools` |
| `platform_master` | `canEnterPlatformMasterArea` | `canAccessPlatformMaster` **e** `context.isPlatformSuperAdmin` |

Regras 049-A preservadas: developer ≠ super admin; hat não concede privilégio sem snapshot.

### B.4 Legado preservado (compatibilidade)

- `useAuthorizationFlags` / `usePlatformAuthorization` para labels e ações condicionais na UI.  
- `usePermissions` + IndexedDB para toggles trainer/recepção (DEC-049-06).  
- `PermissionGuard` em rotas (camada 1).  
- Páginas adiadas **não** alteradas.

---

## C. Arquitetura após a migração

```mermaid
flowchart TD
  RPC[get_platform_authorization_context]
  AS[authorizationService.refreshAuthorizationSnapshot]
  SNAP[AuthorizationSnapshot + normalized]
  PROV[AuthorizationProvider]
  GUARD[PermissionGuard / routeConfig]
  GATE[adminPageGates + useAdminPageGate]
  UX[usePermissions IndexedDB]
  API[Operações Supabase / RPC backend]

  RPC --> AS --> SNAP --> PROV
  PROV --> GUARD
  PROV --> GATE
  PROV --> UX
  GATE --> PAGES[Páginas admin migradas]
  GUARD --> PAGES
  UX --> PAGES
  PAGES --> API
```

| Camada | Responsabilidade |
|--------|------------------|
| **Snapshot central** | Decisão de entrada em áreas admin (fail-closed) |
| **PermissionGuard** | Bloqueio de rota antes do lazy load da página |
| **useAdminPageGate** | Defesa em profundidade na página |
| **usePermissions / IndexedDB** | Granularidade UX staff; **não** abre dashboard técnico nem gym admin sozinho |
| **Backend / RLS** | Autoridade final em mutações (fora do escopo B.3) |

---

## D. Testes e validação (Etapa C)

| Verificação | Resultado | Evidência |
|-------------|-----------|-----------|
| Testes específicos B.3 | **9/9 pass** | `services/__tests__/adminPageGates051B3.test.ts` |
| Testes autorização 049 (amostra) | **Pass** | `routeAccessMatrix.test.ts`, `authIntegration049E.test.ts`, `homeResolver.test.ts` |
| Testes autorização 051 | **Pass** | `authorizationConsolidation051B2.test.ts`, `authorizationCacheInvalidation051B12.test.ts`, `authorizationLegacyAdapter051B1.test.ts`, `authorizationSnapshot.test.ts` |
| `npm test` | **231 pass / 20 fail / 251 total** | Mesmas 6 suítes que na baseline B.2 + 9 testes novos |
| `npm run build` | **OK** | `vite build` concluído |
| Typecheck | **N/A** | Sem script `tsc` dedicado no `package.json` |

### Falhas conhecidas (evidência de pré-existência + novos testes)

| Suíte | Causa |
|-------|--------|
| `promotionalRemoved.test.ts` | Assertion de rota promocional removida (1 falha) |
| `components/ui/*.test.tsx` (5 arquivos) | `React.act is not a function` (19 falhas) |

Comparação baseline B.2: 222/20/242 → atual 231/20/251 (+9 testes B.3, mesmas 20 falhas de ambiente/UI).

### Cobertura lógica dos gates (testes unitários)

Estados: loading, RPC fail, context fail, resolving lifecycle, perfis técnico vs master, gym admin vs dashboard técnico, developer sem master.

*Testes React integrados por página não foram adicionados (dívida: ambiente `React.act`).*

---

## E. Pendências

### E.1 Locais

- Migrar gate de `GymFinanceDashboardPage` quando DEC-049-07 for retomada.  
- Deprecar/remover `components/ProtectedRoute.tsx` após confirmar zero consumidores.  
- Testes de componente das páginas admin quando `React.act` estiver corrigido no ambiente Jest.

### E.2 Hosted / backend / RLS

- Validação server-side de staff ACL e operações em `wellness_plans`, alunos, provisionamento.  
- IndexedDB de permissões de trainer/receptionist não reflete Postgres até fase ACL.

### E.3 Decisão humana

- Escopo funcional de `GymAdminPage` (dados locais vs cloud) permanece débito até produto/backend.

---

## F. Declaração de escopo

Confirmado para esta fase:

- [x] Nenhuma alteração no Supabase Hosted  
- [x] Nenhuma consulta SQL executada  
- [x] Nenhuma migration criada, aplicada ou alterada  
- [x] Nenhuma Edge Function modificada  
- [x] Nenhum deploy realizado  
- [x] Nenhum commit ou push realizado  
- [x] Nenhuma alteração em Stripe ou Cakto  
- [x] Nenhum secret acessado ou solicitado  

---

## G. Critérios de conclusão (checklist)

| # | Critério | Status |
|---|----------|--------|
| 1 | Inventário documentado | ✅ |
| 2 | Gates admin no escopo migrados para snapshot | ✅ (exceto páginas adiadas) |
| 3 | Nenhum privilégio admin **apenas** IndexedDB/localStorage para **entrada** nas páginas migradas | ✅ |
| 4 | Loading/erro fail-closed nos gates novos | ✅ |
| 5 | Regras Fase 049-A preservadas | ✅ |
| 6 | Testes específicos das alterações | ✅ |
| 7 | Build validado | ✅ |
| 8 | Pendências documentadas | ✅ |

**Não** declara segurança de produção nem RLS validado — apenas conclusão **local** da Fase 051-B.3.

---

*Aguardando novas instruções. Não avançar para Fase 051-C sem autorização.*