# FASE 051-B.1.2 — Invalidação do cache legado e logout unificado

**Data:** 2025-12-05  
**Referências:** B.1.1 (B111-01…03)

## Resumo

- `beginAuthorizationReload()` invalida o cache legado **de forma síncrona** no início de cada `reload()` do snapshot.
- Geração de reload descarta respostas assíncronas obsoletas (troca de conta / corrida).
- `clearClientAuthorizationCaches()` unifica Header e `useAutoLogout`.
- Sessão Supabase: **não alterada** (`signOut` não adicionado).

## Arquivos

| Ação | Arquivo |
|------|---------|
| Criado | `auth/authorizationClientCaches.ts` |
| Criado | `services/__tests__/authorizationCacheInvalidation051B12.test.ts` |
| Modificado | `hooks/useAuthorizationSnapshot.ts` |
| Modificado | `hooks/usePlatformAuthorization.ts` |
| Modificado | `components/Header.tsx` |
| Modificado | `hooks/useAutoLogout.ts` |
| Modificado | `auth/index.ts` |

## Testes

- `authorizationCacheInvalidation051B12.test.ts`: **8/8**
- Suíte completa: **219 pass / 20 fail / 239 total** (pós B.1.2; +8 vs pós B.1)
- `npm run build`: OK

## Limitações

- `supabase.auth.signOut()` não adicionado; sessão JWT pode persistir no cliente após logout local.
- Consumidores que chamam só `isDeveloper(user)` ainda não exigem `platformKnown`; dependem do cache legado fail-closed após `beginAuthorizationReload`.

## Declaração de escopo

Sem SQL, Hosted, migrations, deploy, commit ou push. B.2/B.3 não iniciadas.