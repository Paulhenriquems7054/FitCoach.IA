# FASE 046.9 — Correção final do T6.4 e precisão sobre exposição PostgREST

**Projeto:** FitCoach.IA  
**Tipo:** auditoria READ-ONLY + correção **documental**  
**Referência:** Fase 046.8  
**Data:** 2025-12-03

Nenhuma migration (026–029), função, ACL, policy ou código de aplicação foi alterada. Nenhum SQL executado no Hosted. Fase 047 não iniciada.

---

## 1. Problemas identificados na Fase 046.8

| ID | Problema |
|----|----------|
| Q1 | `public_table_acl` com `bool_or` apenas sobre linhas `grantee = 0`: `LEFT JOIN` na consulta principal produzia **`NULL`** nas colunas `public_acl_*` quando não havia linha agregada (interpretação ambígua vs “sem privilégio”). |
| Q2 | `SELECT * FROM public_acl_detail` em instrução **separada** — CTE **fora de escopo** (inválido em PostgreSQL). |
| Q3 | T6.4 limitado a SELECT/INSERT/UPDATE/DELETE; faltavam **TRUNCATE**, **REFERENCES**, **TRIGGER** e, quando aplicável, **MAINTAIN**. |
| Q4 | Texto sobre PostgREST misturava **GRANT**, **RLS** e **Realtime**; insinuava que RLS governa listagem REST de forma geral. |

---

## 2. Correções realizadas (documentação)

1. **`public_acl_*`:** derivados com `EXISTS` sobre ACL (sempre **boolean** por relação) **e** `COALESCE(..., false)` no `SELECT` final como defesa dupla.
2. **Detalhe PUBLIC:** consulta **T6.4b** autônoma (CTEs redeclaradas).
3. **Privilégios de tabela:** matriz ampliada; **MAINTAIN** condicionado a PostgreSQL **17+** (`server_version_num >= 170000`).
4. **PostgREST:** seção §5 desacoplando schema exposto, GRANT, RLS e Realtime.
5. **T6.0, T6.1, T6.2, T6.3, T6.5:** revisados; escopo de CTE e tratamento de PUBLIC **inalterados e válidos** (iguais à 046.8); reproduzidos abaixo para roteiro único.

---

## 3. Consultas T6.0–T6.3 e T6.5 (validadas — 046.8)

Escopo: **uma instrução = um bloco `WITH` completo**; sem reutilização cross-statement.

### T6.0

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

### T6.1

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

### T6.2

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

### T6.3 (complementar)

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

### T6.5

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

## 4. T6.4 — Tabela `master_claim_attempts` (corrigido)

### 4.1 Versão PostgreSQL (pré-requisito MAINTAIN)

```sql
SELECT
  version() AS server_version,
  current_setting('server_version_num')::int AS version_num,
  current_setting('server_version_num')::int >= 170000 AS supports_maintain_privilege;
```

- **MAINTAIN** (privilégio de relação): PostgreSQL **17+** apenas. Se `supports_maintain_privilege = false`, **omitir** colunas `*_maintain` e não interpretar erro como falha de segurança.

### 4.2 T6.4 — Resumo de privilégios (instrução única)

Privilégios verificados: **SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER** e **MAINTAIN** (se PG ≥ 17).

```sql
WITH rel AS (
  SELECT
    c.oid,
    n.nspname || '.' || c.relname AS qualified_name,
    c.relowner,
    pg_get_userbyid(c.relowner) AS owner_name,
    c.relacl,
    current_setting('server_version_num')::int >= 170000 AS pg17plus
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname = 'master_claim_attempts'
),
acl_exp AS (
  SELECT r.oid, acl.grantee, acl.privilege_type
  FROM rel r
  CROSS JOIN LATERAL aclexplode(
    COALESCE(r.relacl, acldefault('r', r.relowner))
  ) AS acl
),
public_flags AS (
  SELECT
    r.oid,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'SELECT') AS public_acl_select,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'INSERT') AS public_acl_insert,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'UPDATE') AS public_acl_update,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'DELETE') AS public_acl_delete,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'TRUNCATE') AS public_acl_truncate,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'REFERENCES') AS public_acl_references,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'TRIGGER') AS public_acl_trigger,
    EXISTS (SELECT 1 FROM acl_exp e WHERE e.oid = r.oid AND e.grantee = 0 AND e.privilege_type = 'MAINTAIN') AS public_acl_maintain
  FROM rel r
)
SELECT
  r.qualified_name,
  r.owner_name,
  COALESCE(pf.public_acl_select, false) AS public_acl_select,
  COALESCE(pf.public_acl_insert, false) AS public_acl_insert,
  COALESCE(pf.public_acl_update, false) AS public_acl_update,
  COALESCE(pf.public_acl_delete, false) AS public_acl_delete,
  COALESCE(pf.public_acl_truncate, false) AS public_acl_truncate,
  COALESCE(pf.public_acl_references, false) AS public_acl_references,
  COALESCE(pf.public_acl_trigger, false) AS public_acl_trigger,
  CASE WHEN r.pg17plus THEN COALESCE(pf.public_acl_maintain, false) ELSE NULL END AS public_acl_maintain,
  has_table_privilege('anon', r.qualified_name, 'SELECT') AS anon_sel,
  has_table_privilege('anon', r.qualified_name, 'INSERT') AS anon_ins,
  has_table_privilege('anon', r.qualified_name, 'UPDATE') AS anon_upd,
  has_table_privilege('anon', r.qualified_name, 'DELETE') AS anon_del,
  has_table_privilege('anon', r.qualified_name, 'TRUNCATE') AS anon_trunc,
  has_table_privilege('anon', r.qualified_name, 'REFERENCES') AS anon_ref,
  has_table_privilege('anon', r.qualified_name, 'TRIGGER') AS anon_trigger,
  CASE WHEN r.pg17plus THEN has_table_privilege('anon', r.qualified_name, 'MAINTAIN') END AS anon_maintain,
  has_table_privilege('authenticated', r.qualified_name, 'SELECT') AS auth_sel,
  has_table_privilege('authenticated', r.qualified_name, 'INSERT') AS auth_ins,
  has_table_privilege('authenticated', r.qualified_name, 'UPDATE') AS auth_upd,
  has_table_privilege('authenticated', r.qualified_name, 'DELETE') AS auth_del,
  has_table_privilege('authenticated', r.qualified_name, 'TRUNCATE') AS auth_trunc,
  has_table_privilege('authenticated', r.qualified_name, 'REFERENCES') AS auth_ref,
  has_table_privilege('authenticated', r.qualified_name, 'TRIGGER') AS auth_trigger,
  CASE WHEN r.pg17plus THEN has_table_privilege('authenticated', r.qualified_name, 'MAINTAIN') END AS auth_maintain,
  has_table_privilege('service_role', r.qualified_name, 'SELECT') AS sr_sel,
  has_table_privilege('service_role', r.qualified_name, 'INSERT') AS sr_ins,
  has_table_privilege('service_role', r.qualified_name, 'UPDATE') AS sr_upd,
  has_table_privilege('service_role', r.qualified_name, 'DELETE') AS sr_del,
  has_table_privilege('service_role', r.qualified_name, 'TRUNCATE') AS sr_trunc,
  has_table_privilege('service_role', r.qualified_name, 'REFERENCES') AS sr_ref,
  has_table_privilege('service_role', r.qualified_name, 'TRIGGER') AS sr_trigger,
  CASE WHEN r.pg17plus THEN has_table_privilege('service_role', r.qualified_name, 'MAINTAIN') END AS sr_maintain,
  has_table_privilege(r.owner_name, r.qualified_name, 'SELECT') AS owner_sel,
  has_table_privilege(r.owner_name, r.qualified_name, 'INSERT') AS owner_ins,
  has_table_privilege(r.owner_name, r.qualified_name, 'UPDATE') AS owner_upd,
  has_table_privilege(r.owner_name, r.qualified_name, 'DELETE') AS owner_del
FROM rel r
LEFT JOIN public_flags pf ON pf.oid = r.oid;
```

**Justificativa Q1:** `public_flags` é **1:1** com `rel`; `EXISTS` retorna **false** sem grant PUBLIC; `COALESCE` evita `NULL` se `public_flags` ausente por anomalia de join (relação inexistente → zero linhas em `rel`, não confundir com “sem grant”).

**Distinção de camadas:**

| Colunas | Significado |
|---------|-------------|
| `public_acl_*` | Entrada **PUBLIC** (`grantee = 0`) na ACL efetiva da relação. |
| `anon_*`, `auth_*`, `sr_*` | Privilégio **efetivo** do papel (herança incluída). |
| `owner_*` | Proprietário (`relowner`). |
| `*_maintain` NULL | PG &lt; 17 — privilégio **não avaliado** (não é “negado”). |

**Repo (028/029):** `REVOKE ALL` para PUBLIC, anon, authenticated na tabela — espera-se `public_acl_* = false` e `anon_*` / `auth_*` **false** nos privilégios listados. **`service_role`:** sem GRANT na tabela no repositório — registrar valores **observados** em staging; **não** prescrever `true`/`false`.

### 4.3 T6.4b — Detalhe ACL PUBLIC (consulta independente)

```sql
WITH rel AS (
  SELECT
    c.oid,
    c.relname,
    c.relowner,
    c.relacl
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname = 'master_claim_attempts'
)
SELECT
  rel.relname,
  CASE WHEN acl.grantee = 0 THEN 'PUBLIC' ELSE (acl.grantee)::regrole::text END AS grantee_label,
  acl.privilege_type,
  acl.is_grantable,
  CASE WHEN rel.relacl IS NULL THEN 'default_acl' ELSE 'relacl' END AS acl_source
FROM rel
CROSS JOIN LATERAL aclexplode(
  COALESCE(rel.relacl, acldefault('r', rel.relowner))
) AS acl
WHERE acl.grantee = 0
ORDER BY acl.privilege_type;
```

---

## 5. PostgREST, GRANT, RLS e Realtime (precisão)

1. **Schema / API exposta** — O PostgREST do Supabase atende sobre schemas configurados (em geral `public` e outros permitidos no projeto). Uma relação **só é candidata** à API REST se estiver num schema exposto **e** o serviço a incluir no cache de schema. Isso é **configuração de produto**, independente deste repositório.

2. **GRANT (privilégio de relação)** — Para `anon` / `authenticated` executarem operações REST **sobre a tabela**, o papel precisa do privilégio adequado (ex. SELECT) **na relação**, salvo caminhos que usem outro papel (ex. JWT `service_role`, RPC `SECURITY DEFINER`). **Sem GRANT**, o PostgREST tipicamente **não** expõe CRUD da tabela ao cliente, mesmo que a tabela exista em `public`.

3. **RLS (Row Level Security)** — Controla **quais linhas** um papel pode ver/alterar **depois** que o acesso à relação foi autorizado. RLS **não substitui** GRANT: uma relação pode ter RLS desligado e ainda estar **inacessível** aos papéis de API se faltarem privilégios. RLS ligado **sem** políticas permissivas tende a **negar** linhas. **Não** é requisito universal “ter RLS” para a relação aparecer no schema cache; o que importa para o cliente é a **combinação** config + GRANT + políticas.

4. **Realtime (publicação)** — Mecanismo **distinto** do REST: tabelas na publicação `supabase_realtime` podem emitir eventos para clientes inscritos, sujeitos a políticas Realtime e autenticação. Uma tabela **sem** privilégio REST ainda pode exigir auditoria separada se estiver publicada para Realtime.

**Conclusão de segurança (documental):** ausência de GRANT para `anon`/`authenticated` em `master_claim_attempts` é **evidência forte** de que o caminho REST padrão **não** deve manipular a tabela, mas **não** substitui verificação de: configuração de schema, RPCs DEFINER, `service_role`, jobs `postgres`, nem publicação Realtime. Ausência de RLS **não** equivale automaticamente a “seguro” nem a “inseguro” — depende dos privilégios e demais vetores.

---

## 6. Critérios de aprovação (T6.4 + purge via T6.2)

### `purge_master_claim_attempts` (T6.2 — inalterado 046.8)

| Papel / ACL | EXECUTE |
|-------------|---------|
| PUBLIC (`public_has_execute_on_acl`) | **false** |
| anon / authenticated (efetivo) | **false** |
| service_role (efetivo) | **true** |
| owner (efetivo) | **true** |

### `master_claim_attempts` (T6.4)

| Verificação | Esperado (pós migrations repo) |
|-------------|----------------------------------|
| `public_acl_*` (todas as colunas booleanas, exceto maintain se PG&lt;17) | **false** |
| anon / authenticated — SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER | **false** |
| owner — SELECT (amostra) | **true** |
| service_role | **Apenas registrar** (sem grant explícito na tabela no repo) |
| MAINTAIN | Avaliar só se PG ≥ 17; senão **NULL** = não avaliado |

---

## 7. Limitações

- Consultas **não executadas** no Hosted nesta fase.
- Validação sintática por **revisão estática** do SQL (sem engine local obrigatório).
- `information_schema` (T6.3) permanece complementar.
- PostgREST/Realtime exigem checagem no **painel / config** do projeto, fora do catálogo SQL.

---

## 8. Confirmação de escopo

| Artefato | Modificado |
|----------|------------|
| Migrations 026–029 | **Não** |
| Código de aplicação | **Não** |
| `FASE_046_9_CORRECAO_FINAL_T6_4.md` | **Criado** |

---

## 9. Veredito

### **APROVADA PARA STAGING**

O roteiro T6 (versão 046.9), em especial **T6.4** e a seção PostgREST, está **tecnicamente consistente** (CTEs por instrução, PUBLIC sem `has_*('PUBLIC')` em funções — cf. 046.8 — booleanos explícitos na tabela, privilégios ampliados, MAINTAIN versionado).

Aprovação limitada à **qualidade documental** do pacote de validação local; **não** comprova estado do Hosted nem migrations aplicadas.

**Fase 047 não iniciada.** Aguardar avaliação humana e execução do T6 em staging.

---

*Fim do relatório FASE 046.9.*