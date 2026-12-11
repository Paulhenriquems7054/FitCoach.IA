# FASE IA-A.2.1 — Auditoria READ-ONLY: Supabase Hosted (BYOK individual + opt-in)

**Projeto:** FitCoach.IA  
**Modo:** Somente leitura (código local + consultas SQL para execução manual)  
**Data:** 2025-12-07  
**Base:** IA-A.1 (`FASE_IA_A1_BYOK_INDIVIDUAL_ALUNOS.md`)

---

## 1. Resumo executivo

A arquitetura **local** alinha-se à **Opção A (BYOK individual do aluno)**: credenciais Gemini criptografadas no servidor (`user_ai_credentials`, migration **030** no repositório), resolução por `user.id` do JWT nas Edge Functions `ai-byok-credential` e `ai-proxy`, e política no cliente via `invokeAiWithPolicy` (aluno + opt-in de sessão + status BYOK).

**O que está comprovado no código local:** desenho de isolamento por `auth.uid()`, ausência de `apiKey` no body do `ai-proxy`, criptografia AES-GCM na Edge, tabela sem GRANT para `authenticated` (apenas `service_role`), RPC `get_ai_credential_status` sem retorno de segredo.

**Evidência Hosted (2025-12-07, F.1):** `user_ai_credentials`, `ai_proxy_rate_buckets` e `ai_proxy_inflight` com **`table_exists: false`** — migrations **030/031 não aplicadas** neste projeto Supabase.

**Evidência Hosted F.3 (2025-12-07):** `get_ai_credential_status`, `ai_proxy_rate_limit_consume` e `ai_proxy_rate_limit_release` com **`function_exists: false`**.

**Ainda não comprovado no Hosted:** deploy/versão das Edge Functions, `AI_CREDENTIALS_ENCRYPTION_KEY`, isolamento A/B, comportamento do app quando RPC/Edge falham.

**Lacuna crítica de produto/segurança:** o **opt-in não existe no backend** — apenas `sessionStorage`. Qualquer cliente que invoque **`ai-proxy` diretamente** com JWT válido e BYOK configurado **não passa** por verificação de perfil aluno nem opt-in no servidor (**RISCO P1** até IA-A.2.2).

**Persistência Hosted para opt-in:** não há tabela/coluna/RPC dedicada no repositório; `modo_demo` e flags comerciais em `users` **não** devem ser reutilizadas.

---

## 2. Escopo e limitações

| Item | Situação |
|------|----------|
| Conexão ao Supabase Hosted pelo Cursor | **Não realizada** (conforme instrução) |
| DDL/DML no Hosted | **Não executado** |
| Alteração de código do projeto | **Não realizada** (apenas este documento) |
| Edge Functions | Apenas **leitura** do código em `supabase/functions/` |
| Secrets | **Não solicitados nem exibidos** |
| Chamadas pagas ao Gemini | **Nenhuma** |

Evidências Hosted devem ser coladas pelo responsável após rodar as consultas da §5 no SQL Editor.

---

## 3. Arquitetura BYOK (modelo encontrado no repositório)

```mermaid
sequenceDiagram
  participant UI as AiCredentialsPage
  participant EdgeCred as ai-byok-credential
  participant DB as user_ai_credentials
  participant Policy as invokeAiWithPolicy
  participant EdgeProxy as ai-proxy
  participant Gemini as Google Gemini

  UI->>EdgeCred: POST upsert (apiKey transitório)
  EdgeCred->>EdgeCred: encryptSecret (AES-GCM)
  EdgeCred->>DB: INSERT/UPDATE service_role
  Policy->>Policy: auth + aluno + session opt-in
  Policy->>EdgeProxy: invoke (JWT, sem apiKey)
  EdgeProxy->>DB: getActiveCredential(user.id)
  EdgeProxy->>Gemini: REST com apiKey descriptografada
```

**Nota:** `getActiveCredential` é função **TypeScript na Edge** (`supabase/functions/_shared/byok_credentials.ts`), não função SQL Postgres.

---

## 4. Etapa A — Evidências do repositório local

### 4.1 Cadastro e associação da chave

| # | Pergunta | Resposta | Evidência |
|---|----------|----------|-----------|
| 1 | Como o aluno cadastra? | UI `pages/AiCredentialsPage.tsx` → `validateAndSaveByokCredential` → `supabase.functions.invoke('ai-byok-credential', { action: 'upsert', apiKey, defaultModel })` | `byokCredentialService.ts` L43–54; `AiCredentialsPage.tsx` `handleSave` |
| 2 | Associação ao usuário | Edge `upsertUserCredential(supabase, user.id, ...)` após `requireAuthenticatedUser` | `ai-byok-credential/index.ts` L41, L98 |
| 3 | Só `auth.uid()`? | **Sim** no proxy e credencial; comentário explícito “ignora userId no body” na Edge credencial | `ai-byok-credential/index.ts` L3–4; `ai-proxy/index.ts` L2–4, L78–82 |
| 4 | Aluno usa chave de outro? | Cliente não lê ciphertext; proxy usa `user.id` do JWT. **Cross-user depende de JWT + service_role na Edge** — **NÃO VALIDADO NO HOSTED** | `byok_credentials.ts` `getActiveCredential` L22–33 `.eq('user_id', userId)` |
| 5 | Criptografia onde? | **Servidor (Edge Deno)** `encryptSecret` / `decryptSecret` AES-256-GCM | `byok_crypto.ts` |
| 6 | Onde ficam dados cripto? | Colunas `key_ciphertext`, `key_iv` em `user_ai_credentials` | `030_user_ai_credentials_byok.sql` L11–12 |
| 7 | Proteção à chave | REVOKE ALL para `anon`/`authenticated`; GRANT só `service_role`; sem políticas RLS permissivas no script 030 | `030` L36–42 |
| 8 | Chave em logs/respostas? | Proxy loga JSON sem apiKey; `sanitizeErrorMessage` redige padrão `AIza…`; status RPC retorna hint mascarado | `ai-proxy/index.ts` L184–195; `byok_crypto.ts` L54–57; `get_ai_credential_status` L54–68 |
| 9 | JWT na Edge? | `requireAuthenticatedUser` exige Bearer, `auth.getUser(token)` | `_shared/auth.ts` L12–37 |
| 10 | Proxy aceita chave do cliente? | **Não** — `ProxyBody` sem campo `apiKey`; credencial via `getActiveCredential` | `ai-proxy/index.ts` L20–36, L82 |
| 11 | Status no servidor? | RPC `get_ai_credential_status()` ou Edge `action: 'status'` | `byokCredentialService.ts` L26–33 |
| 12 | Revogação/substituição | `revokeUserCredential` seta `revoked_at`; upsert atualiza registro ativo único por `(user_id, provider)` | `byok_credentials.ts` L59–125 |
| 13 | Bypass de `invokeAiWithPolicy`? | **Sim, tecnicamente:** `invokeAiProxy` só é usado por `invokeAiWithPolicy` e testes; **qualquer cliente HTTP** com JWT pode chamar a função `ai-proxy` **sem** opt-in/aluno. Ollama (`iaController`) contorna Gemini mas é IA local | `grep invokeAiProxy` → só `invokeAiWithPolicy.ts`, `aiGatewayService.ts`, testes; `iaController.ts` + `assistantService.ts` |

### 4.2 Opt-in (sessão)

| Aspecto | Evidência |
|---------|-----------|
| Criado | `enableStudentAiOptInSession` em `studentAiOptInSession.ts`; ao salvar chave em `AiCredentialsPage.tsx` L96 |
| Lido | `isStudentAiOptedInSession(authUserId)` em `invokeAiWithPolicy.ts` L91 |
| Removido | `disableStudentAiOptInSession` em revoke/desativar IA (`AiCredentialsPage.tsx` L122, L137) |
| Vinculado ao usuário | Chave `fitcoach.student_ai_opt_in.session.v1:{userId}` |
| Logout | **Não há** limpeza em `signOut` / `useAutoLogout` — **RISCO P2** (resíduo em sessionStorage, não autoriza outro usuário se ID difere) |
| Autoridade | **Somente cliente**; Edge **não** valida opt-in |
| Pontos de entrada Gemini | Migrados usam `invokeAiWithPolicy` (chatbot, assistant, geminiService, live pré-check) |

### 4.3 Referências solicitadas (inventário resumido)

| Termo | Uso relevante pós IA-A.1 |
|-------|---------------------------|
| `user_ai_credentials` | Migration 030; Edge read/write service_role |
| `getActiveCredential` | Edge TS apenas |
| `auth.uid()` | RPC `get_ai_credential_status` L63 |
| `studentAiOptInSession` | Política IA-A.1 |
| `sessionStorage` | Opt-in |
| `novoAiAccessService` | Legado; `consumirUsoAposChamada` **sem** consumidores nas rotas Gemini migradas; ainda `LimitesUsageIndicator`, `LoginPage` demo |
| `aiAccessService` | `App.tsx`, `TrialExpiredPaywall`, `AiTrialCounter`, `StudentAiPlansPage` — **UI legada** |
| `academy_consume_usage` | `academiaLimitsService.ts` — **não** chamado pelas rotas `invokeAiWithPolicy` |
| `VITE_GEMINI_API_KEY` | `vite.config.ts` forçado `''` |

---

## 5. Consultas SQL READ-ONLY (executar manualmente no SQL Editor)

> **Regra:** não executar INSERT/UPDATE/DELETE. Não fazer SELECT em `key_ciphertext` / `key_iv`.  
> **Como colar no Supabase:** copie **apenas** o texto SQL (linhas que começam com `--`, `SELECT`, `WITH`, etc.). **Não** cole as linhas com `` ``` `` nem a palavra `` ```sql `` — o editor Postgres retorna `syntax error at or near "```"`.  
> **Arquivo só-SQL (sem Markdown):** `docs/sql/FASE_IA_A21_HOSTED_READONLY.sql`  
> Fonte parcial: `docs/audits/FASE_047_5_PREPARACAO_OPERACIONAL_STAGING.md` (seções F.1–F.6).

### 5.1 Existência da tabela e RLS (B.1 + B.2)

```sql
-- F.1 — Tabelas BYOK e rate (esperadas após 030/031)
WITH expected(table_name) AS (
  VALUES
    ('user_ai_credentials'::text),
    ('ai_proxy_rate_buckets'::text),
    ('ai_proxy_inflight'::text)
)
SELECT
  e.table_name,
  (c.oid IS NOT NULL) AS table_exists,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS force_rls_enabled
FROM expected e
LEFT JOIN pg_namespace n ON n.nspname = 'public'
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid AND c.relkind = 'r' AND c.relname = e.table_name
ORDER BY e.table_name;
```

```sql
-- F.2 — Colunas (metadado; sem BYTEA)
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'user_ai_credentials'
ORDER BY ordinal_position;
```

```sql
-- Índices e constraints — SOMENTE se F.1 mostrar user_ai_credentials.table_exists = true
-- (caso contrário: ERROR 42P01 em ::regclass)
-- SELECT indexname, indexdef FROM pg_indexes
-- WHERE schemaname = 'public' AND tablename = 'user_ai_credentials';
```

```sql
-- F.5 — Policies RLS (esperado: 0 linhas em user_ai_credentials — acesso só service_role)
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('user_ai_credentials', 'ai_proxy_rate_buckets', 'ai_proxy_inflight')
ORDER BY tablename, policyname;
```

```sql
-- Privilégios efetivos (anon / authenticated / service_role)
SELECT
  'user_ai_credentials' AS tbl,
  has_table_privilege('anon', 'public.user_ai_credentials', 'SELECT') AS anon_select,
  has_table_privilege('authenticated', 'public.user_ai_credentials', 'SELECT') AS auth_select,
  has_table_privilege('authenticated', 'public.user_ai_credentials', 'INSERT') AS auth_insert,
  has_table_privilege('service_role', 'public.user_ai_credentials', 'SELECT') AS sr_select,
  has_table_privilege('service_role', 'public.user_ai_credentials', 'INSERT') AS sr_insert;
```

### 5.2 Funções SQL (B.3)

```sql
-- Presença de get_ai_credential_status (Postgres; NÃO confundir com getActiveCredential TS)
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS security_definer,
  p.proconfig AS config_options
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_ai_credential_status',
    'ai_proxy_rate_limit_consume',
    'ai_proxy_rate_limit_release'
  );
```

```sql
-- GRANTs de execução da RPC de status
SELECT
  routine_name,
  grantee,
  privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'get_ai_credential_status'
ORDER BY grantee, privilege_type;
```

### 5.3 Dados agregados (B.4 — sem conteúdo sensível)

```sql
-- Somente se user_ai_credentials existir; caso contrário erro esperado → anotar TABLE_MISSING
SELECT
  COUNT(*) AS total_rows,
  COUNT(*) FILTER (WHERE revoked_at IS NULL) AS active_rows,
  COUNT(DISTINCT user_id) FILTER (WHERE revoked_at IS NULL) AS distinct_users_active,
  MIN(created_at) AS oldest_created,
  MAX(updated_at) AS newest_updated
FROM public.user_ai_credentials;
```

### 5.4 Opt-in — investigar estrutura existente (somente leitura)

```sql
-- Não existe migration com student_ai_opt_in no repo; verificar colunas em users
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'users'
  AND column_name IN (
    'modo_demo', 'interacoes_demo_usadas', 'subscription_status',
    'ai_subscription_status', 'trial_active'
  )
ORDER BY column_name;
```

```sql
-- Busca por tabelas com nome sugestivo (preferências)
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (
    table_name ILIKE '%preference%'
    OR table_name ILIKE '%opt%'
    OR table_name ILIKE '%consent%'
  )
ORDER BY table_name;
```

**Interpretação:** colunas comerciais/demo **não** satisfazem requisitos de opt-in IA-A.1 (explicitamente excluídas na decisão de produto).

---

## 6. Checklist Edge Functions Hosted (execução manual no painel)

Marcar após inspeção; até lá: **NÃO VALIDADO NO HOSTED**.

### 6.1 `ai-byok-credential`

| Item | Repo local | Hosted |
|------|------------|--------|
| Função implantada | Código em `supabase/functions/ai-byok-credential/index.ts` | ☐ NÃO VALIDADO |
| Versão = código local (hash/data deploy) | — | ☐ NÃO VALIDADO |
| JWT obrigatório | `requireAuthenticatedUser` | ☐ NÃO VALIDADO |
| Identidade só do token | `user.id` em upsert/revoke | ☐ NÃO VALIDADO |
| Body sem `userId` efetivo | Comentário + código | ☐ NÃO VALIDADO |
| Chave não retornada após save | Retorna `status` RPC | ☐ NÃO VALIDADO |
| `AI_CREDENTIALS_ENCRYPTION_KEY` configurado | Env na Edge | ☐ NÃO VALIDADO (sem acesso) |
| Logs sem chave completa | `sanitizeErrorMessage` | ☐ NÃO VALIDADO |
| CORS inclui origem dev/prod | `_shared/cors.ts` | ☐ NÃO VALIDADO |

### 6.2 `ai-proxy`

| Item | Repo local | Hosted |
|------|------------|--------|
| Função implantada | `ai-proxy/index.ts` | ☐ NÃO VALIDADO |
| JWT obrigatório | L78 | ☐ NÃO VALIDADO |
| Sem `apiKey` no body | `ProxyBody` | ☐ NÃO VALIDADO |
| `getActiveCredential(user.id)` | L82 | ☐ NÃO VALIDADO |
| Rate limit 031 | `consumeAiProxyRateLimit` | ☐ NÃO VALIDADO |
| Live 501 / video 501 | L98–120 | ☐ NÃO VALIDADO |
| Erros sanitizados | L257 | ☐ NÃO VALIDADO |
| **Não valida aluno/opt-in** | Ausência no código | **VALIDADO LOCALMENTE** (lacuna) |

---

## 7. Diagnóstico da persistência do opt-in

| Requisito | Estado atual | Resultado |
|-----------|--------------|-----------|
| Individual por usuário | sessionStorage por `userId` | PARCIALMENTE VALIDADO (local) |
| Explícito | Checkbox em `AiCredentialsPage` | VALIDADO LOCALMENTE |
| Desativação | Botão desativar + revoke | VALIDADO LOCALMENTE |
| Persiste após reload | **Não** (sessão navegador) | NÃO IMPLEMENTADO (persistente) |
| Independente de tenant | Sim (não usa company) | VALIDADO LOCALMENTE |
| Validado no backend antes da IA | **Não** | RISCO IDENTIFICADO |
| Limpeza no logout | **Não** | RISCO IDENTIFICADO (P2) |
| Outro aluno na mesma aba | Opt-in keyed por id — novo aluno precisa opt-in de novo | PARCIALMENTE VALIDADO |

**Conclusão:** persistência definitiva **depende** de artefato Hosted (§10).

---

## 8. Diagnóstico do legado comercial

| Artefato | Classificação | Notas |
|----------|---------------|-------|
| `invokeAiWithPolicy` + rotas migradas | Política atual | Sem `consumirUsoAposChamada` |
| `novoAiAccessService` / `academiaLimitsService` | (4) Risco reativação + (5) indicadores | `LimitesUsageIndicator`, demo login |
| `aiAccessService` | (2) UI antiga + (4) risco | Paywall, trial counter, `App.tsx` |
| `StudentAiPlansPage` | (2) Marketing B2C | Constantes de limite não enforcement IA-A.1 |
| `TrialExpiredPaywall` / `Layout` global | (2)/(4) | Ainda montado em `Layout.tsx` |
| `consumptionCompanyContext` | (5) Outras features | Não no wrapper IA |
| `exemploAtualizacaoChamadasIa.ts` | (3) Documentação exemplo | Padrão antigo |
| `usageLimitService` / voz B2C | (4) | Removido de `LiveConversation` IA-A.1; serviço permanece |
| `company_monthly_usage` RPCs | (5) Billing academia | Fora do caminho BYOK aluno |

---

## 9. Matriz de segurança

| Controle | Evidência local | Evidência Hosted | Resultado |
|----------|-----------------|------------------|-----------|
| BYOK individual | 030 + Edge upsert por `user.id` | Aguardar F.1/F.4 | PARCIALMENTE VALIDADO |
| Associação via auth.uid() | RPC + Edge | Aguardar RPC grants | PARCIALMENTE VALIDADO |
| Criptografia da chave | Edge AES-GCM | Chave mestra no painel | PARCIALMENTE VALIDADO |
| RLS | 030: RLS on, sem policies; REVOKE authenticated | Aguardar F.5/F.6 | NÃO VALIDADO NO HOSTED |
| Isolamento entre alunos | Design JWT + user_id filter | Teste manual A/B | NÃO VALIDADO NO HOSTED |
| JWT nas Edge Functions | `_shared/auth.ts` | Deploy + invocação | NÃO VALIDADO NO HOSTED |
| Proteção chave arbitrária no proxy | Sem campo no body | Idem | VALIDADO LOCALMENTE |
| Proteção exposição em logs | sanitize + log estruturado | Revisar logs painel | PARCIALMENTE VALIDADO |
| Opt-in explícito | UI + sessionStorage | — | VALIDADO LOCALMENTE |
| Persistência opt-in | sessionStorage only | Nenhuma coluna no repo | NÃO IMPLEMENTADO |
| Limpeza logout | Ausente | — | RISCO IDENTIFICADO |
| Bloqueio não-alunos | `studentAiProfile` + wrapper | Proxy não replica | PARCIALMENTE VALIDADO |
| Ausência cotas comerciais IA | Rotas migradas | — | VALIDADO LOCALMENTE |
| Fail-closed cliente | `assertStudentAiPolicyOrThrow` | Proxy sem política | PARCIALMENTE VALIDADO |

---

## 10. Riscos classificados

| ID | Sev | Descrição | Evidência | Hosted? |
|----|-----|-----------|-----------|---------|
| R-A21-01 | **P1** | `ai-proxy` não exige aluno nem opt-in — bypass com JWT + BYOK | `ai-proxy/index.ts` sem checagem; política só no TS | Correção: Edge ou RPC na IA-A.2.2 |
| R-A21-02 | **P1** | Opt-in não persistido nem validado no servidor | `studentAiOptInSession.ts` | Migration + RPC |
| R-A21-03 | **P1** | Migration 030/031 possivelmente ausente no Hosted | Cabeçalho 030 “LOCAL ONLY”; F.1 manual | Aplicar staging com autorização |
| R-A21-04 | **P2** | Legado comercial (`aiAccessService`, paywalls) ainda ativo na UI | `Layout.tsx` `TrialExpiredPaywall`, `AiTrialCounter` | Limpeza IA-A.2.3+ |
| R-A21-05 | **P2** | Opt-in não limpo no logout | grep signOut sem `disableStudentAiOptIn` | Limpar sessionStorage no logout |
| R-A21-06 | **P2** | `fetchByokCredentialStatus` fail → `configured: false` (ok) mas Edge 404 pode mascarar erro | `byokCredentialService.ts` L35–37 | Observabilidade |
| R-A21-07 | **P3** | Ollama/`iaController` — IA local sem BYOK | `assistantService` + `iaController` | Aceitável se só localhost; documentar |
| R-A21-08 | **P3** | Chaves órfãs em sessionStorage após troca de usuário | Sem impacto cruzado se userId correto | Higiene logout |

---

## 11. Dependências para próxima fase

1. Resultados das consultas §5 (principalmente F.1, F.5, F.6, grants RPC).
2. Confirmação de deploy `ai-byok-credential` e `ai-proxy` + secrets Edge.
3. Decisão de produto confirmada: opt-in **não** reutiliza `modo_demo` / trial / assinatura.

---

## 12. Recomendação técnica (sem implementar)

1. **Não** declarar BYOK seguro em produção até F.1/F.5 + teste A/B de credenciais no Hosted.
2. **Priorizar** validação servidor de **perfil aluno + opt-in** antes de `getActiveCredential` (IA-A.2.2).
3. **Desacoplar** UI legada de trial/planos B2C das superfícies de IA opcional.
4. Manter **030** como base de credenciais; não reintroduzir `VITE_GEMINI_API_KEY`.

---

## 13. Proposta IA-A.2.2 (não implementar nesta fase)

### 13.1 Modelo recomendado de persistência do opt-in

Nova tabela dedicada (preferível a coluna solta em `users` por clareza e RLS):

```text
public.student_ai_opt_in (
  user_id UUID PK REFERENCES auth.users(id) ON DELETE CASCADE,
  opted_in BOOLEAN NOT NULL DEFAULT false,
  opted_in_at TIMESTAMPTZ,
  opted_out_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
)
```

Alternativa mínima: coluna `users.student_ai_opted_in BOOLEAN` + trigger de proteção billing (avaliar interação com `protect_users_billing_columns`).

### 13.2 Migration (dependência Hosted)

- Nova migration **após 030** (ex.: `032_student_ai_opt_in.sql` — número a confirmar na ordem do projeto).
- RPC `get_student_ai_opt_in_status()` → JSON `{ opted_in: boolean }` para `auth.uid()` apenas.
- RPC `set_student_ai_opt_in(p_opted_in boolean)` com validação `auth.uid()` e perfil aluno (reutilizar lógica de `user_has_active_student_license` **ou** checagem `gym_role`/`tenant_role` — **não** amarrar a academia ativa).

### 13.3 RLS

- `ENABLE ROW LEVEL SECURITY` + **FORCE** se política exigir.
- Política: `SELECT/UPDATE` onde `user_id = auth.uid()` **ou** sem policy e acesso só via `SECURITY DEFINER` RPC (padrão 030).

### 13.4 Validação backend

- Opção A: estender `ai-proxy` — após JWT, chamar RPC opt-in + função “is_student_profile”.
- Opção B: RPC única `assert_student_ai_allowed()` usada pela Edge.
- Cliente: `invokeAiWithPolicy` lê opt-in via RPC (substituir sessionStorage como autoridade; sessionStorage só cache UI).

### 13.5 Logout e troca de usuário

- Em `signOut` / `useAutoLogout`: `disableStudentAiOptInSession` + invalidar cache RPC.
- Ao login: não restaurar opt-in sem leitura Hosted.

### 13.6 Plano de testes (mocks + staging)

- Jest: mock RPC opt-in; proxy negado se `opted_in=false`.
- Staging: dois alunos A/B — A não invoca com credencial de B; opt-out bloqueia proxy mesmo com BYOK.
- Sem chamadas pagas: validar só HTTP 403 e RPC.

### 13.7 Compatibilidade

- Mantém BYOK 030 e `invokeAiWithPolicy`.
- Não reativar `academy_consume_usage` para IA opcional.

---

## 14. Declaração do que não foi executado

- Nenhuma migration criada ou aplicada.
- Nenhuma consulta mutável executada no Hosted.
- Nenhuma tabela, coluna ou política alterada.
- Nenhuma Edge Function alterada ou implantada.
- Nenhuma chamada paga ao Gemini.
- Nenhum secret exibido.
- Nenhum commit ou push.
- Nenhuma alteração funcional nos arquivos de implementação (exceto criação deste relatório).

---

## 15. Critério de conclusão — status

| Bloco | Status |
|-------|--------|
| Comprovado no código local | §4, §7–8, design 030/Edge |
| Comprovado no Hosted | **Pendente** — aguardar resultados §5 |
| Inspeção manual pendente | Painel Edge, secrets, CORS, logs |
| Correções antes de opt-in definitivo | R-A21-01, R-A21-02, validação 030 |

**Fase IA-A.2.1 concluída** como auditoria documental. **Não** declarar BYOK seguro em produção.

---

## 16. Evidências Hosted fornecidas pelo responsável (2025-12-07)

Interpretação objetiva dos resultados reportados após execução manual no SQL Editor.

| Consulta / sintoma | Resultado | Interpretação |
|--------------------|-----------|---------------|
| SQL com `` ``` `` no texto | `ERROR: 42601: syntax error at or near "```"` | Erro de colagem Markdown; repetir sem cercas de código |
| `FROM public.user_ai_credentials` | `ERROR: 42P01: relation "public.user_ai_credentials" does not exist` | **Tabela 030 ausente no Hosted** — BYOK Postgres **não** está provisionado |
| Colunas em `users` (filtro comercial) | `ai_subscription_status`, `interacoes_demo_usadas`, `modo_demo`, `subscription_status` existem | Legado comercial/demo; **não** usar como opt-in IA-A.1 |
| `pg_policies` para tabelas 030/031 | Success, **0 linhas** | Consistente com tabelas inexistentes ou sem policies nomeadas |
| F.1 (tabelas BYOK) | §16.1 — três tabelas `table_exists: false` | Migrations **030/031 não aplicadas** |
| F.3 (RPCs BYOK/rate) | §16.2 — três funções `function_exists: false` | RPC **030/031 ausentes**; `fetchByokCredentialStatus` cai em fallback Edge |
| Índices/constraints em `user_ai_credentials` | `42P01` em `::regclass` | **Esperado** — não rodar esse bloco até F.1 indicar `table_exists: true` |

### Impacto imediato no produto Hosted

1. **`get_ai_credential_status`** e armazenamento em `user_ai_credentials` provavelmente **ausentes** → `fetchByokCredentialStatus` tende a falhar ou retornar `configured: false`; cadastro de chave em Minha IA **não** persiste no banco até aplicar migration **030** (com autorização explícita da fase de deploy) + secrets Edge + deploy `ai-byok-credential` / `ai-proxy`.
2. **R-A21-03** deixa de ser hipótese e passa a **confirmado no Hosted**: infra BYOK SQL não aplicada.
3. IA opcional no cliente (IA-A.1) **não** pode ser considerada operacional em produção contra este banco.

### 16.1 Resultado F.1 (Hosted, 2025-12-07)

| table_name | table_exists |
|------------|----------------|
| ai_proxy_inflight | false |
| ai_proxy_rate_buckets | false |
| user_ai_credentials | false |

`rls_enabled` / `force_rls_enabled` nulos = normal (tabela ausente no catálogo).

### 16.2 Resultado F.3 (Hosted, 2025-12-07)

| function_name | function_exists |
|---------------|-----------------|
| get_ai_credential_status | false |
| ai_proxy_rate_limit_consume | false |
| ai_proxy_rate_limit_release | false |

**Conclusão:** o pacote SQL BYOK (**030**) e rate (**031**) está **inteiro ausente** neste projeto (tabelas + RPCs). No cliente, `byokCredentialService.fetchByokCredentialStatus` tenta `rpc('get_ai_credential_status')` e, falhando, invoca Edge `ai-byok-credential` com `action: status` — sem tabela no banco, **upsert/revoke de chave não pode funcionar** mesmo com Edge deployada.

### Próximo passo (fora do SQL)

1. Painel Supabase → **Edge Functions**: existem `ai-byok-credential` e `ai-proxy`? Último deploy?
2. Painel → **Secrets** da Edge: `AI_CREDENTIALS_ENCRYPTION_KEY` configurado? (não expor valor; só sim/não)
3. App em produção: teste funcional “Minha IA” → esperado erro ou `configured: false` até **030/031** aplicados em fase de deploy autorizada.
4. **Não** rodar SQL em `user_ai_credentials` até migration 030 existir.

### Atualização parcial da matriz (§9)

| Controle | Evidência Hosted (2025-12-07) | Resultado |
|----------|----------------------------------|-----------|
| BYOK individual (tabela) | F.1: `user_ai_credentials` **false** | **NÃO IMPLEMENTADO NO HOSTED** |
| Rate limit 031 | F.1: `ai_proxy_*` **false** | **NÃO IMPLEMENTADO NO HOSTED** |
| RLS 030 | Tabela ausente | **N/A** |
| Opt-in persistência | Colunas comerciais apenas; sem `student_ai_opt_in` | **NÃO IMPLEMENTADO** |
| RPC get_ai_credential_status | F.3: **false** | **NÃO IMPLEMENTADO NO HOSTED** |
| Rate limit RPC 031 | F.3: **false** | **NÃO IMPLEMENTADO NO HOSTED** |