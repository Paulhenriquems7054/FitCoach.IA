# FASE A43.4 — Onda 1 REVOKE RPCs P0 — Evidência Hosted

**Data:** 2026-12-11 (UTC-3)  
**Project Ref:** `dbugchiwqwnrnnnsszel` (assumido; confirmar Dashboard se ainda pendente)  
**Script:** `docs/sql/FASE_A43_4_ONDA1_REVOKE_RPC_P0_HOSTED.sql`

---

## Resultado

| Etapa | Resultado |
|-------|-----------|
| **PRÉ** (`has_function_privilege`) | `anon_create_auth`: true, `auth_create_auth`: true, `anon_insert_profile`: true, `auth_insert_profile`: true |
| **APPLY** (REVOKE EXECUTE) | Success — No rows returned |
| **PÓS** | Todos **false** para anon/authenticated nas duas funções |

**Assinaturas revogadas:**

- `public.create_auth_user(text, text, jsonb)`
- `public.insert_user_profile_after_signup(uuid, text, text, text, text, jsonb, text, integer, timestamp with time zone)`

**Papéis afetados:** `PUBLIC`, `anon`, `authenticated` (EXECUTE removido).

---

## Critérios Onda 1 (A43.2)

| Critério | Status |
|----------|--------|
| anon/authenticated não executam RPCs P0 | **Atendido** (paste PÓS) |
| Cadastro B2C signUp + trigger | **Validar manualmente** (smoke test recomendado) |
| Usuários existentes inalterados | **Esperado** (somente REVOKE) |
| Rollback documentado | `FASE_A43_4_ONDA1_REVOKE_RPC_P0_HOSTED.sql` § ROLLBACK |

---

## P0 remanescente (Onda 2+)

- Policy INSERT `WITH CHECK (true)`
- Sem `assert_users_self_service_insert`
- Trigger `protect_users_billing_columns` só BEFORE UPDATE
- Grants tabela/coluna amplos + RLS (paste A43.3)
- `link_staff_company_membership` **ausente** no Hosted (025b)

---

## Próximo passo autorizado (com GO separado)

1. Smoke test: cadastro e-mail descartável.  
2. Preparação **Onda 2** local (018 + merge 046, assert sem `trial`, policy `auth.uid() = id`).  
3. Planejar **025b** se convite staff for necessário.