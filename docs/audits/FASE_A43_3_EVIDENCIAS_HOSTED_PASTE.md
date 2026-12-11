# FASE A43.3 — Evidências Hosted (paste SQL Editor)

**Data da coleta:** 2026-12-11 ~15:53 UTC (`PROJ-01.executed_at`)  
**Sessão:** `db_user = postgres` (SQL Editor — não simula `anon`/`authenticated`)  
**Project Ref esperado:** `dbugchiwqwnrnnnsszel` (confirmar visualmente no Dashboard)

---

## 1. Resumo

| Pendência A43.3 | Status após paste |
|-----------------|---------------------|
| A41.1-C grants tabela/coluna | **FECHADA** |
| F-EXIST `link_staff_company_membership` | **FECHADA — AUSENTE no Hosted** |
| F-EXIST RPCs P0 + assert | **FECHADA** |
| CHECK `subscription_status` | **CONFIRMADO** (sem `trial`) |
| RLS INSERT/UPDATE | **CONFIRMADO** |
| Identidade Dashboard | **Ainda manual** (paste não substitui) |

---

## 2. Grants tabela (`users`)

`anon` e `authenticated`: **SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER** (blocos 3–4).

**GRANT-EFFECTIVE (bloco 5):** `has_table_privilege` = **true** para sel/ins/upd/del/**trunc** em `anon`, `authenticated`, `service_role`, `postgres`.

**Risco:** **P0** — TRUNCATE efetivo para `anon`/`authenticated`; INSERT/UPDATE/DELETE amplos na tabela; mitigação real depende de **RLS + trigger** (trigger INSERT ainda ausente).

---

## 3. Grants coluna (efetivos)

**COL-C3:** Colunas prioritárias existem; **não** existem no Hosted: `trial_ends_at`, `subscription_expires_at`, `trial_end_date`, `trial_expires_at`. Trial B2C usa `expiry_date` e/ou `ai_*`.

**COL-EFFECTIVE (bloco 8):** Para `role`, `tenant_role`, `gym_role`, `plan_type`, `subscription_status`, `academy_id`, `gym_id`, `access_blocked`, `data_permissions`, `security_settings`, `email`, `id`:

| Papel | SELECT | UPDATE |
|-------|--------|--------|
| anon | true | true |
| authenticated | true | true |

**COL-C2 (bloco 7):** Confirma grants explícitos por coluna alinhados ao grant de tabela (padrão Supabase).

**Combinado com RLS:** UPDATE próprio perfil (`auth.uid() = id`) ainda permite UPDATE de **todas** as colunas da linha, salvo o que o trigger `protect_users_billing_columns` bloqueia no **UPDATE**. **INSERT** não passa pelo trigger atual.

---

## 4. Funções

| Função | Hosted (bloco 9) | EXECUTE cliente (bloco 10) |
|--------|------------------|----------------------------|
| `assert_users_self_service_insert` | **AUSENTE** | — |
| `create_auth_user(text,text,jsonb)` | PRESENTE | PUBLIC, anon, authenticated |
| `insert_user_profile_after_signup(...)` | PRESENTE | PUBLIC, anon, authenticated |
| `link_staff_company_membership` | **AUSENTE** | — |

Assinatura insert RPC (Hosted):  
`insert_user_profile_after_signup(uuid,text,text,text,text,jsonb,text,integer,timestamp with time zone)`

---

## 5. Constraints e RLS (blocos 12–13)

- `users_subscription_status_check`: `active`, `inactive`, `expired` apenas.
- `users_ai_subscription_status_check`: inclui `trial` (campo separado).
- INSERT policy: `Allow insert via auth trigger` → **`with_check: true`**.
- UPDATE: `Users can update own profile` + políticas gym admin/trainer.

---

## 6. Impacto no produto

| Fluxo | Impacto evidência |
|-------|-------------------|
| Cadastro B2C (trigger) | RPC P0 + INSERT policy true + sem assert → **P0** |
| `acceptInvite` staff (`link_staff_company_membership`) | Função **ausente** → **quebra** até aplicar **025b** (ou equivalente) |
| Convite aluno | Join code (outras RPCs) — não afetado por `link_staff` |
| Onda 1 REVOKE | Assinaturas confirmadas — SQL REVOKE pode usar exatamente bloco 9/10 |

---

## 7. Atualização matriz de prontidão (trecho)

| Critério | Novo status |
|----------|-------------|
| Grants tabela | **CONFIRMADO** |
| Grants coluna | **CONFIRMADO** |
| `link_staff_company_membership` | **CONFIRMADO AUSENTE** — bloqueia convite staff |
| Consumidores externos | Inalterado (logs) |
| Onda 1 REVOKE RPC P0 | **APLICADO** — ver `FASE_A43_4_ONDA1_REVOKE_EVIDENCIA_HOSTED.md` |

Ver decisão revisada: `FASE_A43_3_DECISAO_GO_NO_GO.md` § Atualização pós-paste.