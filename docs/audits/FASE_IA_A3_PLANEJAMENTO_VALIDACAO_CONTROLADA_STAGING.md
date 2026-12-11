# FASE IA-A.3 — Planejamento de validação controlada em staging

**Data:** 2025-12-08 (UTC-3)  
**Projeto:** FitCoach.IA  
**Modo:** READ-ONLY — único artefato criado nesta fase: este documento  
**Base:** Fases IA-A.1 … IA-A.2.9 (`FASE_IA_A29_AUDITORIA_INDEPENDENTE_POS_A28.md`)

---

## 1. Resumo executivo

Este documento **planeja** a validação controlada da arquitetura IA individual BYOK em staging. **Não executa** migrations, deploy, secrets, SQL remoto nem testes com Gemini real.

O código local está **alinhado** ao modelo aprovado (aluno + consentimento + BYOK + gates no backend + teardown pelo titular após **052**). A auditoria IA-A.2.9 classificou o repositório como **B — aprovado com ressalvas** para *planejamento* de staging.

**Resultado desta fase (planejamento):** **APROVADO COM RESSALVAS.**

**Prontidão para validação remota:** **PARCIALMENTE PREPARADO** — inventário local completo, consultas READ-ONLY preparadas, plano de testes definido; **ambiente staging não identificado no repositório** e **estado Hosted não verificado nesta execução** (última evidência histórica A2.1: tabelas/RPC 030/031 ausentes).

**Bloqueio operacional:** qualquer **execução** de testes em staging permanece **BLOQUEADA** até identificação inequívoca do projeto Supabase de staging + confirmação humana do estado das migrations 030–052 + deploy das Edges + secret de criptografia (sem expor valor).

---

## 2. Etapa A — Ambiente de staging

| Item | Evidência encontrada | Ambiente identificado | Situação |
|------|----------------------|------------------------|----------|
| Projeto Supabase | `env.example` L16–17: placeholders `https://seu-projeto.supabase.co`, `sua_chave_anon_key_aqui` | **Não identificado** | CONFIRMADO NO REPOSITÓRIO (template) |
| Histórico Hosted | `FASE_IA_A21_AUDITORIA_HOSTED_BYOK_OPTIN.md` — projeto usado em 2025-12-07; **030/031 ausentes** naquele snapshot | Projeto citado na A2.1 (não repetido aqui) | EVIDÊNCIA HISTÓRICA — pode estar desatualizada |
| `supabase/config.toml` | Ausente no repositório | — | NÃO VERIFICADO (CLI local não configurado no repo) |
| Frontend | Vite; vars `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` (`env.example` L14–17) | Depende do `.env.local` / Vercel | NÃO VERIFICADO (sem `.env.local` no repo) |
| Edge Functions | Código em `supabase/functions/ai-proxy/`, `ai-byok-credential/`; invocação via `supabase.functions.invoke` (`aiGatewayService.ts` L73; `byokCredentialService.ts`) | URL = `{VITE_SUPABASE_URL}/functions/v1/...` | CONFIRMADO NO REPOSITÓRIO |
| Secrets Edge | Documentados em `env.example` L90–92: `AI_CREDENTIALS_ENCRYPTION_KEY` (painel Supabase) | Staging vs prod: **sem variável dedicada no repo** | NÃO VERIFICADO |
| Separação staging/produção | Sem arquivo `staging`/`production` de projeto; Vercel doc genérico (`env.example` L63–75) | **Risco de confusão** se mesma URL em `.env.local` e prod | EVIDÊNCIA INSUFICIENTE |

**Conclusão Etapa A:** **Staging não identificado com segurança a partir do repositório.** Planejamento de testes remotos deve **aguardar** o responsável informar (fora deste doc): ref do projeto staging, URL pública, e confirmação de que **não** é produção.

---

## 3. Etapa B — Inventário migrations (local) e verificação Hosted

Legenda de classificação Hosted: **CH** confirmado | **PH** parcial | **NF** não encontrado | **NV** não verificável nesta fase | **DV** divergente do local.

**Fonte Hosted:** nesta fase o Cursor **não** conectou ao Supabase. Reutilizar/estender consultas em `docs/sql/FASE_IA_A21_HOSTED_READONLY.sql` + blocos abaixo (execução **manual** pelo responsável). **Não** usar `supabase_migrations.schema_migrations` como prova.

### 3.1 Migration 030 — `030_user_ai_credentials_byok.sql`

| Aspecto | Detalhe |
|---------|---------|
| Objetivo | Tabela `user_ai_credentials` (BYOK criptografado), RPC `get_ai_credential_status` |
| Tabelas | `user_ai_credentials` |
| RPCs | `get_ai_credential_status()` |
| Grants | Tabela: só `service_role`; RPC: `authenticated`, `service_role` |
| Dependências | `auth.users` |
| Edge | `ai-byok-credential`, `ai-proxy` (`getActiveCredential`) |
| Idempotência | `CREATE IF NOT EXISTS`, `CREATE OR REPLACE` RPC |
| **Hosted (A2.1)** | Tabela `user_ai_credentials`: **NF** (2025-12-07) | **NV** hoje |

### 3.2 Migration 031 — `031_ai_proxy_rate_limiting.sql`

| Aspecto | Detalhe |
|---------|---------|
| Objetivo | `ai_proxy_rate_buckets`, `ai_proxy_inflight`, `ai_proxy_rate_limit_consume/release` |
| RPCs | `consume`, `release`, `_ai_proxy_rate_limit_for_operation` |
| Grants | Tabelas: `service_role`; RPC consume/release: **apenas `service_role`** |
| Dependências | `auth.users`, lógica BYOK |
| Edge | `ai-proxy`, `ai-byok-credential` (rate) |
| **Hosted (A2.1)** | Tabelas + funções: **NF** | **NV** hoje |

### 3.3 Migration 050 — `050_student_ai_individual_consent.sql`

| Aspecto | Detalhe |
|---------|---------|
| Objetivo | Consentimento persistente, eventos, gates, `assert_student_ai_individual_access` |
| Tabelas | `student_ai_individual_consent`, `student_ai_individual_consent_events` |
| RPCs | `get/set_student_ai_individual_consent`, `assert_student_ai_individual_access`, `_student_ai_individual_profile_gate` |
| Grants | Tabelas: sem acesso direto cliente; RPCs consent/gate: `authenticated` |
| Dependências | **030**, `platform_admin_roles` (**017**) |
| Nota | Estende `_ai_proxy_rate_limit_for_operation` com `byok_*` (L286–301) **sem** corrigir `consume` — exige **051** |
| **Hosted** | **NV** (sem consulta nesta fase; A2.1 não cobria 050) |

### 3.4 Migration 051 — `051_ia_a26_byok_rate_profile_gate_fix.sql`

| Aspecto | Detalhe |
|---------|---------|
| Objetivo | BYOK no `consume` sem inflight; `assert_student_ai_individual_profile_only`; REVOKE gate interno; `users.role=developer` |
| Funções | Substitui profile gate, `consume`, `_ai_proxy_rate_limit_for_operation` |
| Dependências | **031**, **050** |
| **Hosted** | **NV** |

### 3.5 Migration 052 — `052_ia_a28_owner_teardown_consent_optout.sql`

| Aspecto | Detalhe |
|---------|---------|
| Objetivo | Opt-out consent **sem** gate aluno; opt-in mantém gate |
| Funções | `set_student_ai_individual_consent` (CREATE OR REPLACE) |
| Grants | Herda de **050** (052 não repete REVOKE/GRANT) |
| Dependências | **051** (gate atualizado) |
| **Hosted** | **NV** |

### 3.6 Ordem de aplicação proposta

`030 → 031 → 050 → 051 → 052` (índice billing 43–45 em `MIGRATIONS_BILLING_ORDER.md`).

### 3.7 Consultas READ-ONLY adicionais (SQL Editor — copiar um bloco por vez)

```sql
-- Consentimento 050 — tabelas
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'student_ai_individual_consent',
    'student_ai_individual_consent_events'
  )
ORDER BY table_name;

-- RPCs consent / autorização (050–052)
WITH expected(proname) AS (
  VALUES
    ('get_student_ai_individual_consent_status'),
    ('set_student_ai_individual_consent'),
    ('assert_student_ai_individual_access'),
    ('assert_student_ai_individual_profile_only'),
    ('_student_ai_individual_profile_gate')
)
SELECT e.proname,
       (p.oid IS NOT NULL) AS exists,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer
FROM expected e
LEFT JOIN pg_proc p ON p.pronamespace = 'public'::regnamespace AND p.proname = e.proname
ORDER BY e.proname, args NULLS FIRST;

-- EXECUTE para set_student_ai_individual_consent (deve incluir authenticated, não anon)
SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'set_student_ai_individual_consent'
ORDER BY grantee;

-- Corpo contém opt-out sem gate? (heurística — comparar com 052)
SELECT LEFT(pg_get_functiondef(p.oid), 400) AS head_preview
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.proname = 'set_student_ai_individual_consent'
LIMIT 1;
-- Responsável: confirmar manualmente se ramo opt-out NÃO chama _student_ai_individual_profile_gate
```

**Não** executar DDL. **Não** SELECT em `key_ciphertext` / `key_iv`.

---

## 4. Etapa C — Edge Functions (repositório vs Hosted)

| Verificação | ai-proxy | ai-byok-credential |
|-------------|----------|-------------------|
| Existe no repositório | Sim (`index.ts`) | Sim (`index.ts`) |
| Existe no Hosted | **NV** | **NV** |
| Versão remota | **NV** | **NV** |
| JWT validado | `requireAuthenticatedUser` | Idem |
| Identidade | `user.id` JWT | Idem; `void body.userId` L61 |
| Gate perfil/consent/BYOK | `assertStudentAiIndividualAccess(requireByok: true)` L88 | upsert: access; validate/status: profile_only; **revoke: sem gate** L83–85 |
| Rate limit | `consume` + `finally` `release` | `byok_upsert` / `byok_validate` |
| Logs | JSON sem apiKey (padrão local) | Erros sanitizados |

### Regras ai-proxy (código local)

1. Auth → 2. RPC access (perfil + consent + BYOK) → 3. rate/inflight → 4. `getActiveCredential(user.id)` → 5. Gemini REST. **Sem** apiKey no body. **Sem** débito B2B no gateway (confirmado no repositório; **NV** no Hosted).

### Regras ai-byok-credential (ações)

| Ação | Elegibilidade | Consent | Notas |
|------|---------------|---------|-------|
| upsert | Sim | Sim (`requireByok: false`) | Rate `byok_upsert` |
| validate | Sim (profile) | Não | Estrutural; rate `byok_validate` |
| status | Sim (profile) | Não | Ex-aluno: preferir RPC `get_ai_credential_status` no cliente |
| revoke | **Não** | **Não** | Titular JWT apenas |

**Achado planejamento A3-INFO-01:** Cliente HTTP autenticado pode invocar `ai-proxy` **sem** passar pelo app (`invokeAiWithPolicy`); mitigação é **gate na Edge** — depende de deploy atualizado (**NV** Hosted).

---

## 5. Etapa D — Secret `AI_CREDENTIALS_ENCRYPTION_KEY`

| Pergunta | Resposta |
|----------|----------|
| Referência no código | `byok_crypto.ts`; mensagem em `ai-byok-credential` L145 |
| Documentação | `env.example` L90–92 (configurar no **Dashboard** Supabase Secrets) |
| Valor no repo | **Ausente** (correto) |
| Configurado em staging | **NV** — checklist humano: Edge → Secrets → chave **presente** (sim/não, sem copiar) |
| Risco rotação | Credenciais criptografadas com chave A não descriptografam com chave B — documentar backup offline antes de rotate |
| Teste descriptografia real | **Proibido** nesta fase |

**Classificação:** **PENDENTE DE CONFIRMAÇÃO** (INFO/P2 até confirmar presença no projeto staging).

---

## 6. Etapa E — Reavaliação achados IA-A.2.9 (sem alterar código)

### E.1 P2 — Concorrência rate limit (A27-P2-02)

- **Repositório:** `ai_proxy_rate_limit_consume` usa `INSERT … ON CONFLICT DO UPDATE` (**051** L173–179); ramo Gemini usa `FOR UPDATE` em inflight (**051** L202–206).
- **Gap:** overshoot sob concorrência alta **não** comprovado; testes locais **estáticos/mocks** (`studentAiA26Regression.test.ts`).
- **Plano staging (isolado):** script com N workers **simulando** RPC via service_role + usuários de teste descartáveis; métricas de contagem/minuto; **sem** Gemini.

### E.2 P2 — Status RPC vs Edge (A29-P2-01)

| Perfil | `get_ai_credential_status` (RPC) | Edge `status` |
|--------|-----------------------------------|---------------|
| Aluno elegível | OK (`auth.uid()`) | OK com profile gate |
| Ex-aluno | OK (sem gate perfil) | **403** profile gate |
| Mitigação cliente | `byokCredentialService` tenta RPC primeiro L26–28 | Fallback Edge pode falhar |

**Regra:** `knowledge: unknown` não libera IA (`studentAiConsentService` L30–32; UI bloqueia cadastro).

### E.3 P2 — Gemini em voo durante opt-out (A29-P2-02)

- Gate avaliado **no início** de `ai-proxy` (`assert_student_ai_individual_access`).
- Opt-out via RPC **bloqueia novas** requisições; **não há** cancelamento da chamada Gemini já iniciada (**inferência** a partir do fluxo `ai-proxy` L88–204).
- **Garantia honesta para staging:** “após opt-out, a próxima chamada falha”; **não** prometer abort da requisição em andamento.

### E.4 P3 — Eventos `opt_out` duplicados (052 L66–67)

- Estado idempotente (`opted_in=false`); histórico **append-only** pode ter múltiplos `opt_out` — aceitável para auditoria; documentar em relatório de testes.

### E.5 P3 — UI revogação parcial

- `handleRevoke`: sucesso parcial com warning se `credentialError` (`AiCredentialsPage` L182–185); não zera `configured` se revoke falhou (L173–177).

### E.6 P3 — Legado autorização

| Caminho | Risco bypass BYOK migrado |
|---------|---------------------------|
| `invokeAiWithPolicy` → `ai-proxy` | Autoridade RPC — **caminho principal** |
| `invokeAiProxy` direto | Só `aiGatewayService` + policy — grep confirma |
| `aiAccessService`, trial UI | Presente (`App.tsx`, paywalls) — **UI/comercial**, não substitui gate Edge se deploy 050+ |
| `novoAiAccessService` / `academiaLimits` | **Não** em `invokeAiWithPolicy` |
| `studentAiOptInSession` | **Não** usado em `invokeAiWithPolicy` (autoridade Postgres) |
| `iaController` / IA local (Ollama) | Caminho **paralelo** (assistantService) — **fora** BYOK Gemini; mapear em testes de escopo |
| `VITE_GEMINI_API_KEY` | Neutralizado no build (`vite.config.ts` — A29) |

---

## 7. Etapa F — Matriz de autorização (código local)

| Perfil | Usar IA produção | Configurar BYOK | Revogar própria credencial / opt-out |
|--------|-----------------:|----------------:|-------------------------------------:|
| Aluno elegível + consent + BYOK | Sim | Sim | Sim |
| Aluno sem consent | Não | Após opt-in | Sim |
| Ex-aluno | Não | Não | Sim (052 + Edge revoke) |
| `access_blocked` | Não | Não | Sim (052 opt-out) |
| Personal / professor / recepção / admin academia | Não | Não | Sim*** |
| Super Admin / Developer | Não | Não | Sim*** |
| Não autenticado | Não | Não | Não |

\*\*\* Revogar não autoriza **uso** de IA.

**Perfis compostos:** `_student_ai_individual_profile_gate` (**051** L58–67) bloqueia staff antes de conceder `student`.

**Divergência documentada:** Edge `status`/`validate` exigem aluno; teardown consulta via RPC direta — ver §E.2.

---

## 8. Etapa G — Plano de testes controlados (futuro staging)

**Pré-requisitos:** projeto staging identificado; migrations 030–052 aplicadas; Edges deployadas; secret presente; usuários de teste descartáveis; **chave Gemini de teste** só em fase posterior autorizada (ou mock do Gemini na borda — fora do escopo atual).

### Grupo 1 — Autenticação e perfil

| ID | Cenário | Esperado |
|----|---------|----------|
| T1.1 | JWT válido aluno | Gates passam quando consent+BYOK |
| T1.2 | JWT inválido / ausente | 401 |
| T1.3 | Trainer / admin / dev / platform | Uso negado; opt-out/revoke próprio permitido |

### Grupo 2 — Consentimento

| ID | Cenário | Esperado |
|----|---------|----------|
| T2.1 | Sem consent → proxy | Negado |
| T2.2 | Opt-in sem elegibilidade | RPC `success: false` |
| T2.3 | Opt-out ex-aluno | `success: true`, opted_in false |
| T2.4 | RPC consent falha → UI | `knowledge: unknown`, sem cadastro chave |

### Grupo 3 — BYOK

| ID | Cenário | Esperado |
|----|---------|----------|
| T3.1 | Upsert sem consent | Negado |
| T3.2 | Revoke repetido | Idempotente (`revoked: false` OK) |
| T3.3 | Consent revogado, credencial ativa | Retry `revokeByokCredentialOnly` |
| T3.4 | Chave malformada | 400 estrutural |

### Grupo 4 — Proxy

| ID | Cenário | Esperado |
|----|---------|----------|
| T4.1 | Body sem apiKey; BYOK no servidor | OK (mock/stub Gemini em fase dedicada) |
| T4.2 | userId no body ignorado | Sem efeito no titular |
| T4.3 | Verificar ausência débito `companies` / `academy_consume` | Logs/SQL read-only pós-chamada |

### Grupo 5 — Concorrência (staging isolado)

| ID | Cenário | Esperado |
|----|---------|----------|
| T5.1 | 2× opt-out paralelo | opted_in false; sem reativar |
| T5.2 | Opt-out durante proxy em voo | Nova chamada negada; voo **pode** completar |
| T5.3 | Rate BYOK próximo do limite | 429; sem inflight stuck |

### Grupo 6 — Segurança

| ID | Cenário | Esperado |
|----|---------|----------|
| T6.1 | Respostas HTTP | Sem ciphertext/IV/chave |
| T6.2 | Bundle frontend | Sem `VITE_GEMINI_API_KEY` efetiva |
| T6.3 | RLS tabelas BYOK | Cliente sem SELECT em `user_ai_credentials` |

**Não executar** estes testes nesta fase IA-A.3.

---

## 9. Etapa H — Critérios para autorizar futura validação

| # | Pré-requisito | Estado atual |
|---|---------------|--------------|
| 1 | Staging identificado sem ambiguidade | **Pendente** |
| 2 | Separação de produção comprovada | **Pendente** |
| 3 | Estado migrations documentado | Plano + SQL prontos; **Hosted NV** |
| 4 | Tabelas/RPCs confirmadas | **NV** |
| 5 | RLS/grants verificados | **NV** |
| 6 | Edges identificadas e compatíveis | Repo sim; **Hosted NV** |
| 7 | Secret presente (sem expor valor) | **Pendente** |
| 8 | Sem divergência crítica local/Hosted | **NV** |
| 9 | Fluxo revogação validado em ambiente real | **NV** |
| 10 | Não elegíveis bloqueados para uso | Repo sim; **Hosted NV** |
| 11 | Plano sem cobrança Gemini obrigatória | Sim (mock/fase posterior) |
| 12 | Rollback documentado | §10 |
| 13 | Usuários de teste controlados | **Pendente** |
| 14 | Sem risco a dados reais | Exigir projeto staging dedicado |

**Classificação validação remota:** **BLOQUEADA** até itens 1, 4–7 e 13.

---

## 10. Etapa I — Rollback e contenção (documental)

1. **Parar novas chamadas IA:** opt-out em massa usuários de teste; opcional desabilitar invoke no frontend (deploy Vercel) — **não** apagar tabelas.
2. **Treinos convencionais:** independentes de `student_ai_individual_consent` — sem DDL de rollback nas migrations billing core.
3. **Falha autorização:** Edges fail-closed (503/403) — app continua login/treinos.
4. **Usuário de teste:** `set_student_ai_individual_consent(false)` + Edge `revoke`.
5. **Chamadas em andamento:** identificar por logs `ai_proxy_ok` (sem segredo); aceitar janela residual pós opt-out.
6. **Evidências:** exportar resultados SQL read-only + headers HTTP; **não** exportar ciphertext.
7. **Rollback técnico migrations:** restaurar snapshot DB staging **anterior** a 030; **não** recomendado em prod sem janela de manutenção.

---

## 11. Comparação código local vs Hosted

| Componente | Local | Hosted (esta fase) |
|------------|-------|---------------------|
| 030–052 | Presentes | **NV** (A2.1: 030/031 NF em 2025-12-07) |
| Gates consent/BYOK | 050–052 + Edges | **NV** |
| Teardown titular | 052 + revoke Edge | **NV** |
| Secret cripto | Documentado | **NV** |

**Não misturar:** evidência de arquivo local ≠ evidência de ambiente remoto.

---

## 12. Achados classificados (planejamento)

| ID | Achado | Sev. | Status | Tipo evidência |
|----|--------|------|--------|----------------|
| A3-P1-01 | Ambiente staging não identificado no repositório | P1 | Aberto | CONFIRMADO REPO |
| A3-P1-02 | Estado Hosted 030–052 não verificado nesta execução | P1 | Aberto | NV |
| A3-P2-01 | Invocação direta HTTP `ai-proxy` contorna app (mitigada por gate Edge se deploy OK) | P2 | Risco residual | REPO |
| A3-P2-02 | Concorrência rate limit não validada em Postgres real | P2 | Pendente | A29 |
| A3-P2-03 | Proxy em voo após opt-out sem cancelamento | P2 | Documentado | Inferência |
| A3-P2-04 | Divergência status Edge vs RPC para ex-aluno | P2 | Parcial mitigação RPC-first | REPO |
| A3-P3-01 | Eventos opt_out duplicados no histórico | P3 | Aceito | REPO |
| A3-P3-02 | Legado `aiAccessService` / trial UI coexistindo | P3 | Mapeado | REPO |
| A3-P3-03 | Caminho IA local (Ollama) paralelo ao BYOK | P3 | Escopo testes | REPO |
| A3-INFO-01 | Relatório IA-A.2.3 ausente no repo | INFO | — | REPO |

**P0:** nenhum identificado no planejamento.

---

## 13. Riscos e dependências

- Aplicar migrations na ordem errada ou parcial (050 sem 051) → BYOK/rate/teardown quebrados.
- Deploy Edge desatualizada → comportamento A2.1 (sem gates server).
- Secret ausente ou rotacionado sem plano → credenciais irrecuperáveis.
- Confundir projeto Supabase produção com staging.
- Testes com Gemini real → custo; reservar fase autorizada.

---

## 14. Pendências — intervenção humana

1. Nomear/ref do **projeto Supabase staging** e URL (fora do git).
2. Executar blocos READ-ONLY (A2.1 + §3.7) e anexar resultados a futura fase de execução.
3. Confirmar **Secrets** Edge no staging (sim/não).
4. Confirmar deploy das funções `ai-proxy` e `ai-byok-credential` (versão/data).
5. Criar usuários de teste (aluno, ex-aluno, trainer, admin).
6. Autorizar explicitamente **IA-A.3-exec** (ou equivalente) para apply migrations + deploy + testes sem Gemini.

---

## 15. Documentos consultados

| Documento | Situação |
|-----------|----------|
| `FASE_IA_A21_AUDITORIA_HOSTED_BYOK_OPTIN.md` | Existente |
| IA-A.2.3 | **Ausente** |
| `FASE_IA_A24` … `FASE_IA_A29` | Existentes |
| `MIGRATIONS_BILLING_ORDER.md` | Existente |
| `docs/sql/FASE_IA_A21_HOSTED_READONLY.sql` | Existente |

---

## 16. Verificação final desta fase

| Afirmação | OK |
|-----------|-----|
| Nenhum arquivo funcional modificado | Sim |
| Nenhuma migration aplicada | Sim |
| Nenhum deploy / secret alterado | Sim |
| Nenhuma chamada Gemini real | Sim |
| Nenhum dado de usuário modificado | Sim |
| Nenhum commit/push | Sim |
| Somente este relatório criado | Sim |

---

## 17. Próxima etapa recomendada (não executar)

**IA-A.3.1 / Fase de execução em staging** (requer autorização explícita separada):

1. Identificar projeto staging + backup.
2. Aplicar `030 → 052` em staging isolado.
3. Configurar `AI_CREDENTIALS_ENCRYPTION_KEY` (valor gerado offline, não commitado).
4. Deploy Edges alinhadas ao commit do repositório.
5. Executar plano de testes §8 **sem** Gemini real na primeira rodada.
6. Reauditoria READ-ONLY pós-apply com resultados SQL anexados.

---

*Fase IA-A.3 encerrada. Planejamento entregue; validação remota permanece bloqueada até pré-requisitos §9.*