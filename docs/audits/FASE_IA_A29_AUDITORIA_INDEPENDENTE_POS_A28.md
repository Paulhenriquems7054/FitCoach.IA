# FASE IA-A.2.9 — Auditoria independente READ-ONLY pós-A2.8

**Data:** 2025-12-08 (UTC-3)  
**Repositório:** `D:\FitCoach.IA-main`  
**Base:** IA-A.2.7, IA-A.2.8  
**Tipo:** READ-ONLY — único artefato criado: este relatório

---

## 1. Resumo executivo

A correção **IA-A.2.8** (migration **052** + Edge `revoke` sem gate de aluno + UI/serviço de teardown) **endereça de forma coerente no código local** o bloqueador **A27-P1-01**, desde que **052**, **051** e a Edge atualizada sejam aplicadas no ambiente de destino.

Não há **P0** nem **P1 aberto no repositório** para revogação pelo titular após perda de elegibilidade. Permanecem pendências **P2/P3** (concorrência de rate limit, corrida opt-out vs `ai-proxy` em voo, status BYOK via Edge vs RPC, testes predominantemente estáticos/mocks, **Hosted não verificado**).

**Veredito:** **B — APROVADO COM RESSALVAS** para planejamento de staging (somente base de código local). **Não** autoriza deploy, SQL Hosted ou declaração de produção pronta.

| Severidade | Novos / reavaliados (esta auditoria) |
|------------|--------------------------------------|
| P0 | 0 |
| P1 | 0 (local; ver Hosted abaixo) |
| P2 | 4 |
| P3 | 5 |

---

## 2. Escopo e limitações

| Autorizado / executado | Proibido / não executado |
|------------------------|---------------------------|
| Leitura integral de migrations, Edges, serviços, testes | Alteração de código |
| `npm test` (focal + completo), `npm run build` | SQL / DDL / DML Hosted |
| Confronto com relatórios em `docs/audits/` | Deploy, secrets, Gemini real, Docker |
| | Git (CLI indisponível no PATH) |

**Legenda de evidência:** **[C]** código; **[T]** teste executado; **[I]** inferência; **[N]** não verificável (Hosted/Postgres).

---

## 3. Estado inicial do repositório

| Item | Evidência | Situação |
|------|-----------|----------|
| Git branch / commit / working tree | `git` não reconhecido no shell | **[N]** |
| Repositório legível | Inspeção de arquivos OK | Acessível |

---

## 4. Documentos consultados

| Documento | Situação |
|-----------|----------|
| `FASE_IA_A21_AUDITORIA_HOSTED_BYOK_OPTIN.md` | Existente |
| Relatório IA-A.2.3 | **Ausente** no repositório |
| `FASE_IA_A24_HARDENING_IMPLEMENTACAO_LOCAL.md` | Existente |
| `FASE_IA_A25_AUDITORIA_SEGURANCA_READONLY.md` | Existente |
| `FASE_IA_A26_CORRECOES_LOCAIS.md` | Existente |
| `FASE_IA_A27_AUDITORIA_INDEPENDENTE_REGRESSAO.md` | Existente |
| `FASE_IA_A28_CORRECOES_REVOGACAO_TITULAR.md` | Existente |
| `MIGRATIONS_BILLING_ORDER.md` | Existente (entrada **052** índice **45**) |

Conclusões dos relatórios anteriores foram **revalidadas contra o código atual**, não aceitas como verdade sem evidência.

---

## 5. Inventário (Fase A)

| Item | Caminho | Situação |
|------|---------|----------|
| Migration 030 | `supabase/migrations/030_user_ai_credentials_byok.sql` | Existente **[C]** |
| Migration 031 | `supabase/migrations/031_ai_proxy_rate_limiting.sql` | Existente **[C]** |
| Migration 050 | `supabase/migrations/050_student_ai_individual_consent.sql` | Existente **[C]** |
| Migration 051 | `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql` | Existente **[C]** |
| Migration 052 | `supabase/migrations/052_ia_a28_owner_teardown_consent_optout.sql` | Existente **[C]** |
| Edge ai-proxy | `supabase/functions/ai-proxy/index.ts` | Existente **[C]** |
| Edge ai-byok-credential | `supabase/functions/ai-byok-credential/index.ts` | Existente **[C]** |
| Relatório IA-A.2.8 | `docs/audits/FASE_IA_A28_CORRECOES_REVOGACAO_TITULAR.md` | Existente **[C]** |

Ordem lógica documentada: **`030 → 031 → 050 → 051 → 052`**.

Prefixo de arquivo (`052`) vs índice billing (**45**): convenção já documentada; sem conflito de ordem lexicográfica.

**Estado Hosted:** **[N]** — existência de arquivo **não** implica aplicação.

---

## 6. Reavaliação A27-P1-01 (Fase B)

### Cenário (ex-aluno / staff / `access_blocked`)

| Etapa | Implementação atual | Evidência |
|-------|----------------------|-----------|
| Opt-out próprio | `set_student_ai_individual_consent(false)` **sem** `_student_ai_individual_profile_gate` | `052` L27–56 vs L58–69 |
| Revoke BYOK | Edge `revoke` → `revokeUserCredential(supabase, user.id)` sem profile gate | `ai-byok-credential` L83–85 |
| Consulta mínima | `get_student_ai_individual_consent_status` + `get_ai_credential_status` usam `auth.uid()`; sem gate de aluno | `050` L120–140; `030` L45–69 |
| UI teardown | `AiCredentialsPage` L213–267 — perfil não elegível com card de encerramento | **[C]** |
| Repetir revoke | `revokeUserCredential` idempotente (`revoked: false` se já revogado) | `byok_credentials.ts` L114–125 |
| Upsert pós-perda | `assertStudentAiIndividualAccess` + profile gate no opt-in path | Edge L89–91; RPC uso inalterado |
| `ai-proxy` pós-perda | `assertStudentAiIndividualAccess` → profile + consent + BYOK | `ai-proxy` L88–103 |

| Ação após perda de elegibilidade | Bloqueado? |
|-----------------------------------|------------|
| Novo opt-in | Sim (gate só em `p_opted_in true`, `052` L27–33) |
| Upsert chave | Sim (Edge L89–91) |
| `ai-proxy` | Sim **[C]** |
| Opt-out | **Não** (052) |
| Revoke própria credencial | **Não** (Edge L83–85) |

**Classificação A27-P1-01:** **Corrigido no repositório local.** **[C]**

**Ressalva Hosted:** se o banco remoto ainda tiver apenas **050** (opt-out com gate) ou Edge antiga (revoke com profile), o P1 **permanece em produção** até aplicar **052** + redeploy — **[N]**, não inferido como corrigido remotamente.

---

## 7. Auditoria migration 052 (Fase C)

### 7.1 Opt-in (L27–56)

| Verificação | OK? | Ref. |
|-------------|-----|------|
| Autenticado (`auth.uid()` NULL → `UNAUTHENTICATED`) | Sim | L23–25 |
| Elegibilidade via `_student_ai_individual_profile_gate` | Sim | L28–33 |
| Sem `user_id` do cliente | Sim — só `uid := auth.uid()` | L18 |
| Termos obrigatórios | Sim | L36–38 |
| Evento `opt_in` | Sim | L52–53 |

### 7.2 Opt-out (L58–69)

| Verificação | OK? | Ref. |
|-------------|-----|------|
| Sem gate de aluno | Sim | ramo após `IF p_opted_in IS TRUE` |
| Só `auth.uid()` | Sim | L18, L59–64 |
| Funciona com `access_blocked` / ex-staff | Sim **[I]** — nenhum gate no ramo false |
| Histórico append-only | Sim — novo `INSERT` em `events` | L66–67 |
| Idempotência de estado | Sim — `opted_in = false` repetível | L61–64 |
| Idempotência de eventos | Parcial — cada opt-out insere novo `opt_out` | **A29-P3-01** |

### 7.3 Segurança SQL

| Item | Situação |
|------|----------|
| `SECURITY DEFINER` + `search_path` | L14–15 |
| GRANT/REVOKE na 052 | **Não repetidos** — herdados de **050** L216–218 (assinatura idêntica) **[C]** |
| Função interna `_student_ai_individual_profile_gate` | REVOKE `anon`/`authenticated` em **051** L74–77 |

### 7.4 Compatibilidade

- Assinatura `set_student_ai_individual_consent(BOOLEAN, TEXT)` preservada — **[C]**
- `assert_student_ai_individual_access` / `ai-proxy` não alterados na 052 — **[C]**
- Depende de **050** (tabelas/gates) e **051** (gate atualizado) — **[C]**

---

## 8. Edge `ai-byok-credential` (Fase D)

| Operação | Gate | Titular |
|----------|------|---------|
| `upsert` | `assertStudentAiIndividualAccess` (consent, `requireByok: false`) | `user.id` L132 |
| `validate` | `assertStudentAiProfileOnly` | JWT |
| `status` | `assertStudentAiProfileOnly` + RPC | JWT |
| `revoke` | **Nenhum profile/consent** | `user.id` L84 |

- `body.userId` ignorado (`void body.userId`, L61) — **[C]**
- Respostas sem ciphertext/IV — revoke retorna `{ success, revoked }` — **[C]**
- Rate BYOK em upsert/validate — inalterado — **[C]**

**A29-P2-01 (P2):** `status` na Edge ainda exige aluno elegível (L71–75). Mitigação: `byokCredentialService.fetchByokCredentialStatus` chama primeiro `get_ai_credential_status` via RPC (sem gate de perfil) — `byokCredentialService.ts` L26–28. Ex-aluno **pode** ver status pelo cliente; falha da RPC cai no fallback Edge (pode falhar). **[C]**

---

## 9. `ai-proxy` (Fase E)

- JWT: `requireAuthenticatedUser` — **[C]**
- Autorização: `assertStudentAiIndividualAccess(..., requireByok: true)` — L88
- Rate + inflight: `consume` L135; `release` em `finally` se `rateSlotAcquired` — L281–284
- Sem débito B2B no gateway — inspeção prévia mantida — **[C]**
- `VITE_GEMINI_API_KEY` neutralizado no build (`vite.config.ts`) — **[C]**

### 9.1 Concorrência com opt-out (**A29-P2-02**, P2)

**[I]:** O gate de consentimento é avaliado **uma vez** no início da requisição. Opt-out simultâneo **bloqueia novas** chamadas via RPC, mas **não cancela** uma chamada Gemini já autorizada e em execução. Não há evidência de reativação de consentimento. Recomendação futura: documentar SLA / janela residual ou revisitar cancelamento (fora do escopo A2.8).

---

## 10. Revogação e titularidade (Fase F)

| Componente | Titularidade |
|------------|--------------|
| `revokeUserCredential` | `.eq('user_id', userId)` — service role usado só com `userId` do JWT na Edge |
| `get_ai_credential_status` | `WHERE c.user_id = auth.uid()` — `030` L63–64 |
| `get_student_ai_individual_consent_status` | `WHERE c.user_id = auth.uid()` — `050` L137 |
| Tabela `user_ai_credentials` | REVOKE direto a `authenticated`; acesso cliente só via RPC/Edge |

Terceiros **não** podem revogar credencial alheia pelo contrato atual da Edge — **[C]**. **[N]** grants Hosted não auditados.

**Consent-first:** `disableStudentAiIndividualFully` — opt-out RPC antes de `revokeByokCredential` — `studentAiConsentService.ts` L99–114. Falha no revoke não reverte opt-out — **[C]** **[T]**

---

## 11. Frontend (Fase G)

| Requisito | Evidência |
|-----------|-----------|
| `knowledge: 'unknown'` em falha RPC | `studentAiConsentService.ts` L30–36 |
| Não liberar IA/cadastro com unknown | `AiCredentialsPage` — save/confirm desabilitados; alertas L223–230, bloco aluno |
| Teardown ex-aluno | `AiCredentialsPage` L213–267 |
| Retry revoke só credencial | `revokeByokCredentialOnly` + botão L259–267 |
| `handleRevoke` não zera `configured` se `credentialError` | L173–177 (só limpa se sucesso completo ou `credentialRevoked`) |

**A29-P3-02 (P3):** Mensagem de sucesso de IA desativada aparece quando `consentRevoked` mesmo se credencial falhou — warning complementar L182–185 — comportamento aceitável se usuário lê o aviso.

---

## 12. Matriz de papéis (Fase H)

Gate SQL: `_student_ai_individual_profile_gate` — `051` L10–71.  
TS espelho: `studentAiProfile.ts` + `invokeAiWithPolicy.ts` (developer + platform).

| Perfil | Ativar IA | Usar IA | Revogar própria chave / opt-out |
|--------|----------:|--------:|--------------------------------:|
| Aluno elegível | Sim* | Sim** | Sim |
| Ex-aluno | Não | Não | Sim*** |
| Personal / professor / admin academia | Não | Não | Sim*** |
| Super Admin / Developer (plataforma ou `users.role`) | Não | Não | Sim*** |
| `access_blocked=true` | Não | Não | Sim*** |
| Não autenticado | Não | Não | Não |

\* Opt-in + termos (052 L27–55).  
\*\* Consent + BYOK + `ai-proxy`.  
\*\*\* **052** opt-out + Edge revoke; RPCs de leitura por `auth.uid()`.

**Perfis compostos:** bloqueios staff/admin aplicados antes do ramo `student` — `051` L58–67. Aluno+trainer → bloqueado para uso — **[C]**.

---

## 13. Rate limit (Fase I)

- BYOK: ramo `v_byok` sem `ai_proxy_inflight` — `051` L169–194 — **[C]**
- Gemini: inflight + `__global__` + `release` — `051` L196+; `ai-proxy` finally — **[C]**
- **A27-P2-02:** concorrência / overshoot — **não validada em PostgreSQL real**; testes **estáticos** em `studentAiA26Regression.test.ts` — **Pendente**

---

## 14. Criptografia (Fase L)

- AES-256-GCM em `byok_crypto.ts` — **[C]**
- `AI_CREDENTIALS_ENCRYPTION_KEY` referenciada na Edge; **valor não inspecionado** (proibido) — **[N] config**
- Sem segredo no bundle (`VITE_GEMINI_API_KEY` vazio no build) — **[T]** build OK
- Ciphertext/IV não expostos nas RPCs de status — **[C]**

---

## 15. Testes (Fase K)

| Execução | Resultado |
|----------|-----------|
| Focal IA/BYOK (7 suítes) | **50 passed** **[T]** |
| `npm test` completo | **331 passed, 2 failed** **[T]** |
| `npm run build` | **PASS** **[T]** |
| Typecheck / lint | Não executados (sem script lint; `tsc` global não rodado) |

**Falhas pré-existentes (não regressão A2.8):**

1. `services/__tests__/promotionalRemoved.test.ts` — expectativa rota `/activation`
2. `components/ui/__tests__/Button.test.tsx` — classe `bg-white` vs design tokens

**Limitação testes A28:** parte **estática** (regex em SQL/Edge) — **[T]** com ressalva metodológica; **não** substitui prova em Postgres/HTTP.

| Classificação | Itens |
|---------------|-------|
| Passou | 50 focal + 331 geral |
| Falha pré-existente | 2 |
| Depende Postgres real | Rate limit concorrência, RPC 052 runtime |
| Depende Hosted | E2E JWT + migrations aplicadas |

---

## 16. Matriz consolidada de achados

| ID | Achado | Sev. | Evidência | Status | Recomendação |
|----|--------|------|-----------|--------|--------------|
| A27-P1-01 | Revogação após perda de elegibilidade | P1 | `052`, Edge L83–85, UI L213+ | **Corrigido (repo)** | Aplicar **052** + deploy Edge no Hosted |
| A27-P2-02 | Concorrência rate limit | P2 | SQL `051` | **Pendente validação** | Teste de carga Postgres |
| A27-P2-04 | Status BYOK Edge vs RPC | P2 | Edge L71–75; `byokCredentialService` L26–28 | **Parcial** | Opcional: alinhar `status` Edge com RPC ou documentar |
| A27-P3-02 | Consent unknown | P3 | `studentAiConsentService` | **Corrigido (repo)** | — |
| A29-P2-01 | Status Edge bloqueia ex-aluno (fallback) | P2 | Edge `status` | Aberto baixo | Usar RPC first (já feito) |
| A29-P2-02 | Corrida opt-out vs proxy em voo | P2 | `ai-proxy` fluxo | Risco residual | Documentar / fase futura |
| A29-P3-01 | Eventos `opt_out` duplicados em repetição | P3 | `052` L66–67 | Aceitável | Opcional dedup |
| A29-P3-03 | Testes A28 majoritariamente estáticos | P3 | `studentAiA28Teardown.test.ts` | Limitação | E2E staging |
| A29-P3-04 | Legado `aiAccessService` / trial UI | P3 | `App.tsx` imports | Dívida | Auditoria descontinuação |
| A29-P3-05 | Hosted migrations 030–052 | P3 | — | **Não verificado** | Readonly SQL A21 + apply staging |

---

## 17. Riscos residuais

1. **Hosted desatualizado** sem **051/052** → BYOK rate ou teardown quebrados — **[N]**
2. **Concorrência** rate limit e **proxy em voo** — **[I]**
3. **service_role** na Edge: modelo correto se JWT não for spoofável; revisar políticas Supabase no Hosted — **[N]**

---

## 18. Dependências para validação Hosted (futura)

1. Aplicar migrations **030 → 031 → 050 → 051 → 052** em staging.
2. Deploy `ai-proxy` e `ai-byok-credential` (revoke sem profile gate).
3. Secret `AI_CREDENTIALS_ENCRYPTION_KEY` configurado.
4. Teste manual: ex-aluno opt-out + revoke + negação `ai-proxy`.
5. Readonly grants (`FASE_IA_A21_HOSTED_READONLY.sql` ou equivalente).

---

## 19. Veredito final

### **B — APROVADO COM RESSALVAS**

Motivos:

- **A27-P1-01 encerrado no código local** com evidência em **052**, Edge e frontend.
- Controles de **uso** (gates, BYOK, proxy) **coerentes** com a matriz de produto.
- **P2/P3** e ausência de validação **PostgreSQL/Hosted** impedem classe **A** sem ressalvas.

**Não** é reprovação: não há P1 aberto no repositório inspecionado.

---

## 20. Próximas recomendações (sem implementar — IA-A.3 aguarda autorização)

1. Fase **staging controlada**: apply migrations + deploy Edges + roteiro E2E teardown.
2. Teste de integração Postgres para `ai_proxy_rate_limit_consume` sob concorrência.
3. Decisão produto sobre `status` na Edge para ex-alunos (alinhar ou manter RPC-first).
4. Reexecutar auditoria Hosted pós-apply (evolução de A21).

---

## 21. Confirmações de encerramento

| Afirmação | OK |
|-----------|-----|
| Nenhum arquivo funcional alterado nesta fase | Sim |
| Nenhum SQL Hosted | Sim |
| Nenhum deploy / secrets / Gemini real | Sim |
| Nenhum commit / push | Sim |
| IA-A.3 não iniciada | Sim |

---

*Auditoria IA-A.2.9 encerrada.*