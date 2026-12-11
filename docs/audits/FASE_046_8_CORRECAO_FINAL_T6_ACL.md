# FASE 046.8 — Correção final do T6: PUBLIC, privilégios efetivos e escopo das CTEs

**Projeto:** FitCoach.IA  
**Tipo:** auditoria READ-ONLY + correção **documental** do roteiro T6  
**Referências:** 046.5, 046.6, 046.7  
**Data:** 2025-12-03

Nenhuma migration (026–029), função, ACL ou policy foi alterada. Nenhum SQL executado no Hosted. Fase 047 não iniciada.

---

## 1. Problemas encontrados na Fase 046.7

| ID | Problema | Impacto |
|----|----------|---------|
| P1 | `has_function_privilege('PUBLIC', oid, 'EXECUTE')` e `has_table_privilege('PUBLIC', ...)` | Trata PUBLIC como papel invocável como os demais; mistura pseudo-papel com papéis reais do Supabase. |
| P2 | CTE `targets` declarada na primeira instrução e reutilizada na consulta do **proprietário** em instrução **separada** | **Inválido** em PostgreSQL (escopo de CTE é por statement). |
| P3 | Critério PUBLIC só via `has_*_privilege('PUBLIC')` | Não separa ACL nominal de PUBLIC (`grantee = 0`) dos privilégios efetivos de anon/authenticated (herança). |
| P4 | T6.4 sem distinção ACL explícita vs efetiva para tabela | Leitura incompleta de `relacl` / defaults. |

---

## 2. Correções realizadas

1. **PUBLIC (funções e tabela):** inspeção via `aclexplode(COALESCE(acl_col, acldefault(tipo, owner)))` com **`acl.grantee = 0`**; exibição com `CASE WHEN acl.grantee = 0 THEN 'PUBLIC' ELSE (acl.grantee)::regrole::text END` (evita ambiguidade de `0::regrole`).
2. **Papéis reais:** `has_function_privilege` / `has_table_privilege` apenas para **`anon`**, **`authenticated`**, **`service_role`** e o **nome do proprietário** (`pg_get_userbyid(proowner)`).
3. **Proprietário:** mesma instrução SQL que o restante do T6.2 (uma única CTE `targets`), sem assumir `postgres`.
4. **T6.4:** PUBLIC somente por ACL de relação (`acldefault('r', relowner)`); papéis por `has_table_privilege` em SELECT, INSERT, UPDATE, DELETE.
5. **Assinaturas:** mantidas as da 046.7 (confirmadas em 028/029).

**Validação sintática:** consultas revisadas por inspeção estática (palavras-chave, escopo CTE, aliases). **Não** há execução nesta fase contra o PostgreSQL do projeto; isso **não** substitui T6 em staging.

---

## 3. Assinaturas de referência (inalteradas)

| Função | Identidade `pg_get_function_identity_arguments` |
|--------|---------------------------------------------------|
| `redeem_master_code` | `text` |
| `_redeem_master_code_apply` | `uuid, companies` |
| `_master_claim_reserve_attempt` | `uuid, uuid, uuid` |
| `purge_master_claim_attempts` | `integer, integer` |
| `log_master_claim_attempt` | `uuid, text, uuid` |
| `master_claim_rate_limited` | `uuid, integer, integer` |
| `master_claim_company_rate_limited` | `uuid, uuid, integer, integer` |
| `provision_company_for_platform_super_admin` | `jsonb` |

**ACL no repositório (tabela):** 028/029 — `REVOKE ALL` em **PUBLIC**, **anon**, **authenticated**; **sem** `GRANT` na tabela para `service_role`. Acesso a dados da tabela pelo app cliente espera-se **negado**; `purge` usa função `SECURITY DEFINER` + `EXECUTE` para `service_role`.

---

## 4. Consultas T6.0–T6.5 (completas, corrigidas)

Executar **apenas** em staging após apply **027→028→029**, com papel de leitura no catálogo (ex. owner read-only ou migration audit).

### T6.0 — Inventário e `proacl IS NULL`

```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  pg_get_userbyid(p.proowner) AS owner_name,
  p.proacl IS NULL AS proacl_is_null
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    '_master_claim_reserve_attempt',
    'purge_master_claim_attempts',
    'log_master_claim_attempt',
    'master_claim_rate_limited',
    'master_claim_company_rate_limited',
    'provision_company_for_platform_super_admin'
  )
ORDER BY p.proname, args;
```

### T6.1 — ACL declarada + ACL padrão (funções)

```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  CASE
    WHEN acl.grantee = 0 THEN 'PUBLIC'
    ELSE (acl.grantee)::regrole::text
  END AS grantee_label,
  acl.privilege_type,
  acl.is_grantable,
  CASE WHEN p.proacl IS NULL THEN 'default_acl' ELSE 'proacl' END AS acl_source
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN LATERAL aclexplode(
  COALESCE(p.proacl, acldefault('f', p.proowner))
) AS acl
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    '_master_claim_reserve_attempt',
    'purge_master_claim_attempts',
    'log_master_claim_attempt',
    'master_claim_rate_limited',
    'master_claim_company_rate_limited',
    'provision_company_for_platform_super_admin'
  )
ORDER BY p.proname, args, grantee_label, acl.privilege_type;
```

**Leitura PUBLIC (funções):** filtrar linhas `grantee_label = 'PUBLIC' AND privilege_type = 'EXECUTE'`.

### T6.2 — Privilégio efetivo (uma única instrução; sem `has_*('PUBLIC')`)

```sql
WITH targets AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS args,
    p.proowner,
    pg_get_userbyid(p.proowner) AS owner_name
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'redeem_master_code',
      '_redeem_master_code_apply',
      '_master_claim_reserve_attempt',
      'purge_master_claim_attempts',
      'log_master_claim_attempt',
      'master_claim_rate_limited',
      'master_claim_company_rate_limited',
      'provision_company_for_platform_super_admin'
    )
),
public_execute_acl AS (
  SELECT
    t.oid,
    EXISTS (
      SELECT 1
      FROM pg_proc p
      CROSS JOIN LATERAL aclexplode(
        COALESCE(p.proacl, acldefault('f', p.proowner))
      ) AS acl
      WHERE p.oid = t.oid
        AND acl.grantee = 0
        AND acl.privilege_type = 'EXECUTE'
    ) AS public_has_execute_on_acl
  FROM targets t
)
SELECT
  t.proname,
  t.args,
  t.owner_name,
  pea.public_has_execute_on_acl,
  has_function_privilege('anon', t.oid, 'EXECUTE') AS anon_effective_execute,
  has_function_privilege('authenticated', t.oid, 'EXECUTE') AS authenticated_effective_execute,
  has_function_privilege('service_role', t.oid, 'EXECUTE') AS service_role_effective_execute,
  has_function_privilege(t.owner_name, t.oid, 'EXECUTE') AS owner_effective_execute
FROM targets t
JOIN public_execute_acl pea ON pea.oid = t.oid
ORDER BY t.proname, t.args;
```

**Notas:**

- **`public_has_execute_on_acl`:** EXECUTE concedido a PUBLIC na ACL efetiva (explícita ou default). Após REVOKE da 029, espera-se **`false`** para helpers e purge.
- **`anon_effective_execute` / `authenticated_effective_execute`:** incluem efeito de herança (ex. antigo grant via PUBLIC se ainda efetivo no cluster).
- **`service_role_effective_execute`:** apenas EXECUTE; **não** inferir de `rolbypassrls` (consulta separada opcional abaixo).
- **`owner_effective_execute`:** deve ser **`true`** (propriedade).

**Opcional (informativo — BYPASSRLS ≠ EXECUTE):**

```sql
SELECT rolname, rolbypassrls, rolsuper
FROM pg_roles
WHERE rolname IN ('anon', 'authenticated', 'service_role');
```

### T6.3 — `information_schema.routine_privileges` (complementar)

```sql
SELECT routine_name, grantee, privilege_type, specific_name
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'purge_master_claim_attempts',
    'redeem_master_code',
    'provision_company_for_platform_super_admin',
    '_master_claim_reserve_attempt',
    'log_master_claim_attempt'
  )
  AND privilege_type = 'EXECUTE'
ORDER BY routine_name, grantee;
```

**Uso:** triagem humana; **não** prova PUBLIC nem privilégio efetivo.

### T6.4 — Tabela `master_claim_attempts` (PUBLIC por ACL; papéis por `has_table_privilege`)

```sql
WITH rel AS (
  SELECT
    c.oid,
    n.nspname || '.' || c.relname AS qualified_name,
    c.relowner,
    pg_get_userbyid(c.relowner) AS owner_name,
    c.relacl
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname = 'master_claim_attempts'
),
public_table_acl AS (
  SELECT
    r.oid,
    bool_or(acl.privilege_type = 'SELECT') AS public_acl_select,
    bool_or(acl.privilege_type = 'INSERT') AS public_acl_insert,
    bool_or(acl.privilege_type = 'UPDATE') AS public_acl_update,
    bool_or(acl.privilege_type = 'DELETE') AS public_acl_delete
  FROM rel r
  CROSS JOIN LATERAL aclexplode(
    COALESCE(r.relacl, acldefault('r', r.relowner))
  ) AS acl
  WHERE acl.grantee = 0
  GROUP BY r.oid
),
public_acl_detail AS (
  SELECT
    r.oid,
    CASE WHEN acl.grantee = 0 THEN 'PUBLIC' ELSE (acl.grantee)::regrole::text END AS grantee_label,
    acl.privilege_type,
    CASE WHEN r.relacl IS NULL THEN 'default_acl' ELSE 'relacl' END AS acl_source
  FROM rel r
  CROSS JOIN LATERAL aclexplode(
    COALESCE(r.relacl, acldefault('r', r.relowner))
  ) AS acl
  WHERE acl.grantee = 0
)
SELECT
  r.qualified_name,
  r.owner_name,
  pta.public_acl_select,
  pta.public_acl_insert,
  pta.public_acl_update,
  pta.public_acl_delete,
  has_table_privilege('anon', r.qualified_name, 'SELECT') AS anon_sel,
  has_table_privilege('anon', r.qualified_name, 'INSERT') AS anon_ins,
  has_table_privilege('anon', r.qualified_name, 'UPDATE') AS anon_upd,
  has_table_privilege('anon', r.qualified_name, 'DELETE') AS anon_del,
  has_table_privilege('authenticated', r.qualified_name, 'SELECT') AS auth_sel,
  has_table_privilege('authenticated', r.qualified_name, 'INSERT') AS auth_ins,
  has_table_privilege('authenticated', r.qualified_name, 'UPDATE') AS auth_upd,
  has_table_privilege('authenticated', r.qualified_name, 'DELETE') AS auth_del,
  has_table_privilege('service_role', r.qualified_name, 'SELECT') AS sr_sel,
  has_table_privilege('service_role', r.qualified_name, 'INSERT') AS sr_ins,
  has_table_privilege('service_role', r.qualified_name, 'UPDATE') AS sr_upd,
  has_table_privilege('service_role', r.qualified_name, 'DELETE') AS sr_del
FROM rel r
LEFT JOIN public_table_acl pta ON pta.oid = r.oid;

-- Detalhe PUBLIC na ACL da tabela (opcional)
SELECT * FROM public_acl_detail ORDER BY privilege_type;
```

**Interpretação:**

| Camada | O que mede |
|--------|------------|
| `public_acl_*` | Privilégio de **PUBLIC** na ACL efetiva da relação. |
| `has_table_privilege(anon|authenticated|...)` | Privilégio **efetivo** do papel (herança incluída). |

**Repo:** espera-se `public_acl_*` e colunas anon/auth **false** para as quatro operações. **`service_role`:** sem GRANT explícito na tabela no repo — valor **empírico** em staging (pode diferir se o papel tiver grants globais no cluster); **não** inventar expectativa além do documentado.

**Exposição além de GRANT:** PostgREST só expõe relações com GRANT + RLS/publicação; ausência de RLS **não** é vulnerabilidade automática se API roles não têm privilégio de tabela — mas validar também **publicação `supabase_realtime` / API schema** em auditoria operacional separada.

### T6.5 — RLS e FORCE RLS

```sql
SELECT
  c.relname,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'master_claim_attempts';
```

---

## 5. Critérios de aprovação (staging, pós-apply)

### Função `purge_master_claim_attempts(integer, integer)` (linha T6.2)

| Verificação | Esperado |
|-------------|----------|
| `public_has_execute_on_acl` | `false` |
| `anon_effective_execute` | `false` |
| `authenticated_effective_execute` | `false` |
| `service_role_effective_execute` | **`true`** (GRANT explícito 029) |
| `owner_effective_execute` | **`true`** (qualquer `owner_name` real) |

### Tabela `master_claim_attempts` (T6.4)

| Verificação | Esperado |
|-------------|----------|
| PUBLIC (`public_acl_*`) | **false** para SELECT, INSERT, UPDATE, DELETE |
| anon / authenticated (`has_table_privilege`) | **false** nas quatro operações |
| service_role | **Registrar valor observado** (repo não define GRANT na tabela) |
| T6.5 | Informar `rls_enabled` / `rls_forced` (ausência aceitável se T6.4 API negativa) |

### Demais funções do pacote (T6.2)

| Função | PUBLIC ACL EXECUTE | anon | authenticated | service_role |
|--------|-------------------|------|---------------|--------------|
| `redeem_master_code` | false | false | **true** | false* |
| `provision_company_*` | false | false | **true** | false* |
| Helpers (`_*`, `log_*`, `master_claim_rate_*`) | false | false | false | false* |

\*Sem GRANT `service_role` no repo; efetivo deve ser **false** salvo configuração extra não presente nas migrations analisadas.

---

## 6. Limitações das verificações

1. Consultas catálogo não provam comportamento do **PostgREST** sem teste HTTP.
2. `has_*_privilege` depende dos papéis **`anon` / `authenticated` / `service_role`** existirem no cluster.
3. ACL default depende do **owner** da função/tabela no momento do apply.
4. Inspeção estática 046.8 **não** executou SQL no engine.
5. Não afirma estado do **Hosted** nem apply das migrations.

---

## 7. Confirmação de escopo

| Item | Alterado? |
|------|-----------|
| Migrations 026, 027, 028, 029 | **Não** |
| Outros arquivos SQL / código | **Não** |
| Este relatório `FASE_046_8_*.md` | **Criado** |

---

## 8. Veredito

### **APROVADA PARA STAGING**

O **roteiro T6.0–T6.5** corrigido nesta fase é **tecnicamente válido** em PostgreSQL (escopo de CTE, PUBLIC via `grantee = 0`, separação ACL vs `has_*_privilege`), alinhado às migrations **028/029** do repositório local, e adequado para validação **posterior** em staging.

A aprovação refere-se **somente** à qualidade do **pacote documentado** e das **consultas**; **não** declara Hosted protegido nem migrations aplicadas.

**Fase 047 não iniciada.** Aguardar avaliação humana e execução do T6 em staging.

---

*Fim do relatório FASE 046.8.*