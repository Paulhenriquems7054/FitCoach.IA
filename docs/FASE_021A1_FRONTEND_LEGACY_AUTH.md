# Fase 021-A.1 — Limpeza de autorização legada no frontend

## Fonte de autoridade

- RPC `get_platform_authorization_context()` → `hooks/usePlatformAuthorization.ts`, `hooks/useAuthorizationFlags.ts`
- Utilitário síncrono (após cache): `utils/developerUtils.ts`

## Demo local (LoginPage)

- Credencial **dev/dev123** permanece para IndexedDB offline.
- **Não** atribui `gymRole: admin` nem redireciona ao painel administrativo.
- Privilégio `platform_developer` exige UUID em `platform_admin_roles` + sessão Supabase.

## Pendências

- Policies RLS (Fase 021-B)
- `createDefaultUsers.ts` / seed IndexedDB ainda nomeia usuários demo (perfil, não autoridade)
- RLS real não validada nesta fase (apenas Jest com mocks)