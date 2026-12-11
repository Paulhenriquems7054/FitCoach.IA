# Fase 021-A — Fundação de autorização de plataforma

## Decisão arquitetural

| Alternativa | Decisão |
|-------------|---------|
| **A — Tabela `platform_admin_roles`** | **Adotada** |
| B — `app_metadata` JWT | Não adotada nesta fase (revogação e políticas RLS preferem SQL) |

**Fonte confiável:** `public.platform_admin_roles` (vinculada a `auth.users.id`).

**Papéis globais (escopo plataforma):**

- `platform_super_admin` — administração global (substitui username mágico na Fase 021-B).
- `platform_developer` — bypass técnico de consumo IA no app (não é Super Admin).

**Separados e não escalam entre si:**

| Conceito | Onde vive | Escopo |
|----------|-----------|--------|
| Platform Super Admin | `platform_admin_roles` | Global |
| Platform Developer | `platform_admin_roles` | Global técnico |
| Gym Admin | `users.gym_role = 'admin'` | Uma academia (`gym_id`) |
| Gym Trainer / Student | `users.gym_role` | Academia |
| Tenant Admin | `users.tenant_role` | Modelo B2B2C |

`username`, `nome` e email **não** são autorização.

## Migration

- **`017_platform_authorization_foundation.sql`**
  - Tabela `platform_admin_roles` — RLS on, sem policies para `authenticated`; escrita só `service_role`.
  - `get_platform_authorization_context()` — `authenticated`.
  - `current_user_has_platform_role(text)` — para 021-B policies.
  - `grant_platform_role_service` / `revoke_platform_role_service` — `service_role` only.
  - `update_own_profile(jsonb)` — allowlist de perfil.
  - Trigger `protect_users_billing_columns` — bloqueia `username` direto; permite via `profile_update` trusted.

## Bootstrap Super Admin (operacional — não executar nesta fase no Hosted)

1. Identificar `user_id` no painel Auth (UUID).
2. No SQL Editor com **service role** (ou `supabase db` local):

```sql
SELECT public.grant_platform_role_service(
  '<UUID_DO_USUARIO>'::uuid,
  'platform_super_admin',
  NULL
);
```

3. Não usar usernames especiais nem scripts com senha no repositório.

## Frontend

- `platformAuthorizationService.ts` + `usePlatformAuthorization` — consulta RPC após login.
- `developerUtils.isDeveloper` — somente `platform_developer` no cache RPC (fail-closed).
- `saveUserToSupabase` — só `update_own_profile`.

## Pendências (021-B)

- Reescrever policies `companies`, `audit_logs`, `app_settings` para usar `current_user_has_platform_role('platform_super_admin')`.
- Remover referências residuais a username em `AdminDashboardPage`, `LoginPage` (fluxos legados de demo).
- Validar no Hosted após apply da 017.

## Testes

- `services/__tests__/platformAuthorization.test.ts` (mocks Jest — **não** substitui prova RLS).