# FASE IA-A.2.5 — AUDITORIA INDEPENDENTE DE SEGURANÇA E PREPARAÇÃO PARA STAGING

**Projeto:** FitCoach.IA  
**Data de execução:** 2026-12-08  
**Modo:** READ-ONLY (repositório local + testes Jest sem provedores)  
**Referências:** IA-A.2.1, IA-A.2.2 (chat), IA-A.2.3 (chat), IA-A.2.4 (`FASE_IA_A24_HARDENING_IMPLEMENTACAO_LOCAL.md`)

---

## 1. Resumo executivo

A implementação **IA-A.2.4** no repositório local **endurece de forma substantiva** o modelo BYOK individual: gate RPC `assert_student_ai_individual_access` com `auth.uid()`, Edges `ai-proxy` / `ai-byok-credential` chamando o gate com cliente JWT, consentimento persistido (migration **050**), revogação consent-before-BYOK no cliente, e ausência de chamada Gemini no cadastro BYOK.

**Veredito independente:**

| Dimensão | Avaliação |
|----------|-----------|
| Desenho de autorização (código local) | **Adequado** para o modelo de produto, com ressalvas |
| Eficácia sem deploy Hosted | **Não comprovada** em produção/staging |
| Bloqueadores para staging | **Sim** — ver achados **A25-P1-01** e estado Hosted |
| Pronto para produção | **Não** |

**Recomendação final:** **Não iniciar staging** sem (1) corrigir incompatibilidade rate-limit BYOK vs migration **031**, (2) validar grants da função `_student_ai_individual_profile_gate` no Postgres real, (3) aplicar **030 + 031 + 050** e deploy das Edges em ambiente isolado.

---

## 2. Escopo e limitações

| Item | Situação |
|------|----------|
| Alteração de código funcional | **Nenhuma** (somente este relatório) |
| SQL / deploy no Hosted | **Não executado** |
| Chamadas Gemini | **Nenhuma** |
| Supabase Local / Docker | **Não utilizado** |
| Estado Hosted | **Desconhecido** exceto evidências IA-A.2.1 (030/031 ausentes; Edges/secret não listados) |
| Testes Edge (Deno) | **Não executados** — análise estática |

Distinção usada no relatório:

- **Repo:** arquivo presente no git local.
- **Testado localmente:** Jest com mocks (não prova Postgres/Edge reais).
- **Hosted:** não verificado nesta fase (exceto histórico do usuário).

---

## 3. Inventário e integridade

### 3.1 Arquivos relevantes (Repo)

| Área | Caminhos |
|------|----------|
| Migrations | `030_user_ai_credentials_byok.sql`, `031_ai_proxy_rate_limiting.sql`, `050_student_ai_individual_consent.sql` |
| Edge shared | `_shared/student_ai_gate.ts`, `_shared/auth.ts`, `_shared/byok_credentials.ts`, `_shared/byok_crypto.ts`, `_shared/gemini_key_structural.ts`, `_shared/ai_proxy_rate.ts` |
| Edge entry | `ai-proxy/index.ts`, `ai-byok-credential/index.ts` |
| Cliente | `invokeAiWithPolicy.ts`, `studentAiConsentService.ts`, `studentAiProfile.ts`, `byokKeyStructural.ts`, `AiCredentialsPage.tsx`, `studentAiLocalUi.ts` |
| Testes | `studentAiPolicy.test.ts`, `studentAiHardening.test.ts`, `aiGatewayService.test.ts` |

### 3.2 Dependências entre migrations

```
auth.users
  ├── 017 platform_admin_roles (gate SQL)
  ├── 030 user_ai_credentials + get_ai_credential_status
  ├── 031 rate buckets + ai_proxy_rate_limit_consume/release + _ai_proxy_rate_limit_for_operation (v1)
  └── 050 consent tables + RPCs + REPLACE _ai_proxy_rate_limit_for_operation (add byok_* limits)
```

| Dependência | Evidência |
|-------------|-----------|
| **050 → 030** | `assert_student_ai_individual_access` consulta `user_ai_credentials` (050 L259–264) |
| **050 → 017** | `_student_ai_individual_profile_gate` consulta `platform_admin_roles` (050 L73–80) |
| **050 → 031** | Substitui `_ai_proxy_rate_limit_for_operation`; **não** altera whitelist de `ai_proxy_rate_limit_consume` (ver **A25-P1-01**) |
| Ordem numérica repo | 030 → 031 → … → 049 → **050** |

### 3.3 RPCs e consumidores

| RPC | Chamadores (Repo) |
|-----|-------------------|
| `assert_student_ai_individual_access` | Edge `student_ai_gate.ts` L23; cliente `studentAiConsentService.ts` |
| `get_student_ai_individual_consent_status` | `studentAiConsentService.fetchStudentAiConsentStatus` |
| `set_student_ai_individual_consent` | opt-in/out no cliente |
| `get_ai_credential_status` | `byokCredentialService`, Edge status/upsert |
| `ai_proxy_rate_limit_consume` / `release` | Edge `ai_proxy` (consume+release), `ai-byok-credential` (consume **sem** release) |

### 3.4 service_role

Usado nas Edges via `createServiceClient()` para: credenciais BYTEA, rate limit RPC. **Não** usado para decidir identidade no gate (correto — gate via `supabaseAuth` + `auth.uid()`).

---

## 4. Auditoria migration 050

### 4.1 Tabelas

**`student_ai_individual_consent`**

| Aspecto | Evidência (050) |
|---------|-----------------|
| PK | `user_id` L9 |
| FK | `REFERENCES auth.users ON DELETE CASCADE` L9 |
| Estado único | PK garante **uma linha** por usuário |
| Campos | `opted_in`, `terms_version`, timestamps L10–14 |
| Índices extras | Nenhum (PK suficiente) |

**`student_ai_individual_consent_events`**

| Aspecto | Evidência |
|---------|-----------|
| PK | `id` UUID L25 |
| FK user | L26 CASCADE |
| CHECK | `event_type IN ('opt_in','opt_out')` L30 |
| Índice | `(user_id, created_at DESC)` L33–34 |

**Histórico / origem:** registra `user_id`, `event_type`, `terms_version`, `created_at`. **Não** há coluna `source` / origem da operação (lacuna **P3**).

### 4.2 Append-only (usuários)

| Controle | Situação |
|----------|----------|
| RLS | ENABLED L39–40 |
| Políticas | **Nenhuma** para `authenticated` |
| GRANT authenticated | **REVOKE ALL** L44, L48 |
| GRANT service_role | consent: ALL L50; events: SELECT+INSERT apenas L51 |
| UPDATE/DELETE events | **Não** concedidos a service_role no script |

Imutabilidade para cliente: **forte** (sem acesso direto).  
Mutação de eventos antigos: ainda possível via **superuser/service_role** com SQL ad-hoc — apenas governança ops (**P3**).

**Opt-out repetido:** sempre `INSERT` novo evento `opt_out` (050 L209–210) — histórico poluído, não é violação de imutabilidade (**P3**).

### 4.3 RLS / cross-user

Sem políticas permissivas; mutações via RPC `SECURITY DEFINER`. Titular isolado por `auth.uid()` nas RPCs públicas. **Cross-user via SQL direto pelo app:** **não** (desde que grants no Hosted coincidam com o script).

**FORCE RLS:** não usado (igual 030/031).

### 4.4 Compatibilidade 030/031

- **Hard dep** em `user_ai_credentials` para BYOK no assert.
- **031** deve existir antes do rate limit BYOK; porém a função `consume` precisa aceitar operações `byok_*` (**defeito A25-P1-01**).

---

## 5. Auditoria das RPCs

### 5.1 Resumo SECURITY / grants

| Função | SEC DEF | search_path | authenticated | anon | service_role |
|--------|---------|-------------|---------------|------|--------------|
| `_student_ai_individual_profile_gate` | Sim L60 | `pg_catalog, public` | **Não revogado explicitamente** L115 | — | — |
| `get_student_ai_individual_consent_status` | Sim L124 | seguro | GRANT L145 | REVOKE L144 | GRANT L146 |
| `set_student_ai_individual_consent` | Sim L157 | seguro | GRANT L218 | REVOKE L217 | GRANT L219 |
| `assert_student_ai_individual_access` | Sim L228 | seguro | GRANT L277 | REVOKE L276 | GRANT L278 |

### 5.2 `_student_ai_individual_profile_gate` — prioritário

- **REVOKE ALL FROM PUBLIC** apenas (050 L115).
- **Não** há `REVOKE FROM authenticated` / `anon` (contraste com demais RPCs do pacote).
- **Risco:** se `authenticated` puder `EXECUTE`, um cliente poderia chamar `rpc('_student_ai_individual_profile_gate', { p_user_id: '<vítima>' })` e inferir elegibilidade (**A25-P2-01**).
- **Mitigação esperada:** alinhar ao padrão 030/031 — `REVOKE ... FROM authenticated, anon`; manter chamadas só internas às RPCs DEFINER.

**Justificativa DEFINER:** ler `users` e `platform_admin_roles` sem expor tabelas ao cliente — **adequada**, desde que não seja API pública.

### 5.3 `assert_student_ai_individual_access`

| Requisito | Repo |
|-----------|------|
| Só `auth.uid()` | Sim L232 |
| Sem userId do cliente | Sim |
| Consent | Sim L249–256 → `AI_OPT_IN_REQUIRED` |
| BYOK opcional | `p_require_byok` L258–268 |
| Platform dev/SA | Via gate L73–83 |
| Papéis bloqueadores antes de aluno | gym L99–101, tenant L103–105 |
| `access_blocked` | L95–97 |
| Falha fechada | Retorna JSON `allowed:false` (não EXCEPTION) — Edge mapeia indisponibilidade L27–28 `student_ai_gate.ts` |
| Dados sensíveis | Não retorna ciphertext/chave |

**Não verifica** `users.role = 'developer'` legado — só `platform_admin_roles` (**A25-P2-02**).

### 5.4 Consent RPCs

| Requisito | Situação |
|-----------|----------|
| Adesão exige auth | `auth.uid()` L161 |
| Perfil elegível no opt-in | gate L170–176 |
| Versão termos | Obrigatória no opt-in L179–182; **sem allowlist** de versões |
| Terceiros | Impossível (uid fixo) |
| Opt-out | Idempotente no estado; eventos repetidos |
| Histórico não sobrescrito | Events só INSERT |

---

## 6. Auditoria Edge Functions

### 6.1 `ai-proxy` — ordem real vs esperada

| # | Esperado | Real (`ai-proxy/index.ts`) |
|---|----------|----------------------------|
| 1 | JWT | L83 `requireAuthenticatedUser` |
| 2 | Identidade | `user.id` L84 |
| 3 | RPC gate (JWT) | L88–103 **antes** do body |
| 4–6 | Elegibilidade/consent/BYOK | Dentro da RPC |
| 7 | Rate limit | L133–146 |
| 8–9 | Credencial + decrypt | L148–158, `getActiveCredential` |
| 10 | Gemini | L190+ **após** validações |

**Divergência menor:** corpo JSON lido após gate (L105) — aceitável; Gemini só após gate.

**Cenários (análise estática):**

| Cenário | Comportamento esperado no Repo |
|---------|-------------------------------|
| JWT ausente/inválido | `AuthError` L276–277 |
| Não elegível / sem consent / sem BYOK | 403/503 L88–103 |
| RPC erro | `AI_AUTHORIZATION_UNAVAILABLE` → 503 L46 `student_ai_gate.ts` |
| Rate fail | 503 L137 ou 429 L140 |
| `userId` / `apiKey` no body | Tipo `ProxyBody` sem esses campos L25–41 |
| Credencial outro usuário | `.eq('user_id', userId)` em `byok_credentials.ts` |

### 6.2 `ai-byok-credential`

| Operação | Autorização (Repo) |
|----------|---------------------|
| **status** | Perfil via `assertStudentAiProfileOnly` — **inclui consent** (gate `requireByok:false` ainda checa opt-in) L71–75, `student_ai_gate.ts` L38–41 |
| **upsert** | Gate consent+perfil, rate, structural key L88–132 |
| **revoke** | **Apenas** JWT + `user.id` L83–85 — **sem** exigir consent (**correto** pós IA-A.2.4) |
| **validate** | Perfil+consent implícito + rate L92–95 |
| Gemini no upsert | **Ausente** (structural only) |
| Chave na resposta | Não (só status/hint) |
| `body.userId` | Ignorado L61 |

**Ponto crítico revogação:** atende especificação — revoke não exige consent ativo.

**A25-P2-03:** `assertStudentAiProfileOnly` chama a mesma RPC com `requireByok:false`, mas SQL **ainda exige** `opted_in` — aluno sem consent não vê status BYOK nem valida chave estruturalmente.

**A25-P1-02:** `consumeAiProxyRateLimit` no BYOK **não** chama `release` — incrementa `ai_proxy_inflight` (031 L125–127) — vazamento de concorrência após cadastros.

---

## 7. BYOK e criptografia

| Item | Evidência |
|------|-----------|
| AES-256-GCM | `byok_crypto.ts` L34 |
| IV 12 bytes | L32 |
| Tag GCM | WebCrypto `subtle.encrypt` (tag embutida no ciphertext) |
| Armazenamento | `key_ciphertext`, `key_iv` BYTEA 030 |
| Associação | `user_id` + JWT em Edge |
| `encryption_key_version` | Metadado L89 `byok_credentials.ts`; decrypt usa **uma** env key |
| Rotação real | **Não implementada** |
| Logs | Proxy L206–216 sem apiKey; `sanitizeErrorMessage` L55–57 |
| Frontend | Hint mascarado; sem persistência de chave em storage na página |

---

## 8. Rate limit

| Operação | Limite em `_ai_proxy_rate_limit_for_operation` (050 L297–298) | Whitelist `consume` (031 L92–94) |
|----------|---------------------------------------------------------------|----------------------------------|
| `byok_upsert` | 5/min | **NÃO listada** |
| `byok_validate` | 15/min | **NÃO listada** |
| `text`, etc. | 050/031 | Sim |

**A25-P1-01 (bloqueador staging):** Edge chama `consume(..., 'byok_upsert')` (`ai-byok-credential` L97–99); RPC retorna `operation_not_allowed` (031 L95) → Edge trata como rate negado (429) L100–108 → **cadastro BYOK inviável** após deploy conjunto 031+050.

**Fail-closed ai-proxy:** RPC indisponível → 503 L136–137 (**adequado**).

---

## 9. Matriz de autorização (SQL + TS)

Regras espelhadas em `_student_ai_individual_profile_gate` (050 L99–111) e `studentAiProfile.ts` L14–23 (+ platform no TS via snapshot).

| Perfil | SQL gate | TS pré-RPC | Edge após 2.4 |
|--------|----------|------------|---------------|
| Aluno + consent + BYOK | Permitir | Permitir se RPC ok | Permitir |
| Aluno sem consent | `AI_OPT_IN_REQUIRED` | RPC bloqueia | Bloquear |
| Aluno sem BYOK | `BYOK_NOT_CONFIGURED` | RPC bloqueia | Bloquear |
| Personal / professor / recepção / admin | `STUDENT_PROFILE_REQUIRED` | TS bloqueia | Bloquear |
| Platform dev/SA | Negado (roles) | TS bloqueia | Bloquear |
| Aluno + papel bloqueador | Bloqueado primeiro | Bloqueado | Bloquear |
| `access_blocked` | `ACCOUNT_ACCESS_BLOCKED` | TS bloqueia | Bloquear |
| B2C sem student role | `STUDENT_PROFILE_REQUIRED` | Bloqueado | Bloquear |
| Não autenticado | `UNAUTHENTICATED` | Bloqueado | `AuthError` |

**Divergência TS/SQL:** `users.role = 'developer'` sem linha em `platform_admin_roles` — TS pode bloquear (snapshot) enquanto SQL **permite** se for `gym_role=student` (**A25-P2-02**).

---

## 10. Logout, sessão e frontend

| Verificação | Resultado |
|-------------|-----------|
| Autoridade backend | `assertStudentAiIndividualAccessRpc` em `invokeAiWithPolicy.ts` L98 |
| sessionStorage como autoridade | **Removido** do policy path; legado `studentAiOptInSession.ts` documentado |
| Logout limpa UI | `Header.tsx` + `useAutoLogout.ts` → `clearStudentAiLocalUiState` |
| Chave em storage | Input password apenas; não persistida em `AiCredentialsPage` |
| Revogação UI | `disableStudentAiIndividualFully` — consent primeiro (`studentAiConsentService.ts`) |
| Loading concede IA? | `AiAccessGate` `allowed === null` → render null (fail closed para render) |

**Gap:** `LoginPage` signOut não chama `clearStudentAiLocalUiState` (só Header/autoLogout) — resíduo visual legado possível (**A25-P3-02**).

---

## 11. Rotas alternativas de IA

| Entrada | Classificação | Bypass política produção? |
|---------|---------------|---------------------------|
| `invokeAiWithPolicy` → `ai-proxy` | **Produção BYOK** | Não (se Hosted deployado + gate) |
| `invokeAiProxy` direto (`aiGatewayService.ts` L71) | Transporte | Cliente pode chamar; **backend deve negar** sem gate |
| `assistantService` + `iaController` | **Local Ollama** primeiro L270 | Fallback online usa `invokeAiWithPolicy` — BYOK política no fallback |
| `iaController` “API externa” | Legado comentário | Fallback é callback — BYOK quando via assistant |
| `@google/genai` no bundle | Bloqueado/neutralizado `vite.config.ts` | N/A |
| `VITE_GEMINI_API_KEY` | Esvaziada no build L383 | N/A |
| `gymApiKeyService` Gemini master | Comentado L339+ | Inativo |
| `aiAccessService` / trial paywall | Legado B2C UI | Paralelo; não substitui gate BYOK nas rotas migradas |
| Testes `invokeAiProxy` | Mock | Esperado |

**Ollama:** não substitui Gemini Hosted; pode responder offline **sem** consumir BYOK — comportamento **deliberado local**, fora do escopo BYOK cloud (**documentar** para operadores — **P3**).

---

## 12. Testes e evidências

### Executados (2026-12-08)

```
studentAiPolicy.test.ts   PASS
studentAiHardening.test.ts PASS
aiGatewayService.test.ts  PASS
(24 testes)
```

### Lacunas de cobertura (não confundir com segurança Hosted)

| Cenário | Coberto por teste? |
|---------|-------------------|
| Gate Edge real com Postgres | **Não** |
| `operation_not_allowed` BYOK | **Não** (defeito não testado) |
| Inflight leak BYOK | **Não** |
| `_profile_gate` EXECUTE authenticated | **Não** |
| Chamada direta HTTP `ai-proxy` | **Não** (teste manual staging) |
| Developer só `users.role` | **Não** |
| Matriz completa 30 cenários IA-A.2.3 | **Parcial** (~24 testes cliente) |

---

## 13. Riscos classificados

| ID | Sev. | Arquivo / linha | Evidência | Impacto | Staging? | Correção recomendada (fase futura) |
|----|------|-----------------|-----------|---------|----------|-------------------------------------|
| **A25-P1-01** | **P1** | `031` L92–96 vs `ai-byok-credential` L97–99 | `byok_*` ∉ whitelist `consume` | Upsert/validate BYOK sempre negados | **Impede** | Estender whitelist em `ai_proxy_rate_limit_consume` ou RPC rate dedicada BYOK |
| **A25-P1-02** | **P1** | `031` L125–127; `ai-byok-credential` sem `finally release` | inflight++ sem release | Auto-DoS concorrência (3 upserts) | **Impede** | `release` após BYOK ou consume sem inflight para byok_* |
| **A25-P1-03** | **P1** | Hosted IA-A.2.1 | 030/031/050/Edges ausentes | IA BYOK inoperante / falsa segurança | **Impede** | Deploy pacote completo |
| **A25-P2-01** | P2 | `050` L115 | `_profile_gate` sem REVOKE authenticated | Enumeração elegibilidade | Verificar no Hosted | REVOKE EXECUTE authenticated/anon |
| **A25-P2-02** | P2 | `050` gate vs `studentAiProfile` | SQL ignora `users.role` developer | Divergência TS/SQL | Teste A/B | Negar `users.role` ou alinhar só platform table |
| **A25-P2-03** | P2 | `student_ai_gate.ts` L38–41; `050` L249–256 | status/validate exigem consent | UX / revogar antes de ver status | Não | RPC `profile_only` sem consent ou status separado |
| **A25-P2-04** | P2 | N/A Hosted | Pacote não validado E2E | Regressões RLS/grants | Sim | Auditoria pós-apply SQL |
| **A25-P3-01** | P3 | `050` opt-out L209 | Eventos duplicados | Auditoria ruidosa | Não | INSERT evento só se mudança estado |
| **A25-P3-02** | P3 | `LoginPage` signOut | sem `clearStudentAiLocalUiState` | UI legado | Não | Limpar no fluxo login |
| **A25-P3-03** | P3 | structural key | sem prova criptográfica Google | Chaves inválidas aceitas no cadastro | Não | Validação opcional explícita separada |
| **A25-P3-04** | P3 | `encryption_key_version` | metadado | Sem rotação | Não | Runbook rotação |

**P0:** nenhum identificado no código local que contorne gate **após** deploy correto — exceto **estado Hosted ausente** (risco operacional, tratado como P1).

---

## 14. Plano de preparação para staging (somente leitura — não executar)

### 14.1 Pré-requisitos

1. Projeto Supabase **isolado** (staging).
2. Backup / snapshot antes de DDL.
3. Chave `AI_CREDENTIALS_ENCRYPTION_KEY` gerada e backup offline (sem commit).

### 14.2 Verificações Hosted **antes** de aplicar DDL

Usar / estender `docs/sql/FASE_IA_A21_HOSTED_READONLY.sql` + blocos:

```sql
-- existência 050
SELECT to_regclass('public.student_ai_individual_consent') IS NOT NULL;
SELECT to_regclass('public.student_ai_individual_consent_events') IS NOT NULL;

-- RPCs 050
SELECT proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND proname IN (
  'assert_student_ai_individual_access',
  'get_student_ai_individual_consent_status',
  'set_student_ai_individual_consent',
  '_student_ai_individual_profile_gate'
);

-- EXECUTE em profile_gate (crítico)
SELECT grantee, privilege_type
FROM information_schema.role_routine_grants
WHERE routine_name = '_student_ai_individual_profile_gate';
```

### 14.3 Ordem de aplicação (se ausente)

1. **030** → validar tabela + `get_ai_credential_status`  
2. **031** → buckets + consume/release  
3. **050** → consent + assert (+ REPLACE rate helper)  
4. **Correção A25-P1-01** (migration **051** ou patch 031) — **recomendado antes de testes BYOK**  
5. Deploy Edge `ai-byok-credential`, `ai-proxy` (versão commit auditado)  
6. Secret AES no painel  

### 14.4 Testes funcionais pós-implantação (sem Gemini pago massivo)

- Aluno: opt-in RPC → upsert structural → assert true → proxy negado sem key / ok com mock  
- Staff: assert false  
- Opt-out → proxy 403 imediato; revoke credencial sem consent  
- Rate: 6º upsert/min negado **após** fix whitelist  
- Dois alunos A/B isolamento credencial  

### 14.5 Rollback

- Restaurar backup DB; remover/reverter Edge; **não** reutilizar chave AES comprometida.

### 14.6 Critérios de interrupção

- Falha apply 030/050; `authenticated` pode EXECUTE `_profile_gate`; BYOK upsert 429 `operation_not_allowed`; inflight ≥3 sem proxy.

### 14.7 Critérios de aprovação staging

- Todos P1 resolvidos ou mitigados; matriz §9 validada manualmente; logs sem `AIza`; E2E aluno feliz path.

---

## 15. Pendências Hosted

| Item | Fonte |
|------|-------|
| Tabelas 030/031 | IA-A.2.1 `table_exists: false` |
| RPCs BYOK/rate | IA-A.2.1 `function_exists: false` |
| Migration **050** | **Não verificado** (posterior à 2.1) |
| Edges + secret | Usuário: não listados no painel |

---

## 16. Recomendação final

A Fase **IA-A.2.4** **atende** ao intento de fechar bypass direto nas Edges **no código fonte**, com consentimento persistido e fail-closed razoável. **Não** é seguro declarar staging ou produção prontos:

1. **Corrigir** incompatibilidade **BYOK rate / whitelist 031** (**A25-P1-01**).  
2. **Corrigir** vazamento **inflight** nos cadastros BYOK (**A25-P1-02**).  
3. **Validar grants** de `_student_ai_individual_profile_gate` no Postgres real (**A25-P2-01**).  
4. Só então aplicar migrations e deploy em staging isolado.

**Fase sugerida:** **IA-A.2.6** — correções locais P1/P2 + testes de integração SQL (ou staging autorizado).

---

## Declarações de encerramento

- **Nenhuma operação** foi executada no Supabase Hosted nesta fase IA-A.2.5.  
- **Nenhum arquivo funcional** do projeto foi alterado — **apenas** este relatório em `docs/audits/FASE_IA_A25_AUDITORIA_SEGURANCA_READONLY.md`.  
- **Nenhuma** chamada real ao Gemini foi realizada.