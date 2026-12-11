  # FASE 024.5.2 — Preparação e validação do Apêndice A (READ-ONLY)

**Projeto:** FitCoach.IA  
**Project Ref (documentado):** `dbugchiwqwnrnnnsszel`  
**Data:** 2026-11-24  
**Modo:** **PREPARAÇÃO — NENHUMA EXECUÇÃO NO HOSTED PELO AGENTE**  
**Documento-base:** [FASE 024.5.1](./FASE_024_5_1_FECHAMENTO_ARQUITETURAL_JOIN_CODE.md)  
**Pacote herdado:** [FASE 024.3 — Apêndice A](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md#apêndice-a--pacote-sql-read-only-execução-manual), [FASE 024.5 §I.3](./FASE_024_5_ESPECIFICACAO_CODIGO_CONVITE_SEM_CUPONS.md), L1–L3 em 024.5.1 §8

---

## 1. Resumo executivo

| Item | Situação |
|------|----------|
| Consultas revisadas | Apêndice A.0–A.5 (024.3) + I.3.1–I.3.5 (024.5) + L1–L3 (024.5.1) |
| Consultas complementares novas | Blocos **C.01–C.18** (este documento) |
| Lacunas de cobertura | RLS policies, grants de tabela, triggers, `payment_status`, comercial Cakto/Stripe, `company_memberships`, coluna `join_code`, `service_role` em RPCs |
| Classificação geral | **READ-ONLY** — somente `SELECT` e catálogo `pg_*` / `information_schema` |
| Execução no Hosted pelo agente | **Nenhuma** |
| Alteração de código / migrations | **Nenhuma** |

**Instrução ao executor humano:** no SQL Editor do Supabase, confirmar projeto **Settings → General → Project Ref** antes de colar. Executar **um bloco por vez** (entre `BEGIN` … `ROLLBACK`). **Não** colar fences markdown (`` ``` ``). Anexar resultados **agregados** ao chat ou a um doc; **não** incluir linhas de códigos, e-mails ou nomes.

---

## 2. Revisão do Apêndice A (024.3) — consultas herdadas

Legenda: **RO** = somente leitura | **PII** = risco de dado pessoal | **Código** = risco de vazar `master_code`, `invites.code`, etc. | **Priv** = privilégios (Dashboard usa role do editor, em geral superuser/postgres — adequado para catálogo).

### A.0 — Sessão

| Campo | Valor |
|-------|--------|
| **Verifica** | Versão Postgres e se a transação está em modo read-only |
| **Decisão dependente** | Compatibilidade de sintaxe; confirma que o bloco seguinte não escreveu |
| **RO** | Sim (`SELECT` + `ROLLBACK`) |
| **PII / Código** | Não |
| **Priv** | Padrão |
| **Risco incompleto** | Baixo |

### A.1 — Existência tabelas B2B + cupom

| Campo | Valor |
|-------|--------|
| **Verifica** | Tabelas `companies`, `company_licenses`, modelo 013, `invites`, cupons |
| **Decisão** | FSOT B2B existe no Hosted? Dual modelo? |
| **RO** | Sim (`pg_class`) |
| **PII / Código** | Não |
| **Priv** | Catálogo |
| **Risco incompleto** | Não lista `company_memberships`, `join_code_events`, `payments`, `cakto_webhooks` → **C.01, C.16** |

### A.2 — Colunas (`information_schema`)

| Campo | Valor |
|-------|--------|
| **Verifica** | Schema de `companies` (`payment_status`, `expires_at`, `master_code`), licenças, users |
| **Decisão** | P2 (024.5.1); validação RPC `payment_status`; presença futura de `join_code` → **C.02** |
| **RO** | Sim |
| **PII / Código** | Não expõe valores; lista nomes de colunas |
| **Priv** | Padrão |
| **Risco incompleto** | `users` tem 60+ colunas — saída longa, sem PII |

### A.3.1–A.3.9 — Agregações

| ID | Verifica | Decisão | RO | PII/Código | Risco |
|----|----------|---------|----|------------|-------|
| A.3.1 | Totais `companies` | Volume B2B | Sim | Só contagens | **Erro** se tabela ausente — gate A.1 |
| A.3.2 | `status` companies | Cutover / inativas | Sim | Não | Idem |
| A.3.3 | `company_licenses` por status | Vagas em uso | Sim | Não | Idem |
| A.3.4 | Empresas com licença | Adoção real | Sim | Não | Idem |
| A.3.5 | Duplicatas (company, user) | Integridade | Sim | Não | Idem |
| A.3.6 | Buckets de licenças ativas | Capacidade | Sim | Não expõe `company_id` | Idem |
| A.3.7 | `academy_subscriptions` | Legado 013 | Sim | Não conta códigos | Erro se ausente |
| A.3.8 | `student_academy_links` status | Paralelo 013 | Sim | Não | Erro se ausente |
| A.3.9 | `invites` pending/accepted | Dependência Cakto/UX | Sim | Não usa `invites.code` | Se sem coluna `status`, registrar e usar A.2 |

**Observação:** filtros `WHERE master_code IS NOT NULL` são **contagens**, não listagem de valores — **aceitável**.

### A.4 — Catálogo de funções (RPC)

| Campo | Valor |
|-------|--------|
| **Verifica** | Existência de RPCs join/cupom/academia |
| **Decisão** | Divergência repo vs Hosted; presença `preview_coupon_code` |
| **RO** | Sim — **não** chama `EXECUTE` da função |
| **PII / Código** | Não |
| **Priv** | Catálogo |
| **Risco incompleto** | Não mostra grants `anon`/`authenticated` → **I.3.1 / C.06** |

### A.5 — Constraints UNIQUE / FK / CHECK

| Campo | Valor |
|-------|--------|
| **Verifica** | `unique_user_company`, índices one-active, FKs |
| **Decisão** | Multi-vínculo; concorrência; migração join |
| **RO** | Sim |
| **PII / Código** | Não |
| **Priv** | Catálogo |
| **Risco incompleto** | Não inclui `coupons`, `invites` → **C.10** |

---

## 3. Revisão das consultas 024.5 / 024.5.1 (herdadas)

### I.3.1 (024.5) — EXECUTE em RPCs

| Campo | Valor |
|-------|--------|
| **Verifica** | `has_function_privilege` para `anon` e `authenticated` |
| **Decisão** | D hardening `validate_master_code` anon (024.5.1 §2.5) |
| **RO** | Sim |
| **PII / Código** | Não |
| **Priv** | Requer role que veja ACL (SQL Editor OK) |
| **Risco** | Funções ausentes retornam zero linhas — anotar |

### I.3.2 — Volume cupons

| Campo | Valor |
|-------|--------|
| **Verifica** | Totais `coupons`, links |
| **Decisão** | P3 migração cupom; severidade cutover |
| **RO** | Sim |
| **PII / Código** | Não |
| **Gate** | Tabela ausente → erro |

### I.3.3 — Convites (redundante com A.3.9)

| Campo | Valor |
|-------|--------|
| **Verifica** | pending/accepted |
| **Decisão** | Backfill invites → licenças |
| **RO** | Sim |

### I.3.4 — RLS enabled flag

| Campo | Valor |
|-------|--------|
| **Verifica** | `relrowsecurity` boolean |
| **Decisão** | Divergência 021 não aplicada |
| **RO** | Sim |
| **Lacuna** | Não lista **policies** → **C.04** |

### I.3.5 — Índices `%one_active%`

| Campo | Valor |
|-------|--------|
| **Verifica** | Índice 1 vínculo ativo global (013) |
| **Decisão** | Multi-academia P5 |
| **RO** | Sim |
| **Código** | `indexdef` pode mencionar colunas, não valores — OK |

### L1 — Usuários plano não-free

| Campo | Valor |
|-------|--------|
| **Verifica** | Volume plano “pago-like” sem detalhar users |
| **Decisão** | Cenários cupom vs assinatura |
| **RO** | Sim |

### L2 — Distinct users com `user_coupon_links`

| Campo | Valor |
|-------|--------|
| **Verifica** | C1 migração cupom |
| **Decisão** | P3 |
| **RO** | Sim |

### L3 — `invites` accepted count

| Campo | Valor |
|-------|--------|
| **Verifica** | C7 backfill |
| **Decisão** | Risco overbooking |
| **RO** | Sim |

---

## 4. Cobertura × checklist (12 itens)

| # | Requisito | Coberto por | Lacuna / complemento |
|---|-----------|-------------|----------------------|
| 1 | `companies` existência/estrutura | A.1, A.2, A.3.1–2 | `payment_status` valores → **C.08** |
| 2 | `company_licenses` | A.1, A.3.3–6, A.5 | `seat_role` futuro → A.2 basta |
| 3 | `company_memberships` | — | Tabela pode não existir → **C.02** |
| 4 | RLS policies | A.1 parcial, I.3.4 | **C.04** |
| 5 | Grants anon/auth/service | I.3.1 parcial | Tabelas → **C.05**; service_role → **C.06** |
| 6 | Constraints / índices / FK | A.5, I.3.5 | Cupom/invites → **C.10** |
| 7 | Definições / permissões RPC | A.4, I.3.1 | Corpo função (só metadados) → **C.07** |
| 8 | Segurança `master_code` / `join_code` | A.3.1 count only | Coluna `join_code` → **C.02**; ACL → **C.06** |
| 9 | Triggers cupom/convite | C4.2 parcial (usuário) | **C.09** |
| 10 | Dados cupons, invites, academy_sub | A.3.7–9, I.3.2–3, L2–3 | Cupom por status → **C.11**; invite_usages → **C.12** |
| 11 | Cakto / Stripe | — | **C.13, C.14, C.15** |
| 12 | Divergência Hosted × repo | Conjunto agregado | **C.17** (migrations tracking) |

---

## 5. Riscos de exposição de dados

| Risco | Consultas afetadas | Mitigação |
|-------|-------------------|-----------|
| Vazar `master_code` / `join_code` | Qualquer `SELECT` direto dessas colunas | **Proibido** no pacote; só `COUNT(*) FILTER (WHERE … IS NOT NULL)` |
| Vazar `invites.code` | `SELECT * FROM invites` | **Não incluído** |
| Vazar e-mails | `companies.email`, `users.email` | Apenas contagens; **não** listar |
| `pg_get_functiondef` completo | Definição de RPC pode citar nomes internos | Usar só **comprimento** ou presença de substring (C.07) — não colar corpo no relatório público |
| `indexdef` / constraint | Metadados de schema | Aceitável; não contém valores de linha |
| SQL Editor log / screenshot | Operacional | Exportar só agregados |

---

## 6. Ordem recomendada de execução

```text
Fase 0 — A.0 (sanidade)
Fase 1 — A.1 + C.01 + C.17          → decidir gates (quais tabelas existem)
Fase 2 — A.2 + C.02                 → schema companies / join_code futuro
Fase 3 — A.4 + I.3.1 + C.06 + C.07  → RPCs e ACL (crítico para join)
Fase 4 — C.04 + C.05 + I.3.4        → RLS e grants tabela
Fase 5 — A.5 + C.10 + I.3.5         → constraints e índices
Fase 6 — C.09                       → triggers
Fase 7 — A.3.* (por tabela existente) + I.3.2 + C.11 + L2 + L1
Fase 8 — L3 + C.12                  → invites / usages
Fase 9 — C.08                       → payment_status (se companies existe)
Fase 10 — C.13 + C.14 + C.15 + C.16 → comercial
Fase 11 — C.18                      → reconciliação invites vs licenses (se ambos existem)
```

**Regra gate:** se A.1 não listar `companies`, **pular** A.3.1–A.3.6, C.08, C.18 e registrar **BLOQUEIO CRÍTICO** para FSOT B2B.

---

## 7. Pacote SQL — Blocos originais (024.3 Apêndice A)

> Copiar somente o SQL, sem a linha ` ``` `.

### Bloco **A.0** — Sanidade da sessão

**Objetivo:** Confirmar ambiente read-only.  
**Decisão:** Nenhuma arquitetural; pré-requisito operacional.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT current_setting('server_version_num')::int AS server_version_num,
       current_setting('transaction_read_only') AS tx_read_only;
ROLLBACK;
```

**Esperado:** `tx_read_only` = `on`; `server_version_num` ≥ 150000.  
**Interpretação:** Prosseguir com demais blocos.

---

### Bloco **A.1** — Existência de tabelas

**Objetivo:** Inventário presença/ausência + flag RLS.  
**Decisão:** FSOT; quais blocos seguintes executar.  
**SQL:** (idêntico a [024.3 Apêndice A.1](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md))

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname,
       c.relkind,
       c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'companies', 'company_licenses', 'academy_subscriptions',
    'student_academy_links', 'invites', 'invite_usages',
    'coupons', 'user_coupon_links'
  )
  AND c.relkind IN ('r', 'p')
ORDER BY c.relname;
ROLLBACK;
```

**Esperado:** Uma linha por tabela existente.  
**Interpretação:** Ausência de `companies` → produto pode estar só em cupons/invites; **reavaliar** join_code FSOT.

---

### Bloco **A.2** — Colunas

**Objetivo:** Schema para RPC e webhook.  
**Decisão:** P2 `payment_status`; colunas de licença.  
**SQL:** (idêntico a 024.3 A.2)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'companies', 'company_licenses', 'academy_subscriptions',
    'student_academy_links', 'invites', 'users'
  )
ORDER BY table_name, ordinal_position;
ROLLBACK;
```

---

### Blocos **A.3.1** a **A.3.9**

**Objetivo / Decisão / SQL:** Conforme [024.3 A.3](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md) — nove scripts separados (companies counts, status, licenses, duplicatas, buckets, academy_subscriptions, student_academy_links, invites).

**Gate:** Executar cada um **somente** se a tabela constar no resultado de **A.1**.

**Interpretação agregada:**

- `companies_total = 0` → sem B2B provisionado.
- `with_master_code = companies_total` → modelo Cakto companies provável.
- `invites_pending` alto → dependência forte de convite individual.
- `duplicate_pairs > 0` → corrigir antes de 024.6.

---

### Bloco **A.4** — RPCs no catálogo

**SQL:** (idêntico a 024.3 A.4)

**Esperado:** Linhas por função existente; `security_definer` = true nas RPCs de negócio.  
**Decisão:** Comparar lista com repo 011/013/012; ausência de `preview_coupon_code` → Hosted pré-020a.

---

### Bloco **A.5** — Constraints B2B

**SQL:** (idêntico a 024.3 A.5)

**Decisão:** Confirmar `UNIQUE (company_id, user_id)` em `company_licenses`.

---

## 8. Pacote SQL — Blocos herdados 024.5 / 024.5.1

### Bloco **I.3.1** — Privilégio EXECUTE (anon / authenticated)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_exec
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'validate_master_code', 'redeem_master_code',
    'preview_academy_activation_code', 'redeem_academy_activation_code',
    'validate_and_apply_coupon', 'preview_coupon_code',
    'generate_master_code', 'get_active_licenses_count'
  )
ORDER BY p.proname, args;
ROLLBACK;
```

**Decisão:** `anon_exec = true` em `validate_master_code` → exige REVOKE na 024.6.

---

### Bloco **I.3.2** — Volume cupons

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS coupons_total,
       COUNT(*) FILTER (WHERE current_uses > 0) AS coupons_with_uses
FROM public.coupons;
SELECT COUNT(*) AS links_total FROM public.user_coupon_links;
ROLLBACK;
```

---

### Bloco **I.3.3** — Convites (redundante opcional se A.3.9 executado)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) FILTER (WHERE status = 'pending') AS invites_pending,
       COUNT(*) FILTER (WHERE status = 'accepted') AS invites_accepted
FROM public.invites;
ROLLBACK;
```

---

### Bloco **I.3.4** — RLS habilitado

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname, c.relrowsecurity
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'companies', 'company_licenses', 'invites',
    'coupons', 'user_coupon_links', 'academy_subscriptions',
    'student_academy_links'
  )
ORDER BY c.relname;
ROLLBACK;
```

---

### Bloco **I.3.5** — Índices one_active

```sql
BEGIN TRANSACTION READ ONLY;
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname LIKE '%one_active%';
ROLLBACK;
```

---

### Bloco **L1** — Usuários com plano não-free/trial

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS users_paid_like
FROM public.users u
WHERE u.plan_type IS NOT NULL
  AND u.plan_type NOT IN ('free', 'trial');
ROLLBACK;
```

---

### Bloco **L2** — Usuários com vínculo cupom

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(DISTINCT user_id) AS users_with_coupon_link
FROM public.user_coupon_links;
ROLLBACK;
```

---

### Bloco **L3** — Convites aceitos

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS accepted_invites
FROM public.invites
WHERE status = 'accepted';
ROLLBACK;
```

---

## 9. Pacote SQL — Consultas complementares (024.5.2)

### Bloco **C.01** — Tabelas adicionais (comercial + futuro join)

**Objetivo:** Existência de objetos fora do Apêndice A.1.  
**Decisão:** Escopo migração; tracking; promoções.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname, c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'company_memberships', 'join_code_events', 'join_code_attempts',
    'payments', 'invoices', 'cakto_webhooks', 'user_subscriptions',
    'b2b_codes', 'b2b_code_activations', 'promotional_codes',
    'supabase_migrations', 'schema_migrations'
  )
  AND c.relkind IN ('r', 'p')
ORDER BY c.relname;
ROLLBACK;
```

**Esperado:** `company_memberships` / `join_code` tables provavelmente **ausentes** (pré-024.6).  
**Decisão:** `cakto_webhooks` presente → reconciliar com webhook; `schema_migrations` ausente → versão SQL manual (já reportado C4.2).

---

### Bloco **C.02** — Coluna `join_code` e metadados de rotação (só metadados)

**Objetivo:** Verificar se join já foi implantado experimentalmente.  
**Decisão:** Shim `master_code` vs coluna dedicada.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'companies'
  AND column_name IN (
    'join_code', 'join_code_version', 'join_code_rotated_at',
    'join_code_revoked_at', 'master_code', 'payment_status', 'expires_at'
  )
ORDER BY column_name;
ROLLBACK;
```

**Gate:** Erro se `companies` não existir — pular e anotar.

---

### Bloco **C.04** — Políticas RLS (nomes e comandos)

**Objetivo:** Políticas efetivas, não só flag `relrowsecurity`.  
**Decisão:** Divergência 021 cupom; políticas companies.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual IS NOT NULL AS has_using, with_check IS NOT NULL AS has_with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'companies', 'company_licenses', 'coupons', 'user_coupon_links',
    'invites', 'invite_usages', 'academy_subscriptions', 'student_academy_links'
  )
ORDER BY tablename, policyname;
ROLLBACK;
```

**PII:** Expressões `qual` **não** são selecionadas (só booleanos).  
**Decisão:** Políticas permissivas em `coupons` → confirma C4.2.

---

### Bloco **C.05** — Privilégios de tabela (anon / authenticated)

**Objetivo:** CRUD efetivo no cliente.  
**Decisão:** Hardening pré-024.6.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname AS table_name,
       has_table_privilege('anon', c.oid, 'SELECT') AS anon_select,
       has_table_privilege('anon', c.oid, 'INSERT') AS anon_insert,
       has_table_privilege('anon', c.oid, 'UPDATE') AS anon_update,
       has_table_privilege('anon', c.oid, 'DELETE') AS anon_delete,
       has_table_privilege('authenticated', c.oid, 'SELECT') AS auth_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') AS auth_insert,
       has_table_privilege('authenticated', c.oid, 'UPDATE') AS auth_update,
       has_table_privilege('authenticated', c.oid, 'DELETE') AS auth_delete
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN (
    'companies', 'company_licenses', 'coupons', 'user_coupon_links',
    'invites', 'invite_usages'
  )
ORDER BY c.relname;
ROLLBACK;
```

---

### Bloco **C.06** — EXECUTE para `service_role`

**Objetivo:** Webhook e Edge podem chamar `generate_master_code`.  
**Decisão:** Provisionamento Cakto.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_exec
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'generate_master_code', 'validate_master_code', 'redeem_master_code',
    'validate_and_apply_coupon', 'preview_coupon_code'
  )
ORDER BY p.proname, args;
ROLLBACK;
```

---

### Bloco **C.07** — Metadados de definição RPC (sem colar corpo)

**Objetivo:** Confirmar funções existem e tamanho/nome interno sem exportar SQL completo.  
**Decisão:** Versão deployada vs 011/012.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       length(pg_get_functiondef(p.oid)) AS definition_length_chars,
       strpos(lower(pg_get_functiondef(p.oid)), 'for update') > 0 AS has_for_update,
       strpos(lower(pg_get_functiondef(p.oid)), 'payment_status') > 0 AS mentions_payment_status
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'validate_master_code', 'redeem_master_code', 'get_active_licenses_count',
    'validate_and_apply_coupon'
  )
ORDER BY p.proname, args;
ROLLBACK;
```

**Risco exposição:** Não compartilhar colunas derivadas de `pg_get_functiondef` em canais públicos; para o Cursor, colar só **booleans** e `definition_length_chars`.

---

### Bloco **C.08** — Distribuição `payment_status` e `expires_at` (companies)

**Objetivo:** P2 — valores reais no Hosted para a whitelist da RPC join.  
**Decisão:** Filtro `redeem_company_join_code` §024.5.1.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT payment_status, COUNT(*) AS cnt
FROM public.companies
GROUP BY payment_status
ORDER BY payment_status;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS companies_total,
       COUNT(*) FILTER (WHERE expires_at IS NULL) AS expires_null,
       COUNT(*) FILTER (WHERE expires_at IS NOT NULL AND expires_at > now()) AS expires_future,
       COUNT(*) FILTER (WHERE expires_at IS NOT NULL AND expires_at <= now()) AS expires_past
FROM public.companies;
ROLLBACK;
```

**Gate:** Só se `companies` existe.

---

### Bloco **C.09** — Triggers cupom / convite / licenças

**Objetivo:** Confirmar triggers increment/decrement e updated_at.  
**Decisão:** Modelo pré/pós 020b.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname AS table_name,
       t.tgname AS trigger_name,
       pg_get_triggerdef(t.oid, true) AS trigger_definition
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND NOT t.tgisinternal
  AND c.relname IN ('user_coupon_links', 'coupons', 'invites', 'company_licenses')
ORDER BY c.relname, t.tgname;
ROLLBACK;
```

**PII:** Definição de trigger é metadado — OK.

---

### Bloco **C.10** — Constraints em cupons e invites

**Objetivo:** UNIQUE em `coupons.code`, FKs invites.  
**Decisão:** Cutover e backfill.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT rel.relname AS table_name, con.conname, con.contype, pg_get_constraintdef(con.oid, true) AS def
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN ('coupons', 'user_coupon_links', 'invites', 'invite_usages')
  AND con.contype IN ('u', 'p', 'f', 'c')
ORDER BY rel.relname, con.conname;
ROLLBACK;
```

---

### Bloco **C.11** — Cupons por estado (sem códigos)

**Objetivo:** Volume ativo/esgotado.  
**Decisão:** Prioridade migração T5.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS coupons_total,
       COUNT(*) FILTER (WHERE is_active = true) AS active_true,
       COUNT(*) FILTER (WHERE is_active = false) AS active_false,
       COUNT(*) FILTER (
         WHERE max_uses IS NOT NULL AND current_uses >= max_uses
       ) AS exhausted_by_counter
FROM public.coupons;
ROLLBACK;
```

**Gate:** Ajustar nomes de colunas se A.2 divergir (`is_active` vs legado).

---

### Bloco **C.12** — `invite_usages`

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS invite_usages_total
FROM public.invite_usages;
ROLLBACK;
```

---

### Bloco **C.13** — Pagamentos por provedor

**Objetivo:** Dependência comercial Cakto vs Stripe.  
**Decisão:** Impacto remover cupom.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT payment_provider, status, COUNT(*) AS cnt
FROM public.payments
GROUP BY payment_provider, status
ORDER BY payment_provider, status;
ROLLBACK;
```

**Gate:** Tabela `payments` ausente → pular (C.01).

---

### Bloco **C.14** — Assinaturas usuário (Stripe B2C)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT status, COUNT(*) AS cnt
FROM public.user_subscriptions
GROUP BY status
ORDER BY status;
ROLLBACK;
```

---

### Bloco **C.15** — Eventos Cakto (idempotência)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS cakto_webhooks_total
FROM public.cakto_webhooks;
ROLLBACK;
```

---

### Bloco **C.16** — Empresas com metadados Cakto (contagem)

**Objetivo:** Provar provisionamento webhook sem expor IDs de transação.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS companies_total,
       COUNT(*) FILTER (WHERE cakto_transaction_id IS NOT NULL) AS with_cakto_tx,
       COUNT(*) FILTER (WHERE cakto_checkout_id IS NOT NULL) AS with_cakto_checkout
FROM public.companies;
ROLLBACK;
```

**Gate:** Só se colunas existirem (A.2); se erro “column does not exist”, registrar divergência schema.

---

### Bloco **C.17** — Rastreamento de migrations

```sql
BEGIN TRANSACTION READ ONLY;
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations'
    AND table_name = 'schema_migrations'
) AS has_supabase_schema_migrations,
EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public'
    AND table_name = 'schema_migrations'
) AS has_public_schema_migrations;
ROLLBACK;
```

---

### Bloco **C.18** — Reconciliação invites aceitos × licenças (agregado)

**Objetivo:** Estimar gap C7 sem JOIN exposto linha a linha.  
**Decisão:** Necessidade backfill.  
**SQL:**

```sql
BEGIN TRANSACTION READ ONLY;
WITH accepted AS (
  SELECT COUNT(DISTINCT academy_id) AS academies_with_accepted_invites,
         COUNT(*) AS accepted_invite_rows
  FROM public.invites
  WHERE status = 'accepted'
),
licensed AS (
  SELECT COUNT(DISTINCT company_id) AS companies_with_active_licenses,
         COUNT(*) AS active_license_rows
  FROM public.company_licenses
  WHERE status = 'active'
)
SELECT accepted.academies_with_accepted_invites,
       accepted.accepted_invite_rows,
       licensed.companies_with_active_licenses,
       licensed.active_license_rows
FROM accepted, licensed;
ROLLBACK;
```

**Interpretação:** `accepted_invite_rows` >> `active_license_rows` sugere ingresso sem vaga contabilizada.

**Gate:** `invites` e `company_licenses` devem existir.

---

## 10. Lacunas identificadas (resumo)

| ID | Lacuna | Bloco mitigador |
|----|--------|-----------------|
| LAC-01 | Policies RLS detalhadas | C.04 |
| LAC-02 | Grants tabela anon/auth | C.05 |
| LAC-03 | `service_role` RPC | C.06 |
| LAC-04 | Corpo RPC vs repo (FOR UPDATE, payment_status) | C.07 |
| LAC-05 | Valores `payment_status` reais | C.08 |
| LAC-06 | Triggers cupom | C.09 |
| LAC-07 | `company_memberships` / `join_code` futuro | C.01, C.02 |
| LAC-08 | Comercial Cakto/Stripe | C.13–C.16 |
| LAC-09 | Versão migrations | C.17 |
| LAC-10 | Gap invites vs licenses | C.18 |
| LAC-11 | `promotional_codes` / `b2b_codes` | C.01 |

**Não coberto (fora de SQL read-only):** logs de chamada API `check_coupon_payment_access`; painel Cakto; Stripe Dashboard.

---

## 11. Matriz: consulta → decisão arquitetural (024.5.1)

| Bloco(s) | Decisão / critério 024.6 |
|----------|---------------------------|
| A.1, C.01 | FSOT `companies` + company_licenses |
| A.3, C.18 | Backfill invites; risco vagas |
| I.3.1, C.06 | ACL join preview/redeem |
| C.07 | Validação `payment_status` em 011 |
| C.08 | Whitelist P2 |
| C.04, C.05, I.3.4 | Hardening RLS cupom/companies |
| I.3.2, C.11, L1, L2 | Plano migração cupom P3 |
| C.13–C.16 | Webhook Cakto preservado |
| C.02 | Se `join_code` já existe — não reaplicar migration cega |
| I.3.5, A.5 | Multi-vínculo / one_active |
| C.17 | Expectativa vs migrations repo |

---

## 12. Confirmações formais (FASE 024.5.2)

1. **Consultas revisadas:** Apêndice A.0–A.5; I.3.1–I.3.5; L1–L3; complementares C.01–C.18.  
2. **Consultas complementares:** §9 (C.01–C.18).  
3. **Lacunas:** §10.  
4. **Riscos de exposição:** §5.  
5. **Ordem de execução:** §6.  
6. **Nenhuma consulta executada no Hosted pelo agente/Cursor:** **CONFIRMADO.**  
7. **Nenhum código, migration ou dado alterado:** **CONFIRMADO.**  
8. **Arquivo criado:** `docs/FASE_024_5_2_PREPARACAO_VALIDACAO_APENDICE_A.md`  
9. **Outros arquivos modificados:** **Nenhum.**

---

## 13. Próximo passo humano

1. Executar pacote na ordem §6.  
2. Colar resultados agregados (tabelas pequenas, sem PII) em nova mensagem ou anexo `FASE_024_5_3_RESULTADOS_APENDICE_A.md` (fase futura).  
3. Atualizar critérios §9.3 de [024.5.1](./FASE_024_5_1_FECHAMENTO_ARQUITETURAL_JOIN_CODE.md) quando P1–P3 tiverem evidência.

---

**Fim do relatório FASE 024.5.2.**