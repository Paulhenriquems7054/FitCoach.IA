# Fase 021-A.3 — Proteção de INSERT em `public.users`

## Problema

- Trigger `protect_users_billing_columns` (até 017) só em **UPDATE**.
- Policies `WITH CHECK (true)` permitiam INSERT amplo.
- `createDefaultUsers.ts` fazia upsert com `gym_role`, `plan_type: developer`, limites inflados.

## Solução (migration 018)

1. `assert_users_self_service_insert(users)` — valida perfil mínimo.
2. `protect_users_billing_columns` — **BEFORE INSERT OR UPDATE**.
3. Trusted kinds de INSERT: `auth_profile_provision`, `trusted_user_provision`, e os já usados em billing (`redeem_master`, …) com `billing_trusted_uid`.
4. `handle_new_user` define trusted flags antes do INSERT.
5. Policy INSERT: `authenticated` com `auth.uid() = id` (remove `WITH CHECK true`).

## Demo dev123

- `signUp` + trigger apenas.
- Developer global: `grant_platform_role_service(uuid, 'platform_developer')` em ambiente local/staging.

## Testes

- `supabase/tests/018_user_insert_privilege_checks.sql` (PostgreSQL real, exige Supabase local).
- `services/__tests__/createDefaultUsers.test.ts` (estático).