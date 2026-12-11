# FASE 049-E — Integração autorização, rotas e homeResolver

**Status:** Concluída (repo local)  
**Hosted / SQL / deploy / commit / push:** intocados

---

## 1. Arquivos criados

| Caminho |
|---------|
| `auth/hatPrecedence.ts` |
| `context/AuthorizationContext.tsx` |
| `routes/deriveSidebarNav.ts` |
| `routes/AppAuthenticatedPages.tsx` |
| `hooks/useHomeNavigation.ts` |
| `components/auth/HatContextSwitcher.tsx` |
| `services/__tests__/authIntegration049E.test.ts` |
| `docs/audits/FASE_049E_INTEGRACAO.md` |

## 2. Arquivos modificados

| Caminho | Resumo |
|---------|--------|
| `index.tsx` | `AuthorizationProvider` |
| `App.tsx` | Remove guards legados; `AppAuthenticatedPages`; aguarda RPC Supabase |
| `components/layout/Sidebar.tsx` | Menu via `deriveSidebarNav` + matriz |
| `components/Header.tsx` | `HatContextSwitcher`; limpa snapshot no logout |
| `components/guards/useRouteAccess.ts` | Usa `useAuthorization()` |
| `auth/roleDefinitions.ts` | Reexporta `hatPrecedence` |
| `auth/homeResolver.ts` | `pickDefaultHat` de fonte única |
| `auth/index.ts` | Export `hatPrecedence` |
| `docs/audits/FASE_049_IMPLEMENTACAO_AUTORIZACAO_NAVEGACAO.md` | Status 049-E |

## 3. Removidos

Nenhum arquivo removido. Lógica legada **no App** (developerAllowedRoutes, B2C→AdminDashboard, bloqueios admin/aluno paralelos) foi **substituída**, não os hooks ainda usados em páginas.

---

## 4. Legado vs novo

| Antes (App/Sidebar) | Depois |
|---------------------|--------|
| `usePlatformAuthorization` + whitelists dev/admin | `PermissionGuard` + `evaluateRouteAccess` |
| `getAccountType` + assinatura → `AdminDashboardPage` em `#/` | `homeResolver` + redirect (`useHomeNavigation`) |
| `usePermissions` / `gymRole` no menu | `deriveSidebarNav(snapshot)` |
| Preferência de hat inexistente na UI | `HatContextSwitcher` + reload RPC |

**Mantidos** (fora do escopo de remoção): `usePermissions`, `usePlatformAuthorization`, `useAuthorizationFlags` em páginas que ainda importam; `permissionsService` (UX local DEC-049-06); RLS/RPC no servidor.

---

## 5. Fluxo final (resumo)

```mermaid
flowchart TD
  A[UserProvider] --> B[AuthorizationProvider]
  B --> C[refreshAuthorizationSnapshot RPC]
  C --> D[Snapshot + hats + flags]
  D --> E{Hash route}
  E --> F[PermissionGuard evaluateRouteAccess]
  F -->|allowed| G[Página lazy]
  F -->|denied| H[RouteAccessFallback]
  E -->|/ ou /home| I[homeResolver redirect]
  D --> J[deriveSidebarNav]
  D --> K[HatContextSwitcher]
```

1. Login Supabase → snapshot RPC (+ links 025+ quando contrato permitir).  
2. `local_demo` / `dev123` → `sessionTrust: local_demo` → fail-closed em rotas privadas.  
3. Navegação e menu só exibem rotas com `status: allowed` na matriz.  
4. Troca de hat persiste em localStorage mas **só entre hats já autorizados**; reload revalida RPC.

---

## 6. Comportamento por perfil (hat ativo + flags)

| Perfil | Home típica | Rotas admin |
|--------|-------------|-------------|
| Super Admin | `/platform-provision-company` | Master + sensíveis se flags RPC |
| Técnico | `/admin-dashboard` | Sem master sem `canAccessPlatformMaster` |
| Admin academia | `/gym-admin` | `canManageGym` |
| Personal | `/professional` | Sem gym-admin |
| Professor / recepção | `/trainer-workout` / `/student-management` | Flags staff |
| Aluno academia / B2C | `/home` | Bloqueado em admin (denyHats + flags) |
| B2C pago | `/home` | **Não** redireciona para AdminDashboard |
| Não autenticado | `/login` | — |
| dev123 / demo | fallback demo | Painéis protegidos negados |

---

## 7. Testes

**Suítes 049-B/C/D/E + legado platform (obrigatórias):**

```text
npm test -- services/__tests__/authIntegration049E.test.ts services/__tests__/homeResolver.test.ts services/__tests__/routeAccessMatrix.test.ts services/__tests__/authorizationSnapshot.test.ts services/__tests__/platformAuthorization.test.ts
```

```
Test Suites: 5 passed, 5 total
Tests:       75 passed, 75 total
```

**`npm test` completo:** 208 testes — **188 pass**, **20 fail** (pré-existentes: `React.act` em testes de componentes UI + `promotionalRemoved.test.ts`); **sem regressão nas suítes 049**.

**Build:** `npm run build` → ✓

**TypeScript:** `tsc --noEmit` global continua com dívida histórica; arquivos novos/alterados da 049-E compilam via `vite build` + Jest/ts-jest.

---

## 8. Riscos remanescentes

- Guards são **frontend**; RLS/RPC/backend permanecem autoridade para mutações.  
- `GymAdminPage` / `permissionsService` ainda com dados locais (DEC-049-05/06).  
- `usePermissions` em páginas pode mostrar UX além do snapshot até migração futura.  
- Páginas internas com gates próprios (`AdminDashboardPage`, etc.) = defesa em profundidade, não duplicar regra nova.  
- Ambiente só-017: links multi-tenant ausentes (DEC-049-09).  
- `npm test` total não está verde por dívida React 19 / RTL.

---

## 9. Confirmações

- [x] Sem SQL, migrations, Hosted, deploy, commit ou push  
- [x] Stripe/Cakto/contas intocados  
- [x] Alias `#/painel-master` roteado com guard master  
- [x] Precedência de hats unificada em `auth/hatPrecedence.ts`

*Aguardar aprovação humana para qualquer fase posterior.*