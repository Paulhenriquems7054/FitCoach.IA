# FASE IA-A.2.7 — Auditoria independente de regressão e segurança BYOK

**Tipo:** Auditoria técnica independente (READ-ONLY)  
**Data de execução:** 2025-12-08 (fuso local do operador, UTC-3)  
**Projeto:** FitCoach.IA  
**Referências:** IA-A.2.5, IA-A.2.6, IA-A.2.4, `MIGRATIONS_BILLING_ORDER.md`

---

## A. Identificação

| Item | Valor |
|------|--------|
| Branch | Git não disponível no PATH do ambiente — **não verificado** |
| Escopo | Repositório local `D:\FitCoach.IA-main` |
| Alterações nesta fase | **Somente** este relatório (auditoria READ-ONLY) |
| Limitações | Sem Supabase Hosted/Local, sem Postgres real, sem deploy, sem secrets, sem Gemini real |

---

## B. Escopo e segurança operacional

| Controle | Status |
|----------|--------|
| READ-ONLY no código funcional | **Confirmado** — único arquivo criado: este relatório |
| SQL Hosted / DDL / DML | **Não executado** |
| Migrations aplicadas | **Não** |
| Deploy de Edge Functions | **Não** |
| Secrets lidos ou alterados | **Não** |
| Chamadas reais Gemini | **Não** |
| Commit / push | **Não** |

---

## C. Resumo executivo

A Fase IA-A.2.6 **corrigiu de forma consistente no código local** os achados técnicos **A25-P1-01** (rate BYOK), **A25-P1-02** (inflight) e **A25-P2-01/P2-02/P2-03** (grants, developer, separação status/uso), desde que a migration **051** seja aplicada após **031** e **050**.

Foi identificado **um bloqueador P1 novo (A27-P1-01)**: após perda de elegibilidade de aluno, o titular **não consegue** revogar consentimento nem credencial BYOK pelos caminhos implementados, embora o **uso** de IA já seja negado. Isso viola a regra de produto/segurança da própria fase de auditoria (uso ≠ autogestão da credencial).

**Contagem de achados novos (esta auditoria):**

| Severidade | Quantidade |
|------------|------------|
| P0 | 0 |
| P1 | 1 |
| P2 | 6 |
| P3 | 4 |

**Principais riscos:** retenção involuntária de credencial criptografada e consentimento ativo sem UI/RPC de saída; dependência de ordem **050+051** no Hosted; lacunas de teste em revogação pós-mudança de papel; concorrência de rate limit não comprovada em banco.

---

## D. Matriz de achados A25/A26

| Achado | Resultado | Evidência | Severidade residual |
|--------|-----------|-----------|---------------------|
| **A25-P1-01** Rate BYOK `operation_not_allowed` | **Corrigido** (local) | `051_ia_a26_byok_rate_profile_gate_fix.sql` L161–167, L169–194: whitelist `byok_*` | P3 se **051** não for aplicada no Hosted |
| **A25-P1-02** Inflight sem `release` no BYOK | **Corrigido** (local) | Mesmo arquivo: ramo `IF v_byok` retorna antes de `ai_proxy_inflight` (L196+) | P3 (validação só estática) |
| **A25-P2-01** REVOKE gate interno | **Corrigido** (local) | `051` L74–77 `REVOKE … FROM anon/authenticated` em `_student_ai_individual_profile_gate` | P2 se staging aplicar só **050** |
| **A25-P2-02** Developer sem `platform_admin_roles` | **Corrigido** (local) | `051` L50–52; `studentAiProfile.ts` L21; `invokeAiWithPolicy.ts` L88–92 | P3 |
| **A25-P2-03** Status exigia consent | **Corrigido** (local, com ressalva) | RPC `assert_student_ai_individual_profile_only` (`051` L82–102); Edge `status`/`validate` → `assertStudentAiProfileOnly` (`ai-byok-credential/index.ts` L71–80, L96–98) | **P1** interplay com A27-P1-01 em revoke/opt-out |

---

## E. Análise detalhada

### E.1 Migrations 030, 031, 050, 051

**Existência:** `030_user_ai_credentials_byok.sql`, `031_ai_proxy_rate_limiting.sql`, `050_student_ai_individual_consent.sql`, `051_ia_a26_byok_rate_profile_gate_fix.sql`.

**Ordem documentada:** `MIGRATIONS_BILLING_ORDER.md` posição **44** = arquivo `051`; ordem lexicográfica `030 → 031 → 050 → 051` é coerente com dependências (`auth.users`, tabelas 031, gates 050).

**Prefixo `051` vs posição `44`:** o projeto usa **número de arquivo** (`050`, `051`) para ordenação do Supabase CLI e **índice sequencial** na tabela de billing (44 entradas até 051). Não há conflito de timestamp com outro `051_*` no diretório.

**Dependências 051:**

| Objeto | Origem |
|--------|--------|
| `student_ai_individual_consent`, `_student_ai_individual_profile_gate` | **050** |
| `ai_proxy_rate_buckets`, `ai_proxy_inflight`, funções rate | **031** |
| `platform_admin_roles`, `users` | **017** / core |
| `user_ai_credentials` | **030** |

**Compatibilidade:**

- **050** estende `_ai_proxy_rate_limit_for_operation` com `byok_upsert` / `byok_validate` (L286–301) mas **não** altera `ai_proxy_rate_limit_consume`. Sem **051**, BYOK continua com `operation_not_allowed` (**031** L92–96). **051 é obrigatória** para fechar P1-01.
- **051** substitui `CREATE OR REPLACE` em `_student_ai_individual_profile_gate`, `assert_student_ai_individual_profile_only`, `_ai_proxy_rate_limit_for_operation`, `ai_proxy_rate_limit_consume` — assinaturas preservadas (`UUID`, `TEXT`); clientes Edges/services inalterados nos parâmetros RPC.

**Grants (conjunto completo):**

| Função | anon | authenticated | service_role | Nota |
|--------|------|---------------|--------------|------|
| `_student_ai_individual_profile_gate` | REVOKE (051) | REVOKE (051) | implícito owner | Interna |
| `assert_student_ai_individual_profile_only` | REVOKE | GRANT (051) | GRANT | Pública para JWT |
| `assert_student_ai_individual_access` | REVOKE | GRANT (050) | GRANT | Uso + consent |
| `get/set_student_ai_individual_consent*` | REVOKE | GRANT | GRANT / service | `set_*` exige perfil aluno |
| `ai_proxy_rate_limit_consume/release` | REVOKE | REVOKE | GRANT (031) | Só Edge `service_role` |
| `get_ai_credential_status` | REVOKE | GRANT (030) | GRANT | Sem gate de perfil |

Todas as funções auditadas usam `SECURITY DEFINER` e `search_path` fixo (`pg_catalog, public`) onde declarado.

**Achado A27-P2-01 (P2):** Se o Hosted tiver apenas **050** sem **051**, o sistema fica **parcialmente corrigido** (consent/gates) mas BYOK na Edge continua quebrado no rate — risco de regressão operacional.

---

### E.2 Rate limit BYOK e inflight

**Implementação (pós-051):**

1. `byok_upsert` / `byok_validate` permitidos explicitamente (`v_byok`, L161).
2. Operações desconhecidas no ramo não-BYOK → `operation_not_allowed` (L163–167).
3. Limites: 5/min e 15/min (`_ai_proxy_rate_limit_for_operation`, L121–122).
4. Buckets por `(user_id, operation, bucket_start)` — BYOK **não** incrementa `__global__`.
5. `p_user_id` vem da Edge via `user.id` do JWT (`ai-byok-credential` L103); cliente não chama `consume` (GRANT só `service_role`).
6. Erro RPC na Edge → 503 `rate_limit_unavailable` / `AI_AUTHORIZATION_UNAVAILABLE` (L114–115) — **fail-closed** para a operação.

**Inflight (crítico):** ramo BYOK termina em L193 sem tocar `ai_proxy_inflight`. Fluxo Gemini em `ai-proxy/index.ts`: `consume` (L135) → `rateSlotAcquired = true` (L146) → `finally` chama `release` (L281–284).

**Achado A27-P2-02 (P2):** Limites por minuto usam `INSERT … ON CONFLICT DO UPDATE` sem prova de serialização forte sob concorrência alta — possível overshoot transitório; **não validado em Postgres real**.

**Achado A27-P3-01 (P3):** Testes comprovam contrato por **leitura de arquivo SQL** (`studentAiA26Regression.test.ts`), não execução RPC.

---

### E.3 Revogação após perda de elegibilidade — **P1**

**Cenário:** usuário foi aluno, aderiu, cadastrou BYOK; depois `gym_role` / `tenant_role` deixa de ser `student` (ex.: promovido a `trainer`).

| Pergunta | Resposta | Evidência |
|----------|----------|-----------|
| Uso de IA negado? | **Sim** | `assert_student_ai_individual_access` chama `_student_ai_individual_profile_gate` (050 L241–246); `ai-proxy` L88 |
| Opt-out do consentimento? | **Não** (bloqueado) | `set_student_ai_individual_consent` aplica gate de perfil **antes** de opt-out (050 L170–176) |
| Revogar credencial (Edge)? | **Não** (bloqueado) | `ai-byok-credential` L83–87 `assertStudentAiProfileOnly` antes de `revokeUserCredential` |
| Credencial permanece ativa? | **Sim**, se não houver outro canal | `revokeUserCredential` só via Edge; escrita em `user_ai_credentials` só `service_role` |
| Fluxo alternativo seguro? | **Não identificado** no repo | Sem RPC `revoke_own_byok` sem gate de aluno |

**Reprodução lógica (código):**

1. Usuário autenticado com `opted_in = true` e credencial ativa.
2. Admin altera perfil para `gym_role = 'trainer'`.
3. `ai-proxy` → `STUDENT_PROFILE_REQUIRED`.
4. UI `disableStudentAiIndividualFully` → `optOutStudentAiIndividual` → RPC retorna `success: false`, `STUDENT_PROFILE_REQUIRED`.
5. `revokeByokCredential` → Edge 403 — credencial permanece (`get_ai_credential_status` ainda pode retornar `configured: true` via RPC 030 L45–69, **sem** gate de perfil).

**Achado A27-P1-01 (P1):** Autorização de **uso** e de **autogestão/remoção** foram acopladas ao mesmo gate de **elegibilidade de aluno**, impedindo revogação pós-mudança de papel.

- **Impacto:** credencial Gemini do usuário permanece armazenada (criptografada) sem mecanismo de remoção pelo titular; consentimento pode permanecer `opted_in`.
- **Exploração:** não é bypass de IA (uso bloqueado); é **falha de governança / direito de revogação** e superfície de dados residuais.
- **Correção recomendada (fase futura):** RPC/Edge dedicados `teardown_own_student_ai` com `auth.uid()` apenas, permitindo `opt_out` + `revoke` **sem** exigir papel `student`, mantendo negação de `upsert`/`ai-proxy`; teste obrigatório do cenário trainer pós-aluno.
- **Teste ausente:** checklist item 12 — **não coberto**.

O mesmo padrão afeta **`access_blocked = true`** (gate `ACCOUNT_ACCESS_BLOCKED`): titular bloqueado não pode opt-out/revogar pela mesma razão.

---

### E.4 SQL × TypeScript (matriz de perfis)

| Regra | SQL (`051` `_student_ai_individual_profile_gate`) | TS (`studentAiProfile.ts`) | Edge (`student_ai_gate.ts`) |
|-------|---------------------------------------------------|------------------------------|----------------------------|
| Platform dev/super admin | `platform_admin_roles` | `platformDeveloper` / `platformSuperAdmin` options | RPC SQL |
| `users.role = developer` | Sim (051) | Sim L21 | via RPC |
| Gym admin/trainer/receptionist | Sim | `BLOCKED_GYM_ROLES` | via RPC |
| Tenant admin_academy / personal* | Sim (`personal`, `personal_trainer`) | `personal`, `personal_trainer` | via RPC |
| Aluno `student` | OR tenant/gym student | Igual | via RPC |
| `access_blocked` | Sim | Sim | via RPC |
| Papéis compostos | Primeiro bloqueios, depois student | Mesma ordem lógica | Fail-closed RPC error → `AI_AUTHORIZATION_UNAVAILABLE` |

**Achado A27-P2-03 (P2):** Papéis SaaS em `users.role` além de `developer` (ex.: futuros `admin`) **não** são bloqueados no SQL 051 — só no TS se refletidos em `gym_role`/`tenant_role`. Depende do modelo real de `users.role`.

**Manipulação de `userId` no body:** `void body.userId` (Edge L61) — sem efeito; writes usam `user.id` / `auth.uid()`.

**invokeAiWithPolicy:** pré-checagem TS + RPC `assert_student_ai_individual_access` — backend é autoridade final.

---

### E.5 Edge BYOK × matriz aprovada

| Operação | Código | Perfil | Consent | BYOK no gate | Observação auditor |
|----------|--------|--------|---------|--------------|---------------------|
| `status` | L71–80 | `profile_only` | Não | Não | Alinhado A2.6; RPC direta `get_ai_credential_status` **sem** perfil (bypass Edge) |
| `validate` | L96–129 | `profile_only` | Não | Não | Estrutural apenas — OK |
| `upsert` | L93–95 | `individual_access` `requireByok: false` | **Sim** | Não no gate | OK |
| `revoke` | L83–89 | `profile_only` | Não | — | **Conflito** com regra “proprietário autenticado” pós A27-P1-01 |
| `ai-proxy` | `ai-proxy/index.ts` | `individual_access` full | Sim | Sim | OK + release inflight |

---

### E.6 Consentimento e histórico

- Estado: tabela `student_ai_individual_consent` (050); eventos append-only `student_ai_individual_consent_events`.
- `set_student_ai_individual_consent`: histórico em opt-in/out (L195–210).
- Terceiros: todas as RPCs usam `auth.uid()` — sem `userId` paramétrico.
- **sessionStorage:** `studentAiOptInSession.ts` existe; **não** usado em `invokeAiWithPolicy` / Edges; limpeza em `Header`, `useAutoLogout`, `LoginPage` (A2.6).
- **Achado A27-P3-02 (P3):** `fetchStudentAiConsentStatus` em erro RPC retorna `{ opted_in: false }` — fail-open de leitura na UI, não fail-closed.

---

### E.7 Segurança da credencial

| Controle | Status |
|----------|--------|
| Propriedade `user_id` + JWT | OK (`byok_credentials.ts`, Edge auth) |
| AES-GCM / IV 12 bytes | OK (`getActiveCredential` L42–47) |
| Ciphertext/IV não ao cliente | OK (`get_ai_credential_status` sem bytea) |
| Chave não no body `ai-proxy` | OK |
| `VITE_GEMINI_API_KEY` | `vite.config.ts` força string vazia no bundle |
| Fallback academia/outro aluno | Não encontrado no caminho BYOK migrado |
| Logs proxy | JSON sem segredo (`ai-proxy` L206–216) |

**Achado A27-P3-03 (P3):** `chatbot/package.json` ainda declara `@google/genai`; serviços auditados importam `invokeAiWithPolicy` — dependência legado / superfície de reintrodução manual.

---

### E.8 Integridade comercial (IA-A.2.9 checklist)

- IA individual / BYOK / sem cotas `companies` no `aiGatewayService` — **OK** (grep sem `academiaLimits` no gateway).
- Caminhos legados (`aiAccessService`, trial) ainda existem no repo — **não** removidos; risco de reativação em telas antigas **fora** do escopo BYOK endurecido — **P3 dívida**.

---

### E.9 Regressões A2.6 em outros fluxos

- Falhas Jest **`promotionalRemoved.test.ts`** e **`Button.test.tsx`** reproduzidas — expectativas desatualizadas (`App.tsx` rota `/activation`, classes Tailwind do `Button`). **Pré-existentes**; sem evidência de ligação com arquivos IA-A.2.6.
- `npm test` completo não reexecutado nesta auditoria além das suítes focal e das duas falhas acima.

---

## F. Testes

### Comandos executados

```text
npm test -- services/__tests__/studentAiA26Regression.test.ts \
  services/__tests__/studentAiHardening.test.ts \
  services/__tests__/studentAiPolicy.test.ts \
  services/__tests__/aiGatewayService.test.ts \
  services/__tests__/byokErrors.test.ts \
  services/__tests__/byokRedact.test.ts
→ 6 suites, 40 testes PASS

npm test -- services/__tests__/promotionalRemoved.test.ts \
  components/ui/__tests__/Button.test.tsx
→ 2 falhas (pré-existentes)
```

### Cobertura vs checklist (20 itens)

| # | Cenário | Coberto? |
|---|---------|----------|
| 1–6 | Perfis / compostos / anon / blocked | Parcial — matriz TS + SQL estático |
| 7–11 | Consent/BYOK/status | Parcial — mocks RPC, sem Edge HTTP |
| 12 | Revogação após perda elegibilidade | **Não** |
| 13 | Falha revoke | Sim (`studentAiHardening`) |
| 14–17 | Rate BYOK / inflight / concorrência | Só estático SQL |
| 18 | Falha RPC | Sim |
| 19–20 | Chave global / B2B | Parcial (`aiGatewayService`, inspeção) |

**Não executados:** `tsc --noEmit`, lint, `npm run build` (último OK documentado em A2.6), testes Deno/Edge, carga Postgres.

---

## G. Pendências Hosted (não validadas)

- Aplicação ordenada **030 → 031 → 050 → 051**.
- Grants reais após migrations.
- Edge `ai-proxy` / `ai-byok-credential` publicadas e secret `AI_CREDENTIALS_ENCRYPTION_KEY`.
- Comportamento RPC sob RLS/jwt real.
- Rate limit e inflight em concorrência real.
- E2E browser.
- Validação jurídica dos termos.

---

## H. Plano de correção proposto (IA-A.2.8 — não implementado)

1. **P1:** Desacoplar “elegível para usar IA” de “elegível para encerrar conta IA”: RPC `set_student_ai_individual_consent(false)` e revoke BYOK permitidos para `auth.uid()` autenticado mesmo sem papel student; manter bloqueio em opt-in e upsert.
2. Ajustar Edge `revoke` para usar gate de **proprietário** (autenticado + `user.id`), não `profile_only` estrito de aluno.
3. Testes: ex-aluno trainer; `access_blocked`; ordem consent-first preservada.
4. Documentar ordem Hosted **051** obrigatória junto a **050**.
5. (P2) Revisar bypass RPC `get_ai_credential_status` vs matriz de privacidade para ex-funcionários.

---

## I. Achados numerados (novos)

### A27-P1-01 — Revogação bloqueada após perda de elegibilidade

- **Severidade:** P1  
- **Local:** `050_student_ai_individual_consent.sql` L170–176; `ai-byok-credential/index.ts` L83–87; `disableStudentAiIndividualFully` cadeia em `studentAiConsentService.ts`  
- **Evidência:** Gate de perfil aplicado a opt-out e revoke; uso já negado por `assert_student_ai_individual_access`.  
- **Recomendação:** Ver seção H.  
- **Teste futuro:** mock RPC perfil negado + assert ainda permite `opt_out`/`revoke` own.

### A27-P2-01 — Deploy parcial 050 sem 051

- **P2** — BYOK rate permanece quebrado até **051**.

### A27-P2-02 — Concorrência rate limit não comprovada

- **P2** — `051` L173–179; sem teste de carga.

### A27-P2-03 — `users.role` SaaS incompleto no SQL

- **P2** — só `developer` explícito em **051**.

### A27-P2-04 — Inconsistência status Edge vs RPC

- **P2** — Edge exige perfil; `byokCredentialService.ts` L26–28 chama RPC sem perfil.

### A27-P2-05 — Gap de teste revogação pós-papel

- **P2** — checklist #12 ausente.

### A27-P2-06 — `set_student_ai_individual_consent` gate simétrico em opt-out

- **P2** — mesmo root cause que P1-01; documentado separadamente para rastreio de produto.

### A27-P3-01 — Testes rate/inflight só estáticos

### A27-P3-02 — `fetchStudentAiConsentStatus` fail-open

### A27-P3-03 — Dependência `@google/genai` no chatbot

### A27-P3-04 — Numeração billing 44 vs arquivo 051 (documentação)

---

## J. Veredito

**REPROVADO** para planejamento de staging como base **atual do repositório local**.

**Motivo:** existe **bloqueador P1 (A27-P1-01)** — revogação/consentimento do titular após perda de elegibilidade — independentemente das correções A25 corretamente implementadas em **051**.

**Interpretação:** as correções A2.6 são **tecnicamente sólidas** para rate BYOK/inflight/grants/developer/status-validate-upsert, mas **não** constituem base staging **completa** até tratar autogestão da credencial pós-mudança de perfil.

**Não** declarar produção pronta, staging validado ou segurança garantida.

---

*Auditoria encerrada. Nenhum arquivo funcional alterado além deste relatório.*