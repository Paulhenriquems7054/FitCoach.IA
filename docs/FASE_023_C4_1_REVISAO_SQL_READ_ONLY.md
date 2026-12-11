# FASE 023-C.4.1 — Revisão do pacote SQL READ-ONLY (diagnóstico Hosted)

**Projeto:** FitCoach.IA  
**Project Ref alvo:** `dbugchiwqwnrnnnsszel` (produção — execução **manual** pelo usuário no Dashboard)  
**Data:** 2026-11-24  
**Validação:** Fase 023-C.4.1.1 (2026-11-24) — ver §17; Fase 023-C.4.1.2 (2026-11-24) — ver §18; Fase 023-C.4.1.3 (2026-11-24) — ver §19.  
**Escopo:** Auditoria **local** do Apêndice D de `FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md`.  
**Relatório C.4 original:** **não sobrescrito** (apenas referência cruzada adicionada).

---

## 1. Objetivo e escopo

Revisar tecnicamente o SQL de diagnóstico, corrigir pressupostos não comprovados e entregar blocos **independentes**, somente **SELECT** / inspeção de catálogo, sem executar funções de negócio.

**Nesta fase:** nenhuma conexão ao Hosted, nenhuma execução SQL remota.

---

## 2. Restrições de segurança (C4.1)

Cumpridas nesta fase: sem Hosted, sem migrations, sem alteração de 020a/020b/021 (inspeção: arquivos intactos), sem `.env`, sem commit/push.

---

## 3. Evidência local sobre o schema (repo)

| Objeto | Fonte repo | Notas |
|--------|-----------|--------|
| `public.coupons` | `schema.sql`, `migration_add_plan_voice_chat_controls.sql`, Cakto legado | `code TEXT NOT NULL UNIQUE` (**literal**, não `upper(trim)` no índice) |
| `public.user_coupon_links` | `migration_criar_sistema_cupons_cakto.sql` | Coluna **`id UUID PK`**; `UNIQUE (user_id, coupon_id)`; FK `user_id → public.users(id)` |
| `public.users` | `schema.sql`, migrations billing | Perfil app; apply cupom atualiza `plan_type` (012/020b) |
| Normalização de código | 020a, 020b, 012 | Comparação com `upper(trim(...))` na **lógica RPC**, não na constraint UNIQUE |
| `current_uses` | Legado 012: incremento no apply **sem** vínculo; Cakto: triggers em `user_coupon_links`; 020b: contador só na RPC + vínculo | **`current_uses = COUNT(links)` não é invariável** no Hosted atual |
| `coupon_apply` | 019 / 020b | **GUC** `app.trusted_billing_mutation`, **não** é função SQL |
| `supabase_migrations.schema_migrations` | Convenção Supabase CLI | Pode não existir se só SQL manual no Dashboard; colunas podem variar (`version`, `name`, `statements`) |

**Produção pode divergir** do repo — **Bloco 2** confirma existência de tabelas antes de 3/5/6.

---

## 4. Problemas do Apêndice D original → correções

| Consulta / tema | Problema | Correção | Justificativa |
|-----------------|----------|----------|---------------|
| D.1 `schema_migrations` | Sem checagem de schema/tabela; falha 42P01 | Bloco 1 com `information_schema` + listagem de colunas | Ambientes só-manual podem não ter tabela |
| D.1 colunas `version`, `name` | Podem faltar; `SELECT *` expõe `statements` | Bloco 1d: só `version`, `name`; tabela de adaptação no 1c | Compatibilidade e custo |
| D.2 tabelas particionadas | `relkind = 'r'` omite `p` | Bloco 2: `relkind IN ('r','p')` + `kind_label` | Particionada ≠ inexistente |
| D.2 `::regclass` em tabela ausente | Erro imediato | Join por `pg_class.relname` + bloco “existência” | Sem regclass em nomes inexistentes |
| D.2 constraints | `IN ('public.coupons'::regclass, …)` | `JOIN pg_class` + filtro `relname` | Idem |
| D.3 lista fixa | `coupon_apply` não é função | Removido; nota sobre GUC | Evitar falso negativo |
| D.3 metadados | Sem `proacl`, `proconfig`, owner, overloads | Bloco 3 expandido + `pg_get_functiondef` (catálogo) | Segurança / 020a search_path |
| D.3 ACL / PUBLIC | `has_function_privilege('PUBLIC', …)` inválido | ACL com `CASE grantee=0`; EXECUTE a PUBLIC só via `aclexplode`; efetivo só em roles reais | Pseudo-papel PUBLIC |
| D.4 grants | Só `information_schema.role_table_grants` | `relacl` + `aclexplode` + `has_table_privilege` | Privilégios herdados / PUBLIC (grantee 0) |
| D.4 roles | `anon` pode não existir em PG puro | Checar `pg_roles` antes | Supabase tem roles; consulta defensiva |
| D.5 dup códigos `upper(trim)` | Não equivale a UNIQUE em `code` | Contagem agregada; rotular **exploratório** | Negócio vs constraint literal |
| D.5 dup vínculos | Retornava `user_id`, `coupon_id` | Só `COUNT(*)` de grupos duplicados | Reduz exposição |
| D.5 órfãos | Presume `public.users` | Checar FK real + existência `public.users` | Confirmar alvo do FK |
| D.5 `current_uses` vs links | Tratado como teste conclusivo | Contagens agregadas + classificação **exploratório** | Legado 012 sem links |
| D.5 delta por `coupon_id` | Expõe IDs | `COUNT(*)` de cupons com delta ≠ 0 | Privacidade |
| D.5 `max_uses` | Schema repo: `NOT NULL` | Manter `current_uses > max_uses`; nota se coluna anulável no Hosted | Documentar NULL |
| D.6 inativo/expirado | Parecia inconsistência | **Informativo** | Estado de negócio |
| D.7 plano | Parecia erro automático | **Indicador**; 020b prevê `plan_divergence` | Reaplicação sem UPDATE |
| Sessão única gigante | Timeout / mistura estrutural + scan | Blocos 0–5 separados; Grupo 2 após conferir Grupo 1 | Custo operacional |
| `BEGIN READ ONLY` monolito | Editor pode fragmentar | READ ONLY **por bloco** (recomendado) | Controle |

---

## 5. Classificação

### **APROVADO PARA DIAGNÓSTICO MANUAL**

Com **ressalvas operacionais**:

1. Executar **Grupo 1 (estrutural)** antes do Grupo 2.
2. Cada **6.x** exige tabela(s) no **Bloco 2** e **todas** as colunas referenciadas listadas no **Bloco 3** — ver mapa em §10 (Bloco 3) e gates por consulta.
3. Se faltar **tabela** → marcar **consulta não executável**; se faltar **coluna** → idem (não inferir do repo).
4. Consultas de integridade **6.4 / 6.7** são **exploratórias**, não prova de bug.

**Não autoriza** apply de 020a, 020b, 021 nem qualquer escrita.

---

## 6. Dependências entre blocos

```
Bloco 0  → confirmação humana Dashboard (ref)
Bloco 1a–c  → migrations existência/colunas (independente)
Bloco 1d  → registros (somente se 1b = true)
Bloco 2  → existência tabelas cupom/users (gate de TABELA para Bloco 6)
Bloco 3  → estrutura/colunas (requer Bloco 2; gate de COLUNA para cada 6.x — ver mapa §10)
Bloco 4  → funções (independente do catálogo de tabelas)
Bloco 5  → RLS/ACL (requer Bloco 2: coupons + user_coupon_links)
Bloco 6.x  → cada subconsulta: Bloco 2 (tabela) + Bloco 3 (colunas) — matriz abaixo
```

**Matriz Bloco 6 — pré-requisitos (C4.1.3)**

| Consulta | Tabelas obrigatórias (Bloco 2) | Colunas obrigatórias (Bloco 3) |
|----------|-------------------------------|--------------------------------|
| **6.1** | `coupons` | `coupons.code` |
| **6.2** | `user_coupon_links` | `user_coupon_links.user_id`, `user_coupon_links.coupon_id` |
| **6.3** | `users`, `coupons`, `user_coupon_links` | `users.id`, `coupons.id`, `user_coupon_links.user_id`, `user_coupon_links.coupon_id` |
| **6.4a** | `coupons`, `user_coupon_links` | `coupons.id`, `coupons.current_uses`, `user_coupon_links.coupon_id`, `user_coupon_links.id` |
| **6.4b** | `coupons`, `user_coupon_links` | `coupons.current_uses` (+ tabela `user_coupon_links` para subselect) |
| **6.5** | `coupons` | `coupons.current_uses`, `coupons.max_uses` |
| **6.6** | `coupons` | `coupons.is_active`, `coupons.valid_until` |
| **6.7** | `users`, `coupons`, `user_coupon_links` | `users.id`, `users.plan_type`, `coupons.id`, `coupons.plan_linked`, `user_coupon_links.user_id`, `user_coupon_links.coupon_id` |

**Classificação operacional (registrar no checklist §9):**

| Situação | Significado |
|----------|-------------|
| Tabela ausente no Bloco 2 | **Consulta não executável** (não colar SQL) |
| Coluna ausente no Bloco 3 | **Consulta não executável** |
| Pré-requisitos OK, SQL não rodado | **Resultado não verificado** |
| Pré-requisitos OK, SQL executado | Anexar resultado agregado (C4.2) |

---

## 7. Custo e segurança operacional

| Grupo | Blocos | Custo típico | Risco |
|-------|--------|--------------|--------|
| **1 — Estrutural** | 1–5 | Baixo (catálogo) | Baixo — só leitura |
| **2 — Integridade agregada** | 6.x | **Médio–alto** se tabelas grandes (seq scan, joins) | Interromper se timeout; executar 6.x **uma a uma** |

Sem `EXPLAIN ANALYZE`. Sem `SELECT` em funções RPC. Sem `pg_stat_statements_reset`.

---

## 8. Instruções de execução manual (Dashboard)

1. Confirmar **visualmente** no painel Supabase o Project Ref **`dbugchiwqwnrnnnsszel`** (Settings → General).
2. Abrir **SQL Editor** nesse projeto (produção).
3. **Cada bloco** do §10 já inclui `BEGIN TRANSACTION READ ONLY;` … `ROLLBACK;` na mesma colagem — **não** prefixar nem sufixar transação adicional (evita transações aninhadas ou duplicadas).
4. Executar **um bloco por execução** no editor, permitindo que a transação do bloco **encerre** com `ROLLBACK` antes do próximo bloco.
5. Exportar resultados (CSV/screenshot **sem PII**) após cada bloco.
6. **Não** executar migrations nem RPCs de cupom.
7. **Grupo 1 completo** (Blocos 0–5) → analisar → **Grupo 2** (Bloco 6) **subconsulta a subconsulta**:
   - **6.1** e **6.2**: blocos SQL separados abaixo — executar individualmente.
   - **6.3** (órfãos): dois `SELECT` no mesmo bloco; executar o bloco só após pré-requisitos de colunas (ver §10).
   - **6.4a** e **6.4b**: blocos separados — gates distintos (ver matriz §6).
   - **6.5–6.7**: cada um em bloco próprio; validar **tabela + colunas** na matriz §6 antes de colar SQL.
8. **Bloco 1d:** executar **somente** se o Bloco **1b** retornar `true` **e** o Bloco **1c** listar as colunas usadas na consulta (ver §10).
9. Logs API (fora do SQL): apenas contagem/período de chamadas a `check_coupon_payment_access` e `preview_coupon_code` — sem payloads (retenção limitada pelo plano).

`current_database()` **não** substitui a confirmação visual do Project Ref.

---

## 9. Checklist de validação pós-execução

### Infraestrutura (Grupo 1)

- [ ] Ref `dbugchiwqwnrnnnsszel` confirmado no Dashboard
- [ ] Bloco 1: existe `supabase_migrations.schema_migrations`? quais `version`?
- [ ] Bloco 2 — `coupons`: presente / **tabela ausente**
- [ ] Bloco 2 — `user_coupon_links`: presente / **tabela ausente**
- [ ] Bloco 2 — `users`: presente / **tabela ausente**
- [ ] Bloco 3: colunas do mapa §10 confirmadas (marcar ausentes explicitamente)
- [ ] Bloco 3: colunas Cakto (`cakto_customer_id`, etc.) presentes ou não?
- [ ] Bloco 4: metadados + ACL; definição revisada/redigida antes de anexar (ver aviso §10 Bloco 4)
- [ ] Bloco 4: corpo de `validate_and_apply_coupon` (catálogo) — `user_coupon_links` / `FOR UPDATE`?
- [ ] Bloco 5: RLS habilitado? policies?

### Bloco 6 — por consulta (C4.1.3)

Para cada linha: status = **executado** | **não executável** (tabela/coluna ausente) | **resultado não verificado** (pré-req OK, não rodou).

| Consulta | Pré-requisitos OK? | Status | Notas |
|----------|-------------------|--------|-------|
| 6.1 (`coupons.code`) | ☐ | | |
| 6.2 (`user_id`, `coupon_id`) | ☐ | | |
| 6.3 (órfãos + `users.id`, etc.) | ☐ | | |
| 6.4a (contadores × links) | ☐ | | exploratório |
| 6.4b (resumo agregado) | ☐ | | exploratório |
| 6.5 (`current_uses`, `max_uses`) | ☐ | | |
| 6.6 (`is_active`, `valid_until`) | ☐ | | informativo |
| 6.7 (plano × perfil) | ☐ | | exploratório |

- [ ] 6.4a/6.4b: contadores **interpretados** com Bloco 3 (triggers) e Bloco 4 (catálogo) — não conclusivo sozinho
- [ ] Resultados arquivados para **FASE 023-C.4.2** ou anexo ao relatório C.4

---

## 10. Pacote SQL revisado

> Cada bloco: **somente leitura**. Não chama funções de negócio.

### Bloco 0 — Sessão (opcional)

```sql
-- Confirmar Project Ref no Dashboard antes de executar.
BEGIN TRANSACTION READ ONLY;
SELECT current_setting('server_version_num')::int AS server_version_num,
       current_setting('transaction_read_only') AS tx_read_only;
-- Não usar o resultado abaixo como prova do Project Ref:
-- SELECT current_database() AS db_name;
ROLLBACK;
```

### Bloco 1 — Histórico de migrations (D.1)

```sql
BEGIN TRANSACTION READ ONLY;

-- 1a) Schema existe?
SELECT EXISTS (
  SELECT 1 FROM information_schema.schemata
  WHERE schema_name = 'supabase_migrations'
) AS schema_supabase_migrations_exists;

-- 1b) Tabela existe?
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations'
    AND table_name = 'schema_migrations'
) AS table_schema_migrations_exists;

-- 1c) Colunas (compatibilidade; executar mesmo se a tabela não existir — retorno vazio)
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'supabase_migrations'
  AND table_name = 'schema_migrations'
ORDER BY ordinal_position;

ROLLBACK;
```

### Bloco 1d — Registros de migration (condicional)

**Executar apenas se** `table_schema_migrations_exists = true` no Bloco 1b.

**Adaptação obrigatória (Bloco 1c):**

| Situação | Ação |
|----------|------|
| Colunas `version` **e** `name` existem | Usar a consulta padrão abaixo (`ORDER BY version`). |
| Só `version` | `SELECT version FROM supabase_migrations.schema_migrations ORDER BY version;` |
| Só `name` (sem `version`) | `SELECT name FROM supabase_migrations.schema_migrations ORDER BY name;` |
| Nenhuma das duas | **Não** executar listagem; arquivar resultado do 1c e registrar colunas reais manualmente. |
| Existe `statements` | **Nunca** selecionar `statements` (tamanho / ruído); ignorar na listagem. |

```sql
BEGIN TRANSACTION READ ONLY;

-- Padrão quando 1c confirma version + name (não retorna statements nem outras colunas)
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version;

ROLLBACK;
```

**Interpretação:** comparar `version` com arquivos locais (`001`…`021`, `020a`/`020b` como nome de arquivo — o registro usa `version` textual do CLI). Ausência de registro **≠** ausência de objeto (SQL manual legado).

### Bloco 2 — Existência de objetos base (D.2 pré)

```sql
BEGIN TRANSACTION READ ONLY;

SELECT c.relname AS table_name,
       c.relkind AS kind,
       CASE c.relkind
         WHEN 'r' THEN 'table (heap)'
         WHEN 'p' THEN 'table (partitioned)'
         ELSE c.relkind::text
       END AS kind_label
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links', 'users')
  AND c.relkind IN ('r', 'p')
ORDER BY c.relname;

-- Constraints em tabelas cupom/perfil (sem ::regclass em nomes possivelmente ausentes)
SELECT con.conname,
       rel.relname AS on_table,
       con.contype,
       pg_get_constraintdef(con.oid, true) AS def_short
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN ('coupons', 'user_coupon_links', 'users')
ORDER BY rel.relname, con.conname;

ROLLBACK;
```

### Bloco 3 — Estrutura cupons, vínculos e perfil (D.2)

**Pré-requisito:** Bloco 2 indica tabelas existentes.

**Mapa de colunas → Bloco 6 (não presumir no Hosted; conferir linha a linha no resultado do SQL abaixo):**

| Tabela | Coluna | Uso |
|--------|--------|-----|
| `coupons` | `code` | 6.1 |
| `coupons` | `id` | 6.3, 6.4a, 6.7 |
| `coupons` | `current_uses` | 6.4a, 6.4b, 6.5 |
| `coupons` | `max_uses` | 6.5 |
| `coupons` | `is_active` | 6.6 |
| `coupons` | `valid_until` | 6.6 |
| `coupons` | `plan_linked` | 6.7 |
| `user_coupon_links` | `user_id` | 6.2, 6.3, 6.7 |
| `user_coupon_links` | `coupon_id` | 6.2, 6.3, 6.4a, 6.7 |
| `user_coupon_links` | `id` | 6.4a |
| `users` | `id` | 6.3, 6.7 |
| `users` | `plan_type` | 6.7 |

**Regra:** só executar uma consulta **6.x** quando **todas** as linhas da matriz §6 correspondentes àquela consulta aparecerem no `information_schema` do Bloco 3 **e** as tabelas existirem no Bloco 2.

```sql
BEGIN TRANSACTION READ ONLY;

SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('coupons', 'user_coupon_links', 'users')
ORDER BY table_name, ordinal_position;

SELECT rel.relname AS table_name,
       con.conname,
       con.contype,
       pg_get_constraintdef(con.oid) AS def
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN ('coupons', 'user_coupon_links', 'users')
ORDER BY rel.relname, con.conname;

SELECT schemaname, tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('coupons', 'user_coupon_links', 'users')
ORDER BY tablename, indexname;

SELECT rel.relname AS table_name,
       tg.tgname,
       pg_get_triggerdef(tg.oid) AS trigger_def
FROM pg_trigger tg
JOIN pg_class rel ON rel.oid = tg.tgrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN ('coupons', 'user_coupon_links')
  AND NOT tg.tgisinternal
ORDER BY rel.relname, tg.tgname;

ROLLBACK;
```

### Bloco 4 — Funções e segurança (D.3)

**Não executar** `preview_coupon_code(...)`, `validate_and_apply_coupon(...)` nem qualquer RPC/função listada — apenas inspecionar catálogo.

**`pg_get_functiondef` — somente leitura de catálogo (não é chamada à função):**

- O texto retornado pode incluir valores sensíveis **hardcoded** (URLs, constantes, comentários internos).
- **Não** compartilhar exportações completas da coluna `definition` sem revisão humana.
- **Redigir** segredos ou identificadores desnecessários antes de anexar evidências (C4.2).
- Manter inspeção de `search_path_from_proconfig`, ACL, owner e `security_definer` nas consultas abaixo.

```sql
BEGIN TRANSACTION READ ONLY;

-- Roles Supabase relevantes
SELECT rolname, rolcanlogin, rolbypassrls
FROM pg_roles
WHERE rolname IN ('anon', 'authenticated', 'service_role', 'postgres')
ORDER BY rolname;

-- Funções alvo (todas as sobrecargas por identity args)
SELECT n.nspname AS schema,
       p.proname AS name,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_catalog.pg_get_function_result(p.oid) AS result_type,
       l.lanname AS language,
       p.prosecdef AS security_definer,
       p.proleakproof AS leakproof,
       r.rolname AS owner,
       p.proconfig AS config_settings,
       (
         SELECT split_part(opt, '=', 2)
         FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) AS opt
         WHERE opt LIKE 'search_path=%'
         LIMIT 1
       ) AS search_path_from_proconfig,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
JOIN pg_roles r ON r.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage',
    'protect_users_billing_columns'
  )
ORDER BY p.proname, identity_args;

-- ACL explícita em funções (privilégio concedido na proacl; grantee 0 = PUBLIC)
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE acl.grantee::regrole::text
       END AS grantee,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
LEFT JOIN LATERAL aclexplode(
  COALESCE(p.proacl, acldefault('f', p.proowner))
) acl ON true
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage',
    'protect_users_billing_columns'
  )
ORDER BY p.proname, identity_args, grantee, privilege_type;

-- EXECUTE explícito a PUBLIC (somente inspeção de ACL; não usar has_function_privilege com PUBLIC)
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN LATERAL aclexplode(
  COALESCE(p.proacl, acldefault('f', p.proowner))
) acl ON acl.grantee = 0
WHERE n.nspname = 'public'
  AND acl.privilege_type = 'EXECUTE'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage',
    'protect_users_billing_columns'
  )
ORDER BY p.proname, identity_args;

-- EXECUTE efetivo para papéis reais (anon, authenticated, service_role) — todas as sobrecargas listadas acima
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       priv.rolname,
       has_function_privilege(priv.rolname, p.oid, 'EXECUTE') AS can_execute_effective
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN (
  SELECT rolname::text AS rolname
  FROM pg_roles
  WHERE rolname IN ('anon', 'authenticated', 'service_role')
) priv
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage',
    'protect_users_billing_columns'
  )
ORDER BY p.proname, identity_args, priv.rolname;

-- Funções com nome relacionado a cupom (descoberta complementar)
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname ILIKE '%coupon%'
ORDER BY p.proname, identity_args;

ROLLBACK;
```

**GUC `coupon_apply`:** inspecionar corpo de `protect_users_billing_columns` e `validate_and_apply_coupon` (definição acima) — não há função `coupon_apply()`.

**Critério search_path (revisão humana):** em definições 020a/020b local, espera-se `SET search_path = pg_catalog, public`. No Hosted, comparar texto de `pg_get_functiondef`.

### Bloco 5 — RLS e privilégios de tabelas (D.4)

**Leitura:** a seção `relacl` / `aclexplode` mostra privilégios **explícitos** na ACL da relação; `has_table_privilege` mostra privilégios **efetivos** (herança de papel, membros). Divergência é esperada — **não** interpretar como recomendação de REVOKE/GRANT.

```sql
BEGIN TRANSACTION READ ONLY;

SELECT c.relname,
       c.relkind,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced,
       r.rolname AS owner,
       c.relacl
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_roles r ON r.oid = c.relowner
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links')
  AND c.relkind IN ('r', 'p');

SELECT schemaname, tablename, policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('coupons', 'user_coupon_links')
ORDER BY tablename, policyname;

-- ACL explícita em relacl (pode diferir do privilégio efetivo — ver consulta seguinte)
SELECT c.relname AS table_name,
       acl.privilege_type,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE acl.grantee::regrole::text
       END AS grantee,
       acl.is_grantable
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN LATERAL aclexplode(
  COALESCE(c.relacl, acldefault('r', c.relowner))
) acl ON true
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links')
ORDER BY c.relname, grantee, privilege_type;

-- Privilégios efetivos (includes herdados / membros de role; comparar com relacl acima)
SELECT c.relname,
       role.rolname,
       has_table_privilege(role.rolname, c.oid, 'SELECT') AS sel,
       has_table_privilege(role.rolname, c.oid, 'INSERT') AS ins,
       has_table_privilege(role.rolname, c.oid, 'UPDATE') AS upd,
       has_table_privilege(role.rolname, c.oid, 'DELETE') AS del
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN (
  SELECT rolname FROM pg_roles
  WHERE rolname IN ('anon', 'authenticated', 'service_role')
) role
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links')
ORDER BY c.relname, role.rolname;

ROLLBACK;
```

### Bloco 6 — Integridade agregada (D.5)

**Pré-requisito geral:** conferir **matriz §6** e **mapa de colunas** (Bloco 3 acima) antes de cada SQL. Executar **uma subconsulta por vez** se houver lentidão.

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.1 — GATE: Bloco 2 tabela public.coupons; Bloco 3 coluna coupons.code
-- Se tabela ou coluna ausente: NÃO executar; registrar "consulta não executável" no §9.
-- Duplicidade código normalizado (EXPLORATÓRIO; UNIQUE em code é literal)
SELECT COUNT(*) AS duplicate_normalized_code_groups
FROM (
  SELECT upper(btrim(code)) AS code_norm
  FROM public.coupons
  GROUP BY upper(btrim(code))
  HAVING COUNT(*) > 1
) d;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.2 — GATE: Bloco 2 tabela public.user_coupon_links; Bloco 3 user_coupon_links.user_id, user_coupon_links.coupon_id
-- Se faltar tabela ou qualquer coluna: NÃO executar.
-- Duplicidade vínculos (bloqueador pré-020a se > 0)
SELECT COUNT(*) AS duplicate_user_coupon_pairs
FROM (
  SELECT user_id, coupon_id
  FROM public.user_coupon_links
  GROUP BY user_id, coupon_id
  HAVING COUNT(*) > 1
) d;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.3 — GATE: Bloco 2 users + coupons + user_coupon_links; Bloco 3 users.id, coupons.id,
--   user_coupon_links.user_id, user_coupon_links.coupon_id (todas obrigatórias)
-- Se faltar tabela ou qualquer coluna: NÃO executar; §9 "consulta não executável".
-- Órfãos — resultados agregados apenas (sem IDs individuais).
SELECT COUNT(*) AS orphan_links_missing_profile
FROM public.user_coupon_links ucl
LEFT JOIN public.users u ON u.id = ucl.user_id
WHERE u.id IS NULL;

SELECT COUNT(*) AS orphan_links_missing_coupon
FROM public.user_coupon_links ucl
LEFT JOIN public.coupons c ON c.id = ucl.coupon_id
WHERE c.id IS NULL;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.4a — GATE: Bloco 2 coupons + user_coupon_links; Bloco 3 coupons.id, coupons.current_uses,
--   user_coupon_links.coupon_id, user_coupon_links.id
-- Se faltar tabela ou qualquer coluna: NÃO executar.
-- Contadores vs vínculos (EXPLORATÓRIO — ver §12 deste doc)
SELECT COUNT(*) AS coupons_with_uses_link_count_mismatch
FROM (
  SELECT c.id
  FROM public.coupons c
  LEFT JOIN public.user_coupon_links ucl ON ucl.coupon_id = c.id
  GROUP BY c.id, c.current_uses
  HAVING c.current_uses IS DISTINCT FROM COUNT(ucl.id)
) x;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.4b — GATE: Bloco 2 coupons + user_coupon_links; Bloco 3 coupons.current_uses
-- (subselect em user_coupon_links exige tabela existente no Bloco 2)
-- Se faltar tabela ou coluna: NÃO executar.
-- Resumo agregado (sem IDs)
SELECT COALESCE(SUM(c.current_uses), 0) AS sum_current_uses,
       (SELECT COUNT(*) FROM public.user_coupon_links) AS total_links
FROM public.coupons c;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.5 — GATE: Bloco 2 tabela public.coupons; Bloco 3 coupons.current_uses, coupons.max_uses
-- Se faltar tabela ou qualquer coluna: NÃO executar.
-- Uso acima do máximo configurado; indicador de integridade, não prova de violação de CHECK.
SELECT COUNT(*) AS rows_current_uses_gt_max_uses
FROM public.coupons
WHERE max_uses IS NOT NULL
  AND current_uses > max_uses;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.6 — GATE: Bloco 2 tabela public.coupons; Bloco 3 coupons.is_active, coupons.valid_until
-- Se faltar tabela ou qualquer coluna: NÃO executar.
-- Inativos/expirados (INFORMATIVO)
SELECT COUNT(*) FILTER (WHERE NOT is_active) AS inactive_count,
       COUNT(*) FILTER (
         WHERE valid_until IS NOT NULL AND valid_until < now()
       ) AS expired_by_valid_until_count,
       COUNT(*) AS total_coupons
FROM public.coupons;

ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;

-- 6.7 — GATE: Bloco 2 users + coupons + user_coupon_links; Bloco 3 users.id, users.plan_type,
--   coupons.id, coupons.plan_linked, user_coupon_links.user_id, user_coupon_links.coupon_id
-- Se faltar tabela ou qualquer coluna: NÃO executar.
-- Divergência plano cupom × perfil (INDICADOR EXPLORATÓRIO — não critério único de bug)
SELECT COUNT(*) AS links_with_plan_type_mismatch
FROM public.user_coupon_links ucl
JOIN public.coupons c ON c.id = ucl.coupon_id
JOIN public.users u ON u.id = ucl.user_id
WHERE u.plan_type IS DISTINCT FROM c.plan_linked;

ROLLBACK;
```

---

## 11. Matriz de riscos (pacote revisado)

| Risco | Mitigação no pacote |
|-------|---------------------|
| Escrita acidental | Apenas SELECT + READ ONLY |
| Regclass em tabela ausente | Bloco 2 antes; 2b defensivo |
| Falso positivo duplicidade código | Rotulado exploratório |
| Falso positivo contadores | Rotulado exploratório + triggers |
| Exposição PII | Só agregados em 6.x |
| Timeout | Blocos separados |
| Função DEFINER executada | Proibido; só `pg_get_functiondef` |

---

## 12. Interpretação humana — integridade

### E.4 `current_uses` vs vínculos

| Modelo provável no Hosted | Relação esperada |
|---------------------------|------------------|
| Apply **012** sem `user_coupon_links` | `current_uses` pode ser **>** links |
| Triggers Cakto em INSERT link + apply incrementa | Risco **dupla contagem** histórica |
| Pós-**020b** (futuro) | 1 novo vínculo ↔ +1 `current_uses` na RPC |

Logo: **6.4 não é critério único de STOP** — combinar com Bloco 3 (triggers) e Bloco 4 (corpo de `validate_and_apply_coupon`).

### E.7 Plano

`plan_divergence` no 020b local é **comportamento** em reaplicação. Contagem 6.7 **não** implica bug sem política de suporte.

---

## 13. Diferenças Hosted × arquivos locais (após execução manual)

Preencher após o usuário executar os blocos (modelo):

| Item | Local (repo) | Hosted (resultado bloco) | Classificação |
|------|--------------|---------------------------|---------------|
| Migration 020a | Arquivo | _preencher_ | _CONFIRMADO / NÃO VERIFICADO / INCONSISTENTE_ |
| `preview_coupon_code` | 020a | _preencher_ | |
| Apply transacional | 020b | _preencher_ | |

---

## 14. Pendências

| ID | Pendência | Tipo |
|----|-----------|------|
| P1 | Execução manual dos blocos em `dbugchiwqwnrnnnsszel` | Evidência |
| P2 | Decisão sobre `check_coupon_payment_access` (logs Dashboard) | Produto/Ops |
| P3 | Confirmação backup/PITR | Administrativa |
| P4 | GO implantação 020a–021 | Humana |

---

## 15. Próxima fase recomendada

**FASE 023-C.4.2** — Usuário executa blocos 1–6 no SQL Editor; anexa resultados agregados ao relatório C.4 (ou novo anexo) para fechar classificação de prontidão (C3).

---

## 16. Verificação final (Etapa I)

| Item | Status |
|------|--------|
| 020a / 020b / 021 intactas | **Sim** (inspeção local, sem edição nesta fase) |
| Migrations aplicadas | **Não** |
| Conexão Hosted nesta fase | **Não** |
| `.env` alterado | **Não** |
| Commit / push / deploy | **Não** |
| SQL revisado sem escrita | **Sim** (apenas SELECT / BEGIN READ ONLY / ROLLBACK) — C4.1.2 |
| Doc C4.1.2 aplicado | **Sim** (§18) |
| Doc C4.1.3 aplicado | **Sim** (§19) |
| Funções de negócio executadas | **Não** |
| Blocos independentes | **Sim** |
| Gates Bloco 6 (tabela + coluna) | **Sim** (§6, §9, §10) |

---

## Apêndice — Arquivos

| Arquivo | Ação |
|---------|------|
| `docs/FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md` | **Criado** |
| `docs/FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md` | **Ajuste mínimo** — link para C4.1 no Apêndice D |
| Migrations 020a/020b/021 | Não alteradas |

## Apêndice — Comandos

Nenhum comando shell ou conexão remota nesta fase (somente leitura de arquivos do repositório).

---

## 17. Validação estática C4.1.1 (2026-11-24)

| Bloco | Conferido | Observação |
|-------|-----------|------------|
| 0 | Sim | `BEGIN` + `ROLLBACK`; transação não fica aberta |
| 1 (a–c) | Sim | Existência schema/tabela/colunas antes de 1d |
| 1d | Sim | Separado; condicional a 1b |
| 2 | Sim | Sem `::regclass`; coluna inválida `format_type(relfilenode)` removida |
| 3 | Sim | Catálogo `information_schema` / `pg_*` |
| 4 | Sim | Metadados + ACL + `has_function_privilege` + `search_path_from_proconfig` |
| 5 | Sim | RLS, policies, `relacl`, privilégios efetivos |
| 6.1–6.7 | Sim | Agregados; 6.4a/6.4b e 6.1/6.2 em blocos separados (C4.1.2) |

**Correções C4.1.1:** data 2026-11-24; Bloco 1d segregado; Bloco 2; `search_path` explícito no Bloco 4; comentários ACL Bloco 5.

**Classificação C4.1.1:** **APROVADO PARA DIAGNÓSTICO MANUAL** (condicional: 1d só se 1b; 3/5/6 só se Bloco 2; 6.7 só se colunas no Bloco 3).

**Sem autorização** de conexão ou apply em produção nesta subfase.

---

## 18. Validação estática C4.1.2 (2026-11-24)

**Escopo:** correções documentais no pacote SQL (§10) e instruções (§8); sem Hosted, SQL remoto, migrations, código app, `.env`, Docker, commit ou deploy.

### Problemas corrigidos (C4.1.2)

| ID | Correção solicitada | Status |
|----|---------------------|--------|
| C1 | Bloco 1d: `SELECT version, name` + adaptação via 1c; sem `statements` | **Aplicado** |
| C2 | Bloco 4: `has_function_privilege` só roles reais; PUBLIC via ACL | **Aplicado** |
| C3 | Bloco 4/5: `CASE` grantee `0` → `PUBLIC` | **Aplicado** |
| C4 | Bloco 3: incluir `public.users` + mapa de colunas | **Aplicado** |
| C5 | Bloco 6.3: pré-requisito de colunas no Bloco 3 | **Aplicado** |
| C6 | Bloco 6.7: pré-requisito explícito; indicador exploratório | **Aplicado** |
| C7 | §8: sem BEGIN/ROLLBACK redundante; 6.x individuais | **Aplicado** |
| C8 | Bloco 2: `relkind IN ('r','p')` | **Aplicado** |
| C9 | Bloco 5: nota ACL explícita vs efetiva (sem mudar RLS) | **Aplicado** |
| C10 | Revisão final sintaxe/dependências/leitura | **Aplicado** |

### Consultas modificadas

| Bloco | Alteração |
|-------|-----------|
| 1d | `SELECT version, name` + tabela de adaptação |
| 2 | `relkind IN ('r','p')`, `kind_label` |
| 3 | `users` em `information_schema`; constraints/indexes em `users` onde aplicável |
| 4 | ACL com `CASE`; consulta EXECUTE a PUBLIC; `has_function_privilege` ampliado a todas as funções alvo |
| 5 | `CASE` em grantee; `relkind IN ('r','p')`; nota interpretativa |
| 6.1 / 6.2 | Blocos SQL separados |
| 6.3 / 6.7 | Comentários de pré-requisito |
| 6.4 | Dividido em 6.4a e 6.4b (transações separadas) |

### Verificações realizadas (estáticas)

| Item | Resultado |
|------|-----------|
| Comandos de escrita (INSERT/UPDATE/DELETE/DDL) | **Ausentes** |
| Chamada a RPCs de negócio | **Ausente** |
| PII em SELECT (fora agregados 6.x) | **Ausente** em 6.x; definições de função em 4 podem conter lógica — só catálogo |
| Transação encerrada por bloco | **Sim** (`ROLLBACK` em cada bloco) |
| Migrations 020a/020b/021 | **Não alteradas** (somente doc) |
| Hosted / produção | **Não tocados** |

### Pendências restantes

| ID | Pendência |
|----|-----------|
| P1 | Execução manual dos blocos no Hosted pelo usuário (Fase C4.2) |
| P2 | Confirmar nomes reais de colunas em `schema_migrations` no 1c antes do 1d |
| P3 | GO implantação cupons permanece **humano** — fora desta fase |

### Classificação final C4.1.2

**APROVADO PARA DIAGNÓSTICO MANUAL**

Condições inalteradas: Grupo 1 antes do 2; 1d só se 1b (+ adaptação 1c); 6.3/6.7 só se Bloco 3 confirmar colunas; integridade exploratória onde rotulada.

**Nenhuma operação em produção autorizada** por esta subfase.

---

## 19. Validação estática C4.1.3 (2026-11-24)

**Escopo:** hardening de pré-requisitos do Bloco 6, aviso Bloco 4 (`pg_get_functiondef`), checklist §9 e matriz §6; somente `docs/FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`.

**Restrições cumpridas:** sem Hosted, SQL remoto, Docker/Supabase Local, alteração de 020a/020b/021, código app, `.env`, commit, push ou deploy.

### Alterações C4.1.3

| Item | Descrição | Status |
|------|-----------|--------|
| 1 | Mapa Bloco 3 ampliado (`code`, `current_uses`, `max_uses`, `is_active`, `valid_until`, etc.) | **Aplicado** |
| 2 | Gates documentados antes de 6.1–6.7 (tabela Bloco 2 + colunas Bloco 3) | **Aplicado** |
| 3 | Comentário 6.5: indicador de integridade, não prova de CHECK | **Aplicado** |
| 4 | Aviso sensibilidade / redação / não executar funções no Bloco 4 | **Aplicado** |
| 5 | §6 matriz + classificação tabela/coluna/não executável/não verificado; §9 expandido | **Aplicado** |
| 6 | Validação estática final | **Aplicado** |

### Verificação estática (C4.1.3)

| Critério | Resultado |
|----------|-----------|
| Blocos independentes (transação por bloco) | **PASSOU** |
| Cada bloco termina com `ROLLBACK` | **PASSOU** |
| INSERT / UPDATE / DELETE / DDL | **Ausente** |
| Chamada RPC / execução de funções de negócio | **Ausente** |
| Migrations 020a / 020b / 021 | **Não alteradas** |
| Arquivos de aplicação / `.env` | **Não modificados** |
| §17 e §18 preservados integralmente | **Sim** |

### Pendências (inalteradas em essência)

| ID | Pendência |
|----|-----------|
| P1 | Diagnóstico manual Hosted — **FASE 023-C.4.2** |
| P2 | Preencher §9 com status por 6.x após Blocos 2–3 no Dashboard |
| P3 | GO implantação cupons — decisão humana |

### Classificação C4.1.3 — prontidão documental

**APROVADO PARA INÍCIO DO DIAGNÓSTICO MANUAL (FASE 023-C.4.2)**

O pacote SQL READ-ONLY está documentalmente pronto para o operador executar bloco a bloco no Dashboard, respeitando gates de tabela (Bloco 2) e coluna (Bloco 3) em **todas** as consultas 6.x.

**Não autoriza** apply de migrations, escrita em produção nem compartilhamento bruto de `pg_get_functiondef` sem redação.

**Confirmação:** Hosted, produção, deploy, commit e push permaneceram **intocados** nesta subfase.