# FASE 046.7 — Validação definitiva da ACL efetiva e revisão do pacote de staging

**Projeto:** FitCoach.IA  
**Tipo:** auditoria **READ-ONLY** (repositório local)  
**Data:** 2025-12-03  
**Referência:** Fase 046.6 (roteiro T6), migrations **027 + 028 + 029** (não modificadas nesta fase)

Nenhum SQL foi executado no Hosted. Nenhuma migration foi aplicada. Fase 047 não iniciada.

---

## 1. Problema identificado

O roteiro **T6** da Fase **046.6** usava apenas:

```sql
CROSS JOIN LATERAL aclexplode(p.proacl) AS acl
```

**Comportamento PostgreSQL:** quando `pg_proc.proacl` é **NULL**, a função não possui entradas ACL explícitas; `aclexplode(NULL)` **não retorna linhas**. Isso **não** prova ausência de privilégio efetivo: o sistema aplica a **ACL padrão** do tipo objeto, obtida por `acldefault(tipo, proprietário)`.

**Risco de falso negativo:** concluir “nenhum grant” com `proacl` NULL enquanto **PUBLIC** ainda teria EXECUTE por padrão (comportamento clássico para funções até REVOKE explícito).

**Problema secundário (documental 046.6):** descrever `service_role` como “superusuário PostgreSQL” — **incorreto** no Supabase (papel de aplicação com atributos próprios, não `rolsuper`).

**Escopo 046.7:** corrigir o **roteiro de validação** (T6) e registrar ACL **esperada pelo repositório** vs verificação **efetiva** em staging; **sem** alterar migrations nem ACL no banco.

---

## 2. Assinaturas reais (confirmadas nas migrations)

Identidade usada em `GRANT`/`REVOKE` no repositório e em `pg_get_function_identity_arguments` (tipos internos em minúsculas).

| Função | Arquivo | Argumentos no SQL | Identidade esperada (`pg_get_function_identity_arguments`) |
|--------|---------|-------------------|--------------------------------------------------------------|
| `redeem_master_code` | 029 L377 | `p_code TEXT` | `text` |
| `_redeem_master_code_apply` | 029 L280 | `p_uid UUID`, `comp public.companies` | `uuid, companies` |
| `_master_claim_reserve_attempt` | 029 L224 | `UUID, UUID DEFAULT NULL, UUID DEFAULT NULL` | `uuid, uuid, uuid` |
| `purge_master_claim_attempts` | 029 L181 | `INT DEFAULT 90`, `INT DEFAULT 20` | `integer, integer` |
| `log_master_claim_attempt` | 028 L27 | `UUID, TEXT, UUID DEFAULT NULL` | `uuid, text, uuid` |
| `master_claim_rate_limited` | 028 L50 | `UUID, INT, INT` | `uuid, integer, integer` |
| `master_claim_company_rate_limited` | 028 L79 | `UUID, UUID, INT, INT` | `uuid, uuid, integer, integer` |
| `provision_company_for_platform_super_admin` | 029 L8 | `p_payload JSONB` | `jsonb` |

**Nota:** o segundo parâmetro de `_redeem_master_code_apply` é o tipo composto **`public.companies`**, não dois UUIDs.

**Literais para `has_function_privilege` / `regprocedure` (schema `public`):**

- `public.redeem_master_code(text)`
- `public._redeem_master_code_apply(uuid, companies)`
- `public._master_claim_reserve_attempt(uuid, uuid, uuid)`
- `public.purge_master_claim_attempts(integer, integer)`
- `public.log_master_claim_attempt(uuid, text, uuid)`
- `public.master_claim_rate_limited(uuid, integer, integer)`
- `public.master_claim_company_rate_limited(uuid, uuid, integer, integer)`
- `public.provision_company_for_platform_super_admin(jsonb)`

---

## 3. ACL declarada vs privilégio efetivo

| Conceito | Significado |
|----------|-------------|
| **ACL declarada** | Entradas em `proacl` (após `GRANT`/`REVOKE` nas migrations 028/029). |
| **ACL padrão** | `acldefault('f', proowner)` quando `proacl IS NULL`. |
| **Privilégio efetivo** | Resultado de `has_function_privilege(papel, função, 'EXECUTE')`, que considera PUBLIC, grants diretos e membership em papéis. |

**`acldefault` — tipo `'f'`:** em PostgreSQL, o primeiro argumento de `acldefault` é o código do **tipo de objeto** no catálogo (`pg_database.datacl` / helpers). **`'f'` = função** (function). Outros exemplos: `'r'` relação/tabela, `'S'` sequência.

**PUBLIC:** pseudo-papel; qualquer sessão “é” PUBLIC. `REVOKE EXECUTE FROM PUBLIC` remove o privilege default para todos os papéis que não tenham grant próprio.

**Proprietário (`proowner`):** detém direitos inerentes à propriedade; `has_function_privilege(owner, oid, 'EXECUTE')` deve ser **true** independentemente de `GRANT` a `service_role`.

---

## 4. ACL esperada pelo repositório (pós 027+028+029 aplicadas)

Derivado dos blocos SQL em **028**, **029** (incl. §046.6 final da 029). **Não** é medição no Hosted.

| Função | PUBLIC | anon | authenticated | service_role | Owner |
|--------|--------|------|---------------|--------------|-------|
| `redeem_master_code` | ❌ EXEC | ❌ | ✅ EXEC | *sem GRANT explícito no repo* | ✅ inherente |
| `provision_company_for_platform_super_admin` | ❌ | ❌ | ✅ EXEC | *sem GRANT explícito* | ✅ inherente |
| `purge_master_claim_attempts` | ❌ | ❌ | ❌ | ✅ EXEC | ✅ inherente |
| `_redeem_master_code_apply` | ❌ | ❌ | ❌ | ❌ | ✅ inherente |
| `_master_claim_reserve_attempt` | ❌ | ❌ | ❌ | ❌ | ✅ inherente |
| `log_master_claim_attempt` | ❌ | ❌ | ❌ | ❌ | ✅ inherente |
| `master_claim_rate_limited` | ❌ | ❌ | ❌ | ❌ | ✅ inherente |
| `master_claim_company_rate_limited` | ❌ | ❌ | ❌ | ❌ | ✅ inherente |

\* No Supabase, `service_role` **não** recebe EXECUTE automático em todas as funções; só onde há `GRANT` (purge) ou invocação via proprietário/migration runner.

**Tabela `master_claim_attempts`:** `REVOKE ALL` de PUBLIC, anon, authenticated (028 + reforço 029 §046.6).

---

## 5. Consultas T6 corrigidas (READ-ONLY — executar somente em staging autorizado)

### T6.0 — Catálogo e flag `proacl IS NULL`

```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  pg_get_userbyid(p.proowner) AS owner,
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
ORDER BY 1, 2;
```

### T6.1 — ACL explícita **e** ACL padrão (substitui T6.1 da 046.6)

```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  (acl.grantee)::regrole::text AS grantee,
  acl.privilege_type,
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
ORDER BY 1, 2, 4;
```

**Leitura:** comparar linhas com `acl_source = 'proacl'` após apply — espera-se entradas coerentes com REVOKE/GRANT da 029; para `purge`, grantee `service_role` com EXECUTE; ausência de EXECUTE para `PUBLIC` na ACL **efetiva** (T6.2).

### T6.2 — Privilégio EXECUTE **efetivo** (`has_function_privilege`)

Papéis Supabase de aplicação + PUBLIC. Usa OID para evitar ambiguidade de sobrecarga.

```sql
WITH targets AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS args,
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
roles AS (
  SELECT unnest(ARRAY['PUBLIC', 'anon', 'authenticated', 'service_role']::text[]) AS role_name
)
SELECT
  t.proname,
  t.args,
  r.role_name,
  has_function_privilege(r.role_name, t.oid, 'EXECUTE') AS effective_execute
FROM targets t
CROSS JOIN roles r
ORDER BY t.proname, t.args, r.role_name;

-- Proprietário (separado; não é pseudo-papel PUBLIC)
SELECT
  t.proname,
  t.args,
  t.owner_name,
  has_function_privilege(t.owner_name, t.oid, 'EXECUTE') AS owner_effective_execute
FROM targets t
ORDER BY 1, 2;
```

**Critério `purge_master_claim_attempts`:**

| Papel | `effective_execute` esperado |
|-------|------------------------------|
| PUBLIC | `false` |
| anon | `false` |
| authenticated | `false` |
| service_role | `true` |
| owner_name (ex. `postgres`) | `true` |

**PUBLIC:** avaliado explicitamente como string `'PUBLIC'` em `has_function_privilege` (pseudo-papel suportado).

### T6.3 — `information_schema.routine_privileges` (complementar apenas)

```sql
SELECT routine_name,
       grantee,
       privilege_type,
       specific_name
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'purge_master_claim_attempts',
    'redeem_master_code',
    'provision_company_for_platform_super_admin'
  )
  AND privilege_type = 'EXECUTE'
ORDER BY routine_name, grantee;
```

**Limitações documentadas:**

- Pode **omitir** o efeito de PUBLIC e defaults quando o catálogo ainda reflete apenas grants explícitos.
- `grantee` pode aparecer como `postgres` ou nomes de papel de forma inconsistente com `aclexplode`.
- **Não substitui** T6.1 (COALESCE) nem T6.2; usar só como triagem humana.

### T6.4 — Privilégios na tabela `master_claim_attempts`

```sql
SELECT grantee, privilege_type, is_grantable
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name = 'master_claim_attempts'
ORDER BY grantee, privilege_type;

-- Efetivo (complemento)
SELECT
  has_table_privilege('PUBLIC', 'public.master_claim_attempts', 'SELECT') AS public_select,
  has_table_privilege('anon', 'public.master_claim_attempts', 'SELECT') AS anon_select,
  has_table_privilege('authenticated', 'public.master_claim_attempts', 'SELECT') AS auth_select,
  has_table_privilege('service_role', 'public.master_claim_attempts', 'SELECT') AS sr_select;
```

**Esperado:** `false` para SELECT/INSERT/UPDATE/DELETE dos papéis de cliente; ausência de grants em `information_schema` para anon/authenticated.

### T6.5 — RLS e FORCE RLS

```sql
SELECT
  c.relname,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'master_claim_attempts';
```

**Interpretação 046.7:** ausência de RLS **não** reprova staging se T6.4/T6.2 comprovam que papéis de API não têm privilégio direto e PostgREST não expõe a tabela sem GRANT.

---

## 6. Análise do `service_role`

| Afirmação | Correção |
|-----------|----------|
| “Superusuário PostgreSQL” | **Falso.** No Supabase, `service_role` é papel de API com chave JWT; normalmente **não** tem `rolsuper`. |
| BYPASSRLS | Frequentemente **sim** (`rolbypassrls`) para leitura administrativa de dados com RLS — **independente** de EXECUTE em funções. |
| EXECUTE em `purge` | Deve vir do **`GRANT EXECUTE`** na 029, verificado em T6.2. |
| Invocar helpers sem GRANT | **Não** via PostgREST/JWT típico se T6.2 = false para authenticated. |

**Diferença prática:** BYPASSRLS não concede EXECUTE em funções; proprietário não precisa de GRANT para executar função que possui.

---

## 7. Compatibilidade com cron (inspeção de repositório)

| Item | Evidência |
|------|-----------|
| Job para `purge_master_claim_attempts` | **Não existe** na 029; comentário apenas (“cron futuro”, 029 L219–220). |
| Scripts `pg_cron` no repo | Legados (ex. renovação assinatura via Edge); **não** referenciam `purge_master_claim_attempts`. |
| Execução típica futura | Documentação geral sugere `pg_cron` como `postgres` ou job com JWT **service_role** — **fora do pacote 029**. |

**Conclusão 046.7:**

- Se um job **`pg_cron` rodar como `postgres`** (proprietário das funções): **pode** chamar `purge_master_claim_attempts` mesmo sem GRANT a `service_role` — direito de **owner**.
- `GRANT EXECUTE TO service_role` **não remove** capacidade do proprietário; **restringe** papéis que só herdavam EXECUTE via PUBLIC.
- **Não alterar** cron nesta fase; ao agendar purge, escolher explicitamente **service_role** (Edge/cron com credencial adequada) **ou** sessão owner — ambos compatíveis com o desenho da 029.

---

## 8. Diferença entre roteiro 046.6 e 046.7

| Aspecto | T6 (046.6) | T6 (046.7) |
|---------|------------|------------|
| `proacl` NULL | Ignorado (sem linhas) | `COALESCE(..., acldefault('f', proowner))` |
| Efetividade | Inferida por grants visíveis | `has_function_privilege` por papel |
| PUBLIC | Via `aclexplode` apenas | Explícito em T6.2 |
| `information_schema` | T6.3 como principal | T6.3 **complementar** |
| service_role | Descrito imprecisamente | BYPASSRLS vs EXECUTE separados |

---

## 9. Pendências remanescentes

1. **Execução T6.0–T6.5 no ambiente staging** após apply 027–029 — única prova de ACL **efetiva** no banco real (padrões de cluster, ordem de apply, papel owner).
2. **Confirmação** de que papéis `anon` / `authenticated` existem com esses nomes no projeto (padrão Supabase).
3. **Função órfã** `log_master_claim_attempt` — mantida; revogada no repo; sem remoção (escopo).
4. **Deploy frontend** alinhado à 046.4 — fora desta auditoria.
5. **Hosted de produção** — não avaliado; 026 pode estar aplicada sem 027–029 (desalinhamento operacional documentado em fases anteriores).

---

## 10. Veredito final

### **APROVADA COM RESSALVAS PARA STAGING**

| Eixo | Avaliação |
|------|-----------|
| **Pacote SQL 027+028+029 (repo)** | Coerente com modelo de ACL declarada (purge só `service_role`; helpers revogados; RPCs cliente conforme 023b/026 + reforço 029). |
| **Roteiro T6 (antes da 046.7)** | **Insuficiente** para ACL efetiva (`proacl` NULL). |
| **Roteiro T6 (046.7)** | **Adequado** para staging quando T6.1 (COALESCE) + **T6.2** forem executados pós-apply. |

**Ressalvas:** aprovação limitada à **qualidade do pacote local e do roteiro de validação**; **não** afirma migrations aplicadas nem Hosted protegido até T6.2 passar em staging.

**NÃO APROVADA PARA STAGING** seria aplicável se o repositório ainda omitisse REVOKE PUBLIC na purge — **não é o caso** na 029 §046.6.

**Fase 047 não iniciada.** Aguardar avaliação humana e execução T6 em staging antes de autorizar apply.

---

*Único artefato criado nesta fase: este relatório.*