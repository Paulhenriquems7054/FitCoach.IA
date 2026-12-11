# Fase 021-A.4.1 — Fechamento validação 017/018

## Ambiente

- Docker daemon: verificar `docker info` antes de `supabase start`.
- Sem `supabase/config.toml` no repo: executar `supabase init` uma vez no projeto se necessário.
- Validação PG integrada: **somente após** `supabase start` + migrations 010–019.

## RPC legada

- `006` cria `insert_user_profile_after_signup` (params privilegiados; comentário exige `auth.uid()` mas **corpo não valida**).
- `007` faz `DROP FUNCTION ... CASCADE`.
- **Frontend:** zero referências à RPC.
- **Hosted (futuro):** `SELECT proname FROM pg_proc WHERE proname = 'insert_user_profile_after_signup';`

## Trusted INSERT (019)

- **018:** INSERT trusted incluía kinds só usados em UPDATE (lacuna teórica).
- **019:** INSERT trusted restrito a `auth_profile_provision` e `trusted_user_provision`.

## Demo seed

- `utils/demoSeedGuard.ts` + rota `#/create-default-users` + `createAllDefaultUsers`.