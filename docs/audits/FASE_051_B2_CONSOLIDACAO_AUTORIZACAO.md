# FASE 051-B.2 — Consolidação da autorização central

**Data:** 2025-12-05

## Resumo

- RPC `get_platform_authorization_context` **somente** em `auth/authorizationService.refreshAuthorizationSnapshot`.
- `refreshPlatformAuthorization()` delega ao snapshot (compatibilidade).
- `getPlatformAuthorizationContext()` implementado; lê snapshot ou dispara refresh central.
- `developerUtils` / `isPlatformDeveloperAuthorized` leem **snapshot** via `auth/platformContextAccess`.
- Cache legado módulo (`cached`/`seed`) removido; `seed`/`clearPlatformAuthorizationCache` são no-op/compat.
- `usePlatformAuthorization` sem espelho legado.
- Leituras de privilégio bloqueadas durante reload (`arePlatformPrivilegeReadsBlocked`).

## RPC

| Chamada | Antes (prod) | Depois (prod) |
|---------|--------------|---------------|
| `refreshAuthorizationSnapshot` | Provider | **Fonte única** |
| `refreshPlatformAuthorization` | RPC direta no serviço | **Delega ao snapshot** |
| `getPlatformAuthorizationContext` | Inexistente (imports quebrados) | Snapshot + refresh central |

## Legado remanescente

- `platformAuthorizationService`: helpers membership, `update_own_profile`, wrappers depreciados.
- Consumidores React: hooks adaptadores (snapshot).
- `usePermissions` / IndexedDB: **fora do escopo B.2** (B.3).

## Testes novos

- `services/__tests__/authorizationConsolidation051B2.test.ts`

## Escopo

Sem SQL, Hosted, migrations, deploy, commit, push, Stripe/Cakto, B.3.