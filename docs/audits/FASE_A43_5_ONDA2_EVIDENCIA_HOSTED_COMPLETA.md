# Onda 2 Hosted — Evidência de aplicação (053)

**Data:** 2026-12-11  
**Project Ref:** `dbugchiwqwnrnnnsszel`  
**Pré-requisito:** Onda 1 REVOKE (`FASE_A43_4_ONDA1_REVOKE_EVIDENCIA_HOSTED.md`)

---

## Seções aplicadas (`053_user_insert_onde2_hosted_align.sql`)

| # | Seção | Resultado |
|---|--------|-----------|
| 1 | `assert_users_self_service_insert` (sem trial) | Success |
| 2 | `handle_new_user` + GUC | Success |
| 3 | `protect_users_billing_columns` (046 + INSERT) | Success |
| 4 | Gatilho **BEFORE INSERT OR UPDATE** | Success |
| 5 | Policy INSERT `auth.uid() = id` | Success |

---

## Validação PÓS (paste responsável)

**Policy INSERT:**

| policyname | roles | with_check |
|------------|-------|------------|
| Users can insert own profile | `{authenticated}` | `(auth.uid() = id)` |

Policy legada `Allow insert via auth trigger` (`WITH CHECK (true)`) **substituída**.

**Recomendado reexecutar (se ainda não colou):**

```sql
SELECT EXISTS (
    SELECT 1 FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND p.proname = 'assert_users_self_service_insert'
) AS assert_exists;

SELECT pg_get_triggerdef(t.oid, true) AS protect_trigger_def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'users'
  AND t.tgname = 'trg_protect_users_billing_columns'
  AND NOT t.tgisinternal;
```

Esperado: `assert_exists = true`; def contém `BEFORE INSERT OR UPDATE`.

**Gatilho (paste 2026-12-11):**

```text
CREATE TRIGGER trg_protect_users_billing_columns BEFORE INSERT OR UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION protect_users_billing_columns()
```

---

## P0 cadastro — status pós-Onda 1+2

| Item | Antes | Depois |
|------|-------|--------|
| RPC `create_auth_user` / `insert_user_profile` anon | Executável | REVOKE |
| INSERT policy `true` | Sim | **Não** |
| `assert` | Ausente | **Presente** |
| Trigger protect em INSERT | Não | **Sim** |
| `handle_new_user` GUC | Não | **Sim** |

---

## Pendências remanescentes

- **Grants** tabela/coluna amplos (RLS/trigger mitigam; endurecimento opcional).
- **`link_staff_company_membership`** ausente — aplicar **025b** para convite staff.
- **Deploy app** com `authService.signUp` sem INSERT duplicado.
- Smoke test cadastro B2C + regressão join/master/webhooks.

---

## Rollback

Ver comentários em `docs/sql/FASE_A43_5_ONDA2_APPLY_HOSTED.sql` § ROLLBACK (reabre exposição parcial — só emergência).