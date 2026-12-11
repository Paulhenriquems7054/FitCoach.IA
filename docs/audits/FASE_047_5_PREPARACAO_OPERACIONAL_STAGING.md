# FASE 047.5 — Preparação operacional e pré-verificação do staging (BYOK)

**Data:** 2026-12-04  
**Tipo:** Auditoria operacional **READ-ONLY**  
**Base:** Fases 047.3, 047.4 (aprovação com ressalvas para preparação de staging)  
**Alterações:** **nenhuma** em código, migrations, Hosted, secrets ou deploy (047.5.1–047.5.3: **somente** §7 e §§14–16 deste documento).

---

## 1. Resumo executivo

Esta fase produz um **diagnóstico verificável** e um **plano operacional** para que um **responsável humano** confirme o ambiente Supabase de staging e execute consultas READ-ONLY **antes** de aplicar as migrations **030/031** ou publicar as Edge Functions BYOK.

**Conclusões principais:**

| Tema | Conclusão |
|------|-----------|
| Projeto Supabase staging dedicado | **Não comprovado** no repositório — apenas placeholders e exemplos genéricos |
| Migrations 030/031 no Hosted | **Não presumidas** — ausência de `032+` local; pacote BYOK termina em **031** |
| Edge Functions BYOK no Hosted | **Não presumidas** — código presente apenas em `supabase/functions/` |
| Prontidão documental | Runbooks, matriz de testes e SQL READ-ONLY preparados neste entregável |

| Classificação final | **APROVADO COM RESSALVAS PARA PREPARAÇÃO DE STAGING** |
|---------------------|------------------------------------------------------|

**Não** declarar BYOK pronto para **produção**.

**Bloqueio operacional até confirmação humana:** identificar **qual** projeto Supabase é staging e executar o pacote SQL **§7** no **projeto correto** (risco de aplicar em produção).

---

## 2. Etapa A — Identificação do ambiente

### 2.1 O que o repositório comprova

| Fonte | Evidência | Interpretação |
|-------|-----------|---------------|
| `env.example` L14–17 | `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` como placeholders `seu-projeto` | Template local; **não** identifica projeto real |
| `env.example` L73–77 | Secrets BYOK documentados para **painel** Edge (`AI_CREDENTIALS_ENCRYPTION_KEY`) | Configuração **manual** no Supabase |
| `vite-env.d.ts` | Tipos `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` | Cliente Vite depende de env local/Vercel |
| `docs/DEPLOY_VERCEL.md` | Vercel; menciona `VITE_GEMINI_API_KEY` (legado) | Deploy front; vars no painel Vercel |
| `supabase/DEPLOY_STEPS.md`, `WEBHOOK_SETUP.md` | `APP_URL = https://fitcoach.ia` em exemplos de secrets | **Domínio de produto** em docs ops — **não** prova projeto Supabase |
| `docs/CONFIGURAR_SUPABASE.md` L22 | Exemplo de URL com subdomínio `*.supabase.co` | **Documentação ilustrativa** — pode estar desatualizada; **não** usar como ID oficial de staging |
| `docs/MIGRATIONS_BILLING_ORDER.md` L3 | “Não há evidência no repositório de que 010+ foram aplicadas no Hosted” | Postura correta para BYOK |
| Arquivos `.env`, `.env.local` na raiz | **Existem no disco** (listagem) | **Não foram lidos** nesta fase (proibição de expor secrets) |

### 2.2 O que **não** foi encontrado

| Item | Status |
|------|--------|
| `supabase/config.toml` com `project_id` | **Ausente** no repo |
| Arquivo `vercel.json` com env por ambiente (Preview/Staging) | Não verificado como fonte única — usar painel Vercel |
| Nome/ref explícito “staging Supabase” (segundo projeto) | **Sem evidência concreta** |
| Link `supabase link --project-ref` versionado | **Ausente** |

### 2.3 Separação produção × staging

| Ambiente | Evidência no repo | Risco |
|----------|-------------------|-------|
| **Produção (hipótese)** | Docs citam `fitcoach.ia`, Vercel, webhooks Cakto/Stripe | Front e Edge de billing podem apontar para **um** projeto Supabase |
| **Staging** | Migrations nomeadas `*_staging_*` (ex. **029**) referem-se a **hardening**, não a um **segundo projeto** | **Confusão:** “staging” no nome da migration ≠ ambiente Hosted separado |
| **Local dev** | `npm run dev`, `localhost:3000/3001`, `VITE_AI_BACKEND_URL` opcional | Não valida BYOK sem Edge deploy |

**Risco R-ENV-1:** operador aplicar 030/031 no **mesmo** projeto usado por produção por não haver ref versionada de staging.

**Ação humana obrigatória:** registrar em runbook interno (fora do repo, se necessário) o **Project ref**, URL pública e owner — **sem colar secrets neste documento**.

### 2.4 Referências IA / backend

| Componente | Config no código |
|------------|------------------|
| BYOK Gemini | `services/aiGatewayService.ts` → `supabase.functions.invoke('ai-proxy')` |
| Credenciais | `byokCredentialService.ts` → RPC + `ai-byok-credential` |
| Legado Railway/proxy | `vite.config.ts` proxy `VITE_AI_BACKEND_URL`; **não** é o caminho BYOK atual |
| `openGym-main/` | Subprojeto separado — fora do escopo deploy BYOK principal |

---

## 3. Etapa B — Inventário migrations BYOK (local)

### 3.1 Migration 030 — `030_user_ai_credentials_byok.sql`

| Item | Conteúdo |
|------|----------|
| **Arquivo** | `supabase/migrations/030_user_ai_credentials_byok.sql` |
| **Ordem** | Após **029** (`docs/MIGRATIONS_BILLING_ORDER.md` item 24) |
| **Dependências** | `auth.users` |
| **Tabelas** | `public.user_ai_credentials` |
| **Índices** | `uq_user_ai_credentials_active` (parcial `revoked_at IS NULL`); `idx_user_ai_credentials_user_id` |
| **Constraints** | PK `id`; FK `user_id`; CHECK `provider IN ('google_gemini')` |
| **RLS** | `ENABLE ROW LEVEL SECURITY` — **sem** `FORCE ROW LEVEL SECURITY` |
| **Policies** | Nenhuma explícita |
| **GRANT/REVOKE** | `REVOKE ALL` PUBLIC/anon/authenticated; `GRANT` CRUD **service_role** |
| **Funções** | `public.get_ai_credential_status()` — SQL, `STABLE`, `SECURITY DEFINER`, `search_path = pg_catalog, public` |
| **RPC grants** | `get_ai_credential_status`: EXECUTE **authenticated**, **service_role**; REVOKE PUBLIC/anon |

**Reversão / rollback:**

- Dropar função + tabela **apaga** ciphertext dos usuários — **irreversível** sem backup.
- Linhas revogadas (`revoked_at`) permanecem — retenção histórica.

**Posterior a 030 no repo:** **nenhuma** migration `032+`; 031 é a seguinte.

### 3.2 Migration 031 — `031_ai_proxy_rate_limiting.sql`

| Item | Conteúdo |
|------|----------|
| **Arquivo** | `supabase/migrations/031_ai_proxy_rate_limiting.sql` |
| **Ordem** | Após **030** (item 25 em `MIGRATIONS_BILLING_ORDER.md`) |
| **Dependências** | `auth.users` (FK nas tabelas rate) |
| **Tabelas** | `ai_proxy_rate_buckets`, `ai_proxy_inflight` |
| **Índices** | PK compostas; `idx_ai_proxy_rate_buckets_updated` |
| **RLS** | ENABLED; **sem** FORCE; sem policies |
| **GRANT/REVOKE** | Idem 030 — só **service_role** |
| **Funções** | `_ai_proxy_rate_limit_for_operation(TEXT)` IMMUTABLE; `ai_proxy_rate_limit_consume(UUID,TEXT)`; `ai_proxy_rate_limit_release(UUID)` — PL/pgSQL, `SECURITY DEFINER`, `search_path` fixo |
| **RPC grants** | consume/release: **somente service_role** |

**Semântica `__global__`:** limite **120 req/min por usuário** (não plataforma) — ver Fase 047.4.

**Reversão:**

- Dropar RPCs + tabelas rate — perda de histórico de rate; **sem impacto** em credenciais se 030 mantida.
- Se remover só 031 e manter 030, `ai-proxy` retorna **503** `AI_RATE_LIMIT_UNAVAILABLE` (fail-closed).

### 3.3 Dependências de outras migrations (pré-requisito staging)

BYOK **não** substitui billing. Antes de 030, o staging deve ter **auth** e `public.users` coerentes. O repositório lista pacote **010–029** (e legados 001–009). **Estado real no Hosted:** confirmar via SQL §8 + inventário funcional (login, perfil).

---

## 4. Etapa C — Inventário Edge Functions BYOK

### 4.1 Funções alvo

| Function | Entrada | Módulos `_shared` |
|----------|---------|-------------------|
| `ai-proxy` | `supabase/functions/ai-proxy/index.ts` | `auth.ts`, `cors.ts`, `byok_credentials.ts`, `byok_crypto.ts`, `gemini_rest.ts`, `ai_proxy_limits.ts`, `ai_proxy_rate.ts` |
| `ai-byok-credential` | `supabase/functions/ai-byok-credential/index.ts` | `auth.ts`, `cors.ts`, `byok_credentials.ts`, `byok_crypto.ts`, `gemini_rest.ts` |

### 4.2 Checklist técnico (evidência no código)

| # | Item | Status |
|---|------|--------|
| 1 | Imports | Conforme §4.1 |
| 2 | Auth JWT | `requireAuthenticatedUser` — Bearer + `auth.getUser(token)` (`auth.ts` L12–37) |
| 3 | `auth.getUser` | Sim, valida token |
| 4 | `service_role` | `createServiceClient()` só no servidor (`auth.ts` L40–48) |
| 5 | Identidade | `user.id` do JWT; body **sem** `userId` para credencial |
| 6 | Dep. 030 | `getActiveCredential` / `upsert` / `revoke` em `user_ai_credentials`; RPC `get_ai_credential_status` |
| 7 | Dep. 031 | `ai-proxy` chama `ai_proxy_rate_limit_*` — **falha 503** se RPC ausente |
| 8 | CORS | `APP_URL` ou `*` (`cors.ts`) |
| 9 | Erros | `sanitizeErrorMessage`; códigos BYOK/rate/TTS explícitos |
| 10 | Timeout | `GEMINI_FETCH_TIMEOUT_MS` = 120_000 (`ai_proxy_limits.ts`) |
| 11 | Payload | prompt 120k; imagem 8M b64; TTS 4k chars |
| 12 | Logs | `ai-proxy` log JSON sem prompt/chave; user_id + operation |

### 4.3 Secrets necessários (nomes apenas — **sem valores**)

| Secret | `ai-proxy` | `ai-byok-credential` | Uso |
|--------|:------------:|:--------------------:|-----|
| `SUPABASE_URL` | Sim | Sim | Auth + service client |
| `SUPABASE_ANON_KEY` | Sim | Sim | Validação JWT |
| `SUPABASE_SERVICE_ROLE_KEY` | Sim | Sim | Tabelas BYOK + RPC rate |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | Sim (decrypt) | Sim (encrypt) | AES-256-GCM |
| `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | Opcional | Opcional | Default 1 |
| `APP_URL` | Sim (CORS) | Sim (CORS) | Origin do front staging |

**Configurar no:** Supabase Dashboard → Project Settings → Edge Functions → Secrets.

**Frontend (Vercel/env local):** apenas `VITE_SUPABASE_URL` + `VITE_SUPABASE_ANON_KEY` — **não** incluir encryption key nem service_role no Vite.

### 4.4 Caminhos que ignoram rate limit 031

Em `ai-proxy`: `live` (501), `video` (501), `BYOK_NOT_CONFIGURED` (403) **antes** de `consume` — sem chamada Gemini; não consomem bucket (ver 047.4).

---

## 5. Etapa D — Dependências externas

| Dependência | No código | Documentado | Confirmar manualmente |
|-------------|-----------|-------------|------------------------|
| Gemini API | `gemini_rest.ts` → `generativelanguage.googleapis.com` | env.example BYOK por usuário | Chaves de teste A/B no AI Studio |
| Supabase Auth | JWT nas Edge | CONFIGURAR_SUPABASE.md | Login staging |
| Edge deploy | Pasta `supabase/functions` | DEPLOY_STEPS.md (genérico) | Functions list no painel |
| CORS | `APP_URL` | 047.3/047.4 | URL exata do preview Vercel staging |
| Front staging | Hash routes `#/configuracoes/ia` | 047.1 | Build apontando ao mesmo Supabase |
| Migrations 010–029 | SQL versionado | MIGRATIONS_BILLING_ORDER | SQL §8 + testes login/billing |

**Não verificável nesta fase:** existência de projeto Supabase segundo; estado de webhooks produção.

**Não executado:** chamadas Gemini; teste de chaves reais.

---

## 6. Etapa E — Matriz de testes de staging (preparada, não executada)

Registrar resultado, data, executor e Project ref em planilha de QA.

### 6.1 Isolamento BYOK

| ID | Caso | Passo resumido | Esperado |
|----|------|----------------|----------|
| ISO-1 | A não vê credencial B | Login A; `get_ai_credential_status` / UI | Só hint de A |
| ISO-2 | A não usa chave B | Proxy com JWT A; comparar comportamento Google | Respostas usam chave A |
| ISO-3 | Sem chave | Usuário sem upsert | 403 `BYOK_NOT_CONFIGURED` |
| ISO-4 | Revogação | `revoke` + proxy | 403 |
| ISO-5 | Substituição | upsert nova chave | hint muda; proxy OK; chave antiga não exposta |

### 6.2 Autenticação

| ID | Caso | Esperado |
|----|------|----------|
| AUTH-1 | POST `ai-proxy` sem Bearer | 401 |
| AUTH-2 | JWT inválido/expirado | 401 |
| AUTH-3 | JWT válido sem BYOK | 403 |
| AUTH-4 | JWT válido com BYOK | 200 (operação válida) |

### 6.3 Rate limiting (por usuário)

| ID | Caso | Esperado |
|----|------|----------|
| RL-1 | 3 reqs paralelas lentas | 3× sucesso |
| RL-2 | 4ª concorrente | 429 `AI_CONCURRENT_LIMIT`, `Retry-After` |
| RL-3 | &gt;60 `text`/min **mesmo usuário** | 429 operação |
| RL-4 | &gt;120 total/min **mesmo usuário** (`__global__`) | 429; **não** somar A+B |
| RL-5 | RPC 031 ausente | 503 `AI_RATE_LIMIT_UNAVAILABLE` |
| RL-6 | Falha Gemini após allow | 502 + inflight liberado (`finally`) |
| RL-7 | Rejeição por cota | 429; contador permanece (anti-abuso) — ver 047.4 |

### 6.4 Cadastro BYOK (sem rate limit próprio — 047.4)

| ID | Caso | Esperado |
|----|------|----------|
| CRD-1 | `status` | JSON configured true/false |
| CRD-2 | `validate` chave válida/inválida | 200 valid / 400 invalid |
| CRD-3 | `upsert` | success + status |
| CRD-4 | `upsert` substituição | uma ativa (índice parcial) |
| CRD-5 | `revoke` | revoked true |
| CRD-6 | Spam validate (observação) | **Sem throttle** — documentar carga |

### 6.5 Grounding (sem alterar UI)

| ID | Caso | Esperado / verificar |
|----|------|----------------------|
| GRD-1 | Chunks em `groundingMetadata` | `grounding_status: ok`; links chunk |
| GRD-2 | Só `webSearchQueries` | URLs `google.com/search?q=` — **não** tratar como citação verificada |
| GRD-3 | Sem chunks | `partial_no_chunks` |
| GRD-4 | UI Chatbot “Fontes:” | Pode equarar tipo B a fonte — **registrar gap** |

---

## 7. Etapa F — Scripts SQL READ-ONLY (executor: responsável no SQL Editor staging)

**Instruções gerais:**

- Executar **somente** no projeto Supabase **confirmado** como staging.
- Copiar resultados (sem dados sensíveis de usuários) para anexo de QA.
- **Não** usar `supabase_migrations.schema_migrations` como prova de apply.
- Ausência de linha em histórico **≠** ausência de objeto.

### F.1 — Existência de tabelas BYOK e rate

```sql
-- Sempre retorna 3 linhas (esperadas). table_exists = false → tabela ausente (sem erro).
-- Compatível PostgreSQL 14+ (Supabase); sintaxe estável em PG 15/16/17/18.
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
)
SELECT
  e.table_name,
  (c.oid IS NOT NULL) AS table_exists,
  CASE WHEN c.oid IS NULL THEN 'TABLE_MISSING' ELSE 'TABLE_PRESENT' END AS table_status,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS force_rls_enabled
FROM expected e
LEFT JOIN pg_namespace n
  ON n.nspname = 'public'
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid
 AND c.relkind = 'r'
 AND c.relname = e.table_name
ORDER BY e.table_name;
```

### F.2 — Colunas principais `user_ai_credentials`

```sql
-- Se a tabela não existir: 0 linhas em columns + linha de status (sem erro).
-- Não lê BYTEA/ciphertext; apenas metadado information_schema.
WITH t_exists AS (
  SELECT to_regclass('public.user_ai_credentials') IS NOT NULL AS ok
)
SELECT
  CASE WHEN (SELECT ok FROM t_exists) THEN 'TABLE_PRESENT' ELSE 'TABLE_MISSING' END AS table_status,
  c.column_name,
  c.data_type,
  c.is_nullable
FROM t_exists
LEFT JOIN information_schema.columns c
  ON (SELECT ok FROM t_exists)
 AND c.table_schema = 'public'
 AND c.table_name = 'user_ai_credentials'
ORDER BY c.ordinal_position NULLS LAST;
```

### F.3 — Funções RPC BYOK e rate

```sql
-- Uma linha por função esperada; function_exists = false se ainda não aplicada (sem erro).
WITH expected(function_name) AS (
  VALUES
    ('get_ai_credential_status'::text),
    ('ai_proxy_rate_limit_consume'::text),
    ('ai_proxy_rate_limit_release'::text),
    ('_ai_proxy_rate_limit_for_operation'::text)
)
SELECT
  e.function_name,
  (p.oid IS NOT NULL) AS function_exists,
  CASE WHEN p.oid IS NULL THEN 'FUNCTION_MISSING' ELSE 'FUNCTION_PRESENT' END AS function_status,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS security_definer
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_proc p ON p.pronamespace = n.oid AND p.proname = e.function_name
ORDER BY e.function_name, args NULLS FIRST;
```

### F.4 — `search_path` das funções

```sql
-- proconfig deve conter search_path=pg_catalog, public (ou equivalente).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_ai_credential_status',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release'
  );
```

### F.5 — Policies RLS

```sql
-- Esperado para 030/031: pode retornar 0 policies (acesso só via REVOKE + service_role).
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'user_ai_credentials',
    'ai_proxy_rate_buckets',
    'ai_proxy_inflight'
  )
ORDER BY tablename, policyname;
```

### F.6 — Privilégios de tabela (efetivos + ACL direta)

**Leitura:** **F.6a** — privilégios **efetivos** só para papéis `anon`, `authenticated`, `service_role` via `has_table_privilege` (inclui herança de membros de papel e efeito de concessões a PUBLIC, mas **sem** passar `'PUBLIC'` como argumento da função). **F.6b** — ACL **direta** via `aclexplode` em `relacl` (ou `acldefault` se `relacl` IS NULL); **PUBLIC** somente aqui (`grantee_oid = 0`). ACL direta vazia ou enxuta **não** prova ausência de privilégio efetivo (defaults, herança, `acldefault`). **Não** inferir ausência de GRANT direto a partir de `effective = false`.

#### F.6a — Privilégios **efetivos** por papel

```sql
-- TABLE_MISSING → effective_privilege NULL (sem chamar has_table_privilege).
-- Não usar 'PUBLIC' em has_table_privilege; ver F.6b para PUBLIC (grantee = 0).
-- MAINTAIN: somente PG 17+ (server_version_num >= 170000); PG 15–16 → MAINTAIN_NOT_APPLICABLE.
WITH expected(tablename) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
),
resolved AS (
  SELECT
    e.tablename,
    to_regclass('public.' || e.tablename) AS relid,
    CASE
      WHEN to_regclass('public.' || e.tablename) IS NULL THEN 'TABLE_MISSING'
      ELSE 'TABLE_PRESENT'
    END AS table_status
  FROM expected e
),
roles(role_name) AS (
  VALUES
    ('anon'::text),
    ('authenticated'::text),
    ('service_role'::text)
),
privileges(privilege_type, requires_pg17) AS (
  VALUES
    ('SELECT'::text, false),
    ('INSERT'::text, false),
    ('UPDATE'::text, false),
    ('DELETE'::text, false),
    ('TRUNCATE'::text, false),
    ('REFERENCES'::text, false),
    ('TRIGGER'::text, false),
    ('MAINTAIN'::text, true)
)
SELECT
  r.tablename,
  r.table_status,
  ro.role_name,
  p.privilege_type,
  'EFFECTIVE'::text AS privilege_source,
  CASE
    WHEN r.table_status = 'TABLE_MISSING' THEN NULL::boolean
    WHEN p.requires_pg17
         AND current_setting('server_version_num')::integer < 170000 THEN NULL::boolean
    ELSE has_table_privilege(ro.role_name, r.relid, p.privilege_type)
  END AS effective_privilege,
  CASE
    WHEN r.table_status = 'TABLE_MISSING' THEN 'TABLE_MISSING'
    WHEN p.requires_pg17
         AND current_setting('server_version_num')::integer < 170000 THEN 'MAINTAIN_NOT_APPLICABLE'
    WHEN has_table_privilege(ro.role_name, r.relid, p.privilege_type) THEN 'GRANTED_EFFECTIVE'
    ELSE 'NOT_GRANTED_EFFECTIVE'
  END AS effective_status
FROM resolved r
CROSS JOIN roles ro
CROSS JOIN privileges p
ORDER BY r.tablename, ro.role_name, p.privilege_type;
```

#### F.6b — Entradas **diretas** em `relacl` (`grantee = 0` → PUBLIC)

```sql
-- relacl NULL → COALESCE(..., acldefault('r', relowner)) (comportamento catálogo, sem DML).
-- Tabelas ausentes: uma linha TABLE_MISSING (sem aclexplode).
WITH expected(tablename) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
),
resolved AS (
  SELECT
    e.tablename,
    c.oid AS relid,
    c.relowner,
    c.relacl,
    CASE WHEN c.oid IS NULL THEN 'TABLE_MISSING' ELSE 'TABLE_PRESENT' END AS table_status
  FROM expected e
  LEFT JOIN pg_namespace n ON n.nspname = 'public'
  LEFT JOIN pg_class c
    ON c.relnamespace = n.oid
   AND c.relkind = 'r'
   AND c.relname = e.tablename
)
SELECT
  r.tablename,
  r.table_status,
  'DIRECT_ACL'::text AS privilege_source,
  a.grantee AS grantee_oid,
  CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE grantee_role.rolname END AS grantee_name,
  a.privilege_type,
  a.is_grantable AS direct_grant_option
FROM resolved r
LEFT JOIN LATERAL aclexplode(
  CASE
    WHEN r.table_status = 'TABLE_MISSING' THEN NULL::aclitem[]
    ELSE COALESCE(r.relacl, acldefault('r', r.relowner))
  END
) AS a ON r.table_status = 'TABLE_PRESENT'
LEFT JOIN pg_roles grantee_role ON grantee_role.oid = a.grantee AND a.grantee <> 0
WHERE r.table_status = 'TABLE_MISSING'
   OR a.grantee IS NOT NULL
ORDER BY r.tablename, grantee_oid NULLS FIRST, a.privilege_type;
```

**Interpretação esperada (030/031 no repo, `TABLE_PRESENT`):**

| Onde olhar | Papel / destinatário | Leitura típica |
|------------|----------------------|----------------|
| **F.6a** | `anon`, `authenticated` | `NOT_GRANTED_EFFECTIVE` em SELECT/DML (sem linha individual a PUBLIC em F.6a) |
| **F.6a** | `service_role` | `GRANTED_EFFECTIVE` em SELECT, INSERT, UPDATE, DELETE |
| **F.6b** | `PUBLIC` (`grantee_oid = 0`) | Após `REVOKE ALL FROM PUBLIC`, **sem** privilégios de tabela diretos a PUBLIC nas três relações |
| **F.6b** | `service_role` | Linhas diretas com privilégios concedidos na migration |

**PUBLIC e herança:** concessão **direta** a PUBLIC em F.6b (`grantee_oid = 0`) pode fazer `anon`/`authenticated` aparecerem com privilégio **efetivo** em F.6a, mesmo sem linha direta a esses papéis. Por isso PUBLIC **não** entra em `has_table_privilege` — interprete PUBLIC **só** em F.6b.

`effective = false` com linhas em F.6b (ou o inverso) **não** basta para concluir sozinho — cruzar F.6a, F.6b e contexto de `acldefault`.

### F.7 — Privilégios EXECUTE nas RPCs (efetivos + ACL direta)

Assinaturas exatas: `public.get_ai_credential_status()`, `public.ai_proxy_rate_limit_consume(uuid,text)`, `public.ai_proxy_rate_limit_release(uuid)`.

**Leitura:** **F.7a** — EXECUTE **efetivo** para `anon`, `authenticated`, `service_role` via `has_function_privilege` (reflete herança, inclusive de concessão direta a PUBLIC). **F.7b** — EXECUTE **direto** em `proacl`; PUBLIC **somente** com `grantee_oid = 0`. **Não** passar `'PUBLIC'` para `has_function_privilege`. EXECUTE efetivo `true` para um papel **não** implica linha direta a esse papel em F.7b.

#### F.7a — EXECUTE **efetivo**

```sql
WITH expected(proname, regproc_sig) AS (
  VALUES
    ('get_ai_credential_status'::text, 'public.get_ai_credential_status()'::text),
    ('ai_proxy_rate_limit_consume'::text, 'public.ai_proxy_rate_limit_consume(uuid,text)'::text),
    ('ai_proxy_rate_limit_release'::text, 'public.ai_proxy_rate_limit_release(uuid)'::text)
),
resolved AS (
  SELECT
    e.proname,
    e.regproc_sig,
    to_regprocedure(e.regproc_sig) AS funcid,
    CASE
      WHEN to_regprocedure(e.regproc_sig) IS NULL THEN 'FUNCTION_MISSING'
      ELSE 'FUNCTION_PRESENT'
    END AS function_status
  FROM expected e
),
roles(role_name) AS (
  VALUES
    ('anon'::text),
    ('authenticated'::text),
    ('service_role'::text)
)
SELECT
  r.proname AS routine_name,
  r.regproc_sig,
  r.function_status,
  ro.role_name,
  'EFFECTIVE'::text AS privilege_source,
  CASE
    WHEN r.function_status = 'FUNCTION_MISSING' THEN NULL::boolean
    ELSE has_function_privilege(ro.role_name, r.funcid, 'EXECUTE')
  END AS effective_execute,
  CASE
    WHEN r.function_status = 'FUNCTION_MISSING' THEN 'FUNCTION_MISSING'
    WHEN has_function_privilege(ro.role_name, r.funcid, 'EXECUTE') THEN 'GRANTED_EFFECTIVE'
    ELSE 'NOT_GRANTED_EFFECTIVE'
  END AS effective_status
FROM resolved r
CROSS JOIN roles ro
ORDER BY r.proname, ro.role_name;
```

#### F.7b — EXECUTE **direto** em `proacl` (`grantee = 0` → PUBLIC)

```sql
WITH expected(proname, regproc_sig) AS (
  VALUES
    ('get_ai_credential_status'::text, 'public.get_ai_credential_status()'::text),
    ('ai_proxy_rate_limit_consume'::text, 'public.ai_proxy_rate_limit_consume(uuid,text)'::text),
    ('ai_proxy_rate_limit_release'::text, 'public.ai_proxy_rate_limit_release(uuid)'::text)
),
resolved AS (
  SELECT
    e.proname,
    e.regproc_sig,
    p.oid AS func_oid,
    p.proowner,
    p.proacl,
    CASE WHEN p.oid IS NULL THEN 'FUNCTION_MISSING' ELSE 'FUNCTION_PRESENT' END AS function_status
  FROM expected e
  LEFT JOIN pg_proc p ON p.oid = to_regprocedure(e.regproc_sig)
)
SELECT
  r.proname AS routine_name,
  r.regproc_sig,
  r.function_status,
  'DIRECT_ACL'::text AS privilege_source,
  a.grantee AS grantee_oid,
  CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE grantee_role.rolname END AS grantee_name,
  a.privilege_type,
  a.is_grantable AS direct_grant_option
FROM resolved r
LEFT JOIN LATERAL aclexplode(
  CASE
    WHEN r.function_status = 'FUNCTION_MISSING' THEN NULL::aclitem[]
    ELSE COALESCE(r.proacl, acldefault('f', r.proowner))
  END
) AS a ON r.function_status = 'FUNCTION_PRESENT'
LEFT JOIN pg_roles grantee_role ON grantee_role.oid = a.grantee AND a.grantee <> 0
WHERE r.function_status = 'FUNCTION_MISSING'
   OR (r.function_status = 'FUNCTION_PRESENT' AND a.privilege_type = 'EXECUTE')
ORDER BY r.proname, a.grantee NULLS FIRST;
```

**Interpretação esperada (repo 030/031, `FUNCTION_PRESENT`):**

| Função | F.7a anon | F.7a authenticated | F.7a service_role | F.7b (direto; incl. PUBLIC `grantee=0`) |
|--------|:---------:|:------------------:|:-----------------:|----------------------------------------|
| `get_ai_credential_status` | false | true | true | sem PUBLIC/anon; EXECUTE direto a `authenticated` e `service_role` |
| `ai_proxy_rate_limit_consume` | false | false | true | REVOKE PUBLIC; tipicamente só `service_role` |
| `ai_proxy_rate_limit_release` | false | false | true | idem consume |

Se F.7b mostrar EXECUTE direto a **PUBLIC** (`grantee_oid = 0`), F.7a pode marcar `GRANTED_EFFECTIVE` para `anon` e/ou `authenticated` **sem** linhas diretas a esses papéis — efeito de herança, não de GRANT nominal ao papel.

### F.8 — Índices e constraints

```sql
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('user_ai_credentials', 'ai_proxy_rate_buckets', 'ai_proxy_inflight')
ORDER BY tablename, indexname;
```

### F.9 — Triggers nas tabelas BYOK

```sql
-- Esperado: nenhum trigger nas tabelas 030/031 (salvo adições futuras).
SELECT tgname, relname AS table_name
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('user_ai_credentials', 'ai_proxy_rate_buckets', 'ai_proxy_inflight')
  AND NOT t.tgisinternal;
```

### F.10 — Volume de dados (metadado, sem ler linhas sensíveis)

```sql
-- Funciona com ZERO tabelas presentes: não referencia FROM em relações ausentes.
-- est_live_rows_stats vem de pg_stat_user_tables (estimativa ANALYZE; pode ser NULL até primeiro analyze).
-- Não seleciona key_ciphertext nem outros campos de usuário.
WITH expected(tbl) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
)
SELECT
  e.tbl,
  CASE WHEN c.oid IS NULL THEN 'TABLE_MISSING' ELSE 'TABLE_PRESENT' END AS table_status,
  st.n_live_tup AS est_live_rows_stats,
  st.last_analyze,
  st.last_autoanalyze
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid AND c.relkind = 'r' AND c.relname = e.tbl
LEFT JOIN pg_stat_user_tables st
  ON st.schemaname = 'public' AND st.relname = e.tbl
ORDER BY e.tbl;
```

### F.10b — Contagem exata (opcional; só após `TABLE_PRESENT` em F.1/F.10)

Consulta **somente leitura** (agregação `count(*)`). **Não** é destrutiva e **não** altera dados. **Não** projeta `key_ciphertext`.

Executar **somente** após F.1 ou F.11 confirmarem `user_ai_credentials` / `has_030_table`.

```sql
SELECT
  count(*) AS total_rows,
  count(*) FILTER (WHERE revoked_at IS NULL) AS active_non_revoked_rows
FROM public.user_ai_credentials;
```

Se a tabela **não existir**, o PostgreSQL retorna erro de relação inexistente — por isso F.10b permanece separada de F.10 (catálogo seguro).

### F.11 — Divergência objeto a objeto (checklist booleano)

```sql
-- Retorna flags para colar no relatório de QA.
SELECT
  to_regclass('public.user_ai_credentials') IS NOT NULL AS has_030_table,
  to_regprocedure('public.get_ai_credential_status()') IS NOT NULL AS has_status_rpc,
  to_regclass('public.ai_proxy_rate_buckets') IS NOT NULL AS has_031_buckets,
  to_regclass('public.ai_proxy_inflight') IS NOT NULL AS has_031_inflight,
  to_regprocedure('public.ai_proxy_rate_limit_consume(uuid,text)') IS NOT NULL AS has_consume_rpc,
  to_regprocedure('public.ai_proxy_rate_limit_release(uuid)') IS NOT NULL AS has_release_rpc;
```

---

## 8. Etapa G — Plano operacional futuro (sequência segura)

| Passo | Ação | Responsável | Critério de avanço | Interromper se |
|-------|------|-------------|-------------------|----------------|
| G1 | Confirmar **Project ref** staging (≠ produção) | Humano | Documento interno assinado | Dúvida sobre qual projeto |
| G2 | Backup Postgres staging | Humano | Backup ID registrado | Sem backup |
| G3 | Executar SQL §7 F.1–F.11 (F.6a/b, F.7a/b para ACL) | Humano | Resultados arquivados | Objeto inesperado em prod |
| G4 | Analisar divergências vs repo 030/031 | Humano + eng. | Plano de apply ou skip | Drift não explicado |
| G5 | **Autorização explícita** escrita para DDL | Product/ops | Ticket aprovado | Sem autorização |
| G6 | Apply **030** manual (SQL editor/migração controlada) | Humano | F.11 `has_030_table` true | Erro FK/auth |
| G7 | Reexecutar F.1, F.3, F.6a/b, F.7a/b | Humano | ACL conforme esperado | authenticated com SELECT ciphertext |
| G8 | Apply **031** | Humano | F.11 flags 031 true | Falha deploy parcial |
| G9 | Configurar secrets §4.3 (staging) | Humano | Edge logs sem `encryption_not_configured` | Chave inválida (não 32 bytes) |
| G10 | Deploy `ai-byok-credential` + `ai-proxy` | Humano | Painel mostra versão/data | Deploy em projeto errado |
| G11 | Smoke AUTH-1..4 | QA | Todos passam | 401/403 inesperado |
| G12 | Matriz §6 completa | QA | ISO + RL + CRD documentados | Falha isolamento |
| G13 | Decisão staging **APROVADO** / **BLOQUEADO** | Humano | Ata | Qualquer ISO/RL crítico falhou |
| G14 | Produção | — | **Fora de escopo** até G13 estável | — |

**Rollback:** reverter Edge para versão anterior; manter 030 com dados se já houver usuários; dropar 031 se necessário para restaurar proxy (503 rate); restore backup em incidente grave — ver 047.3 §10.

---

## 9. Riscos e pendências

| ID | Pendência / risco |
|----|-------------------|
| P1 | Projeto staging **não identificado** no repo |
| P2 | Estado migrations 010–029 no Hosted **desconhecido** |
| P3 | 030/031 **não aplicadas** (presumido) |
| P4 | Edge BYOK **não publicadas** (presumido) |
| P5 | `APP_URL` / CORS não confirmado para preview |
| P6 | Cadastro BYOK sem rate limit (047.4) |
| P7 | UI grounding pode mislabel “Fontes:” |
| P8 | Confusão `__global__` vs limite plataforma (doc 047.4 mitiga) |

---

## 10. Critérios de aprovação (próxima fase operacional)

**Staging BYOK “go”** quando:

1. G1–G3 concluídos com evidência.
2. 030 e 031 aplicadas e validadas (F.11 true).
3. Secrets configurados; deploy Edge OK.
4. ISO-1…5 e RL-1…6 **pass** na matriz §6.
5. Nenhum vazamento de chave em respostas/logs amostrados.

**Produção:** permanece **bloqueada** nesta fase.

---

## 11. Veredito final

**APROVADO COM RESSALVAS PARA PREPARAÇÃO DE STAGING**

O repositório contém **artefatos completos** (migrations, Edge, gateway, testes unitários). A **pré-verificação Hosted** ainda depende **100%** de ação humana. O principal bloqueio pré-operacional é **identificar o projeto Supabase correto** e executar o pacote SQL READ-ONLY antes de qualquer DDL.

---

## 12. Arquivos inspecionados nesta fase

| Caminho | Etapa |
|---------|-------|
| `env.example` | A, D |
| `vite-env.d.ts` | A |
| `docs/MIGRATIONS_BILLING_ORDER.md` | A, B |
| `docs/CONFIGURAR_SUPABASE.md` | A (exemplo; não como secret) |
| `docs/DEPLOY_VERCEL.md` | A, D |
| `supabase/DEPLOY_STEPS.md`, `supabase/WEBHOOK_SETUP.md` | A |
| `supabase/migrations/030_user_ai_credentials_byok.sql` | B |
| `supabase/migrations/031_ai_proxy_rate_limiting.sql` | B |
| `supabase/functions/ai-proxy/index.ts` | C |
| `supabase/functions/ai-byok-credential/index.ts` | C |
| `supabase/functions/_shared/auth.ts`, `cors.ts`, `byok_*.ts`, `gemini_rest.ts`, `ai_proxy_*.ts` | C |
| `services/aiGatewayService.ts`, `byokCredentialService.ts` | A, D |
| `docs/audits/FASE_047_3_AUDITORIA_PREPARACAO_STAGING.md` | Referência |
| `docs/audits/FASE_047_4_REVISAO_FINAL_RATE_LIMIT_PRE_STAGING.md` | Referência, E |

**Não lidos de propósito:** `.env`, `.env.local`, `.env.local.backup` (risco de secrets).

**Listagem:** arquivos `.env*` existem na raiz do workspace.

## 13. Arquivos alterados nesta fase

| Arquivo | Alteração |
|---------|-----------|
| `docs/audits/FASE_047_5_PREPARACAO_OPERACIONAL_STAGING.md` | **Criado** (047.5); **atualizado** (047.5.1 — §7 e §14); **atualizado** (047.5.2 — §7 F.6/F.7/F.10b, §15); **atualizado** (047.5.3 — §7 F.6a/F.7a, §16) |

Nenhum outro arquivo foi modificado.

---

## 14. Correções de robustez dos scripts SQL READ-ONLY (Fase 047.5.1)

**Data:** 2026-12-04  
**Escopo:** Somente documentação §7. **Nenhuma** operação no Supabase Hosted foi executada.

### 14.1 Problemas identificados (047.5 original)

| ID | Script | Problema |
|----|--------|----------|
| SQL-1 | **F.6** | `has_table_privilege('role', 'public.' \|\| tablename, …)` avalia a relação pelo nome; se a tabela **não existe**, o PostgreSQL pode emitir `ERROR: relation "public...." does not exist` e abortar o lote inteiro. |
| SQL-2 | **F.10** | `FROM public.user_ai_credentials` (e demais) **falha em parse/planning** se qualquer uma das três relações estiver ausente, impedindo diagnóstico “nada aplicado ainda”. |
| SQL-3 | **F.1** (menor) | Só listava tabelas existentes; **0 linhas** era ambíguo (nenhuma migration vs. erro de digitação). |
| SQL-4 | **F.7** (menor) | `JOIN information_schema.routines` redundante; funções ausentes não apareciam com status explícito. |

### 14.2 Consultas corrigidas (referência)

As versões canônicas estão em **§7** acima:

- **F.1** — CTE `expected` + `LEFT JOIN` → sempre 3 linhas com `table_status`.
- **F.2** — `TABLE_MISSING` / `TABLE_PRESENT` sem acessar colunas se ausente.
- **F.3** — CTE `expected` + status `FUNCTION_MISSING` / `FUNCTION_PRESENT`.
- **F.6** — **canônico §7 + §16 (047.5.3)**: **F.6a** efetivo (sem `PUBLIC` em `has_table_privilege`) + **F.6b** `aclexplode` / `acldefault` / PUBLIC (`grantee = 0`).
- **F.7** — **canônico §7 + §16 (047.5.3)**: **F.7a** efetivo (sem `PUBLIC` em `has_function_privilege`) + **F.7b** ACL direta EXECUTE.
- **F.10** — apenas catálogo/estatísticas (`pg_class`, `pg_stat_user_tables`); **F.10b** opcional para `count(*)` exato em `user_ai_credentials`.

### 14.3 Revisão F.1–F.11 (PostgreSQL / Supabase)

| Script | READ-ONLY | Ausência de objetos | PG 15–18 / Supabase | Coerência 030/031 | Notas |
|--------|:---------:|:-------------------:|:-------------------:|:-----------------:|-------|
| **F.1** | Sim | Seguro | Sim | Sim | `relforcerowsecurity` existe desde PG 10+ |
| **F.2** | Sim | Seguro (pós-047.5.1) | Sim | Sim | 0 colunas se missing + 1 linha status |
| **F.3** | Sim | Seguro (pós-047.5.1) | Sim | Sim | Múltiplas linhas se overload futuro |
| **F.4** | Sim | 0 linhas se função ausente | Sim | Sim | Sem erro |
| **F.5** | Sim | 0 policies se tabelas ausentes | Sim | Sim | View `pg_policies`; sem erro |
| **F.6** | Sim | **Corrigido** | Sim | Sim | Distingue `TABLE_MISSING` vs privilégio `false` |
| **F.7** | Sim | **Corrigido** | Sim | Sim | Assinaturas batem com SQL 030/031 |
| **F.8** | Sim | 0 índices se tabela ausente | Sim | Sim | Sem erro |
| **F.9** | Sim | 0 triggers se tabela ausente | Sim | Sim | Sem erro |
| **F.10** | Sim | **Corrigido** | Sim | Sim | Estimativa, não conta exata; ver F.10b |
| **F.10b** | Sim | **Falha se tabela ausente** (intencional) | Sim | Sim | Rodar só pós-confirmação F.1 |
| **F.11** | Sim | `false` nos flags | Sim | Sim | `to_regprocedure('public.ai_proxy_rate_limit_consume(uuid,text)')` alinhado à 031 |

**PostgreSQL 18:** scripts usam apenas catálogo (`pg_class`, `pg_proc`, `information_schema`, `pg_policies`, `pg_stat_user_tables`) e funções estáveis (`to_regclass`, `to_regprocedure`, `has_*_privilege`) — **sem** DDL/DML e **sem** recursos específicos de versão além de `relforcerowsecurity`.

**Interpretação F.6 quando `TABLE_PRESENT`:** para 030/031 no repo, espera-se `auth_select`/`auth_insert`/`anon_select` = **false** e `svc_select` = **true** (se GRANT aplicado). `false` com `TABLE_PRESENT` = privilégio negado; `NULL` com `TABLE_MISSING` = objeto não criado.

### 14.4 Veredito (scripts READ-ONLY)

| Classificação | **APROVADO COM RESSALVAS PARA EXECUÇÃO MANUAL DOS SCRIPTS READ-ONLY** |
|---------------|----------------------------------------------------------|

**Ressalva única:** **F.10b** é READ-ONLY, mas **falha** se executada sem a tabela — rodar **depois** de F.1/F.11 confirmarem `user_ai_credentials`.

**Não** declarar staging BYOK aprovado. **Não** autorizar apply das migrations 030/031 nesta subfase.

### 14.5 Arquivos alterados na 047.5.1

| Arquivo | Alteração |
|---------|-----------|
| `docs/audits/FASE_047_5_PREPARACAO_OPERACIONAL_STAGING.md` | §7 (F.1–F.3, F.6, F.7, F.10/10b), §14 adicionado, §13 atualizado |

**Confirmação:** nenhum SQL foi executado no Hosted; nenhum código, migration ou Edge Function foi alterado.

---

## 15. Fechamento da verificação de ACLs (Fase 047.5.2)

**Data:** 2026-12-04  
**Escopo:** §7 **F.6**, **F.7**, **F.10b** e validação cruzada **F.1–F.11**. Somente documentação.

### 15.1 Objetivo

Complementar a robustez da 047.5.1 com diagnóstico **completo de ACL** para tabelas BYOK/rate e RPCs: privilégios efetivos (`has_*_privilege`) **e** entradas diretas no catálogo (`aclexplode` + `acldefault` + `COALESCE` para `relacl`/`proacl` NULL), incluindo **PUBLIC** (`grantee_oid = 0`).

### 15.2 Alterações em §7

| Item | Entrega |
|------|---------|
| **F.6a** | Matriz efetiva: papéis `PUBLIC`, `anon`, `authenticated`, `service_role` × privilégios `SELECT` … `TRIGGER` + `MAINTAIN` (PG 16+; PG 15 marca `MAINTAIN_NOT_ON_PG15`) |
| **F.6b** | ACL direta de tabela; `grantee = 0` rotulado `PUBLIC` |
| **F.7a** | EXECUTE efetivo nas três assinaturas × quatro papéis |
| **F.7b** | EXECUTE direto em `proacl`; filtro `privilege_type = 'EXECUTE'` |
| **F.10b** | Texto corrigido: READ-ONLY, falha só se relação ausente |

### 15.3 Validação final F.1–F.11

| Script | Somente leitura | Objeto ausente | ACL NULL | Efetivo vs direto | PUBLIC (`grantee=0`) | PG 15–18 |
|--------|:---------------:|:--------------:|:--------:|:-----------------:|:--------------------:|:--------:|
| F.1 | Sim | Sim | n/a | n/a | n/a | Sim |
| F.2 | Sim | Sim | n/a | n/a | n/a | Sim |
| F.3 | Sim | Sim | n/a | n/a | n/a | Sim |
| F.4 | Sim | 0 linhas | n/a | n/a | n/a | Sim |
| F.5 | Sim | 0 linhas | n/a | n/a | n/a | Sim |
| **F.6a/b** | Sim | Sim | `COALESCE`+`acldefault` | **Separado** | **Sim** | Sim (`MAINTAIN` guardado) |
| **F.7a/b** | Sim | Sim | `COALESCE`+`acldefault` | **Separado** | **Sim** | Sim |
| F.8 | Sim | 0 linhas | n/a | n/a | n/a | Sim |
| F.9 | Sim | 0 linhas | n/a | n/a | n/a | Sim |
| F.10 | Sim | Sim | n/a | n/a | n/a | Sim |
| F.10b | Sim | Erro se ausente (documentado) | n/a | n/a | n/a | Sim |
| F.11 | Sim | `false` | n/a | n/a | n/a | Sim |

**DDL/DML:** nenhum script §7 utiliza `GRANT`, `REVOKE`, `CREATE`, `ALTER`, `DROP`, `INSERT`, `UPDATE`, `DELETE` ou `TRUNCATE` como comando — apenas funções de catálogo e agregação em F.10b.

**Coerência 030/031:** interpretações em F.6/F.7 permanecem alinhadas aos `REVOKE ALL … FROM PUBLIC/anon/authenticated` e `GRANT` a `service_role` (tabelas) e padrão de EXECUTE documentado nas migrations locais.

### 15.4 Veredito (047.5.2 — pacote READ-ONLY §7)

| Classificação | **APROVADO COM RESSALVAS** |
|---------------|----------------------------|

**Ressalvas:**

1. **F.10b** — confirmar tabela em F.1/F.11 antes de executar (erro de parse/plan se ausente).
2. **F.6a MAINTAIN** — coluna ignorável em PG 15; em PG 16–18 usar para auditoria fina.
3. **Volume de resultado** — F.6a gera até 96 linhas (3×4×8); exportar filtrado no SQL Editor se necessário.
4. **Herança vs direto** — decisões de segurança devem cruzar F.6a com F.6b (e F.7a com F.7b), não só coluna efetiva.

**Não** declarar staging BYOK aprovado. **Não** autorizar apply das migrations 030/031.

### 15.5 Arquivos alterados na 047.5.2

| Arquivo | Alteração |
|---------|-----------|
| `docs/audits/FASE_047_5_PREPARACAO_OPERACIONAL_STAGING.md` | §7 F.6/F.7/F.10b; §14 nota F.10b; §13; §15 |

**Confirmação:** nenhuma operação no Supabase Hosted; nenhum outro arquivo modificado.

### 15.6 Nota histórica (pós-047.5.3)

Os itens **15.2** (matriz com `PUBLIC` em F.6a/F.7a e MAINTAIN PG 16+) e a ressalva **15.4.2** descrevem o estado **na entrega 047.5.2**. Correções de PUBLIC/`has_*_privilege` e MAINTAIN PG **17+** estão em **§7** e **§16**.

---

## 16. Correção final de compatibilidade PostgreSQL e tratamento de PUBLIC (Fase 047.5.3)

**Data:** 2026-12-04  
**Escopo:** §7 **F.6a**, **F.7a**; validação estática **F.1–F.11**. Somente documentação.

### A. Diagnóstico

| ID | Script | Problema técnico |
|----|--------|------------------|
| PG-PUB-1 | **F.6a (047.5.2)** | `'PUBLIC'` na CTE `roles` e em `has_table_privilege('PUBLIC', …)`. PUBLIC é pseudo-role destinatário de ACL, não papel consultável da mesma forma que `anon` / `authenticated` / `service_role`. |
| PG-PUB-2 | **F.7a (047.5.2)** | Mesmo padrão com `has_function_privilege('PUBLIC', …)`. |
| PG-MNT-1 | **F.6a (047.5.2)** | Limite `server_version_num >= 160000` para `MAINTAIN` inadequado: privilégio de tabela `MAINTAIN` para auditoria deve ser consultado somente em **PG 17+** (`>= 170000`); em **PG 15–16** marcar `MAINTAIN_NOT_APPLICABLE` **sem** chamar `has_table_privilege(..., 'MAINTAIN')`. |

**F.6b / F.7b:** mantidos; PUBLIC continua apenas via `aclexplode` e `grantee_oid = 0`.

### B. Correções (antes → depois)

| Parte | Antes (047.5.2) | Depois (047.5.3) |
|-------|-----------------|------------------|
| **F.6a papéis** | `PUBLIC`, `anon`, `authenticated`, `service_role` | só `anon`, `authenticated`, `service_role` |
| **F.6a MAINTAIN** | `requires_pg16`, limiar `160000`, status `MAINTAIN_NOT_ON_PG15` | `requires_pg17`, limiar `170000`, status `MAINTAIN_NOT_APPLICABLE` (PG 15–16) |
| **F.7a papéis** | incluía `PUBLIC` | só `anon`, `authenticated`, `service_role` |
| **F.6b / F.7b** | sem mudança estrutural | `COALESCE` + `acldefault`; `grantee = 0` → `PUBLIC` |

### C. ACLs — identificação após correção

| Destinatário | F.6a / F.7a (efetivo) | F.6b / F.7b (direto) |
|--------------|----------------------|----------------------|
| **PUBLIC** | **Não** consultado em `has_*_privilege` | `grantee_oid = 0`, `grantee_name = 'PUBLIC'` |
| **anon** | `has_*_privilege('anon', …)` | `grantee_name = 'anon'` quando houver linha ACL |
| **authenticated** | `has_*_privilege('authenticated', …)` | idem |
| **service_role** | `has_*_privilege('service_role', …)` | idem |

Herança: EXECUTE/privilégio de tabela **efetivo** em `anon`/`authenticated` pode refletir GRANT direto a PUBLIC em F.6b/F.7b — cruzar sempre efetivo (a) com direto (b).

### D. Compatibilidade PostgreSQL 15–18

| Versão | F.6a MAINTAIN | F.6b/F.7b `aclexplode` | Teste efetivo nesta fase |
|--------|---------------|-------------------------|--------------------------|
| **15** | `MAINTAIN_NOT_APPLICABLE`; sem chamada MAINTAIN | Compatível (revisado estaticamente) | **Não** — servidor PG 15 não disponível |
| **16** | idem | idem | **Não** |
| **17** | `has_table_privilege(..., 'MAINTAIN')` se `>= 170000` | idem | **Não** |
| **18** | idem | idem | Cliente `psql` **18.4** no host; **conexão ao servidor local falhou** (sem instância utilizável) |

**Tipos de evidência:**

- **Revisão estática:** F.1–F.11 relida no documento (joins, guards `TABLE_MISSING` / `FUNCTION_MISSING`, assinaturas `to_regprocedure`).
- **Validação sintática executada:** **nenhuma** query §7 foi executada com sucesso contra instância PostgreSQL nesta fase.
- **Compatibilidade inferida:** documentação PostgreSQL para `has_table_privilege`, `aclexplode`, `acldefault`, privilégio `MAINTAIN` (PG 17+).

### E. Critérios de aceitação (047.5.3)

| # | Critério | Resultado |
|---|----------|-----------|
| 1 | F.6a sem `has_table_privilege` com PUBLIC | **Atendido** |
| 2 | F.7a sem `has_function_privilege` com PUBLIC | **Atendido** |
| 3 | F.6b/F.7b PUBLIC via `grantee = 0` | **Atendido** |
| 4 | MAINTAIN só PG 17+ (`>= 170000`) | **Atendido** |
| 5 | PG 15–16 sem chamada inválida a MAINTAIN | **Atendido** (branches `MAINTAIN_NOT_APPLICABLE`) |
| 6 | `relacl`/`proacl` NULL com `COALESCE` + `acldefault` | **Atendido** |
| 7 | Objetos ausentes sem erro (F.6a/b, F.7a/b) | **Atendido** |
| 8 | Assinaturas RPC 030/031 | **Atendido** |
| 9 | Scripts READ-ONLY | **Atendido** |
| 10 | Sem DDL/DML | **Atendido** |
| 11 | Sem presumir objetos no Hosted | **Atendido** |
| 12 | Sem acesso a chaves/segredos | **Atendido** |
| 13 | Nenhum arquivo de implementação alterado | **Atendido** |
| 14 | Nenhuma operação Hosted | **Atendido** |

**Scripts revisados em profundidade:** F.6a, F.6b, F.7a, F.7b; checagem cruzada F.1–F.5, F.8–F.11.

**Limitações não verificadas:** comportamento runtime de `has_table_privilege(..., 'MAINTAIN')` em PG 17/18; cardinalidade exata de resultados F.6b com ACL vazia pós-REVOKE.

### F. Arquivos alterados

| Arquivo | Alteração |
|---------|-----------|
| `docs/audits/FASE_047_5_PREPARACAO_OPERACIONAL_STAGING.md` | §7 F.6/F.7; §14.2; §13; §15.6; §16 |

### G. Segurança operacional

- **Supabase Hosted:** não acessado.
- **Migrations 030/031:** não aplicadas.
- **Edge Functions:** não publicadas.
- **Secrets / `.env*`:** não lidos nem alterados.
- **DDL/DML:** não executados.
- **Commit / push:** não realizados.

### H. Veredito (047.5.3)

| Classificação | **APROVADO PARA EXECUÇÃO MANUAL DOS SCRIPTS READ-ONLY** |
|---------------|----------------------------------------------------------|

**Ressalva documental:** validação foi **estática**; executar F.6a/F.7a/F.6b/F.7b no SQL Editor do projeto staging confirmado e arquivar resultados antes de qualquer DDL.

**Não** significa staging aprovado, migrations aplicadas ou BYOK pronto para produção.