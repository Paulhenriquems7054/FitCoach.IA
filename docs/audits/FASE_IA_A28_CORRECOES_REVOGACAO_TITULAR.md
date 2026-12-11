# FASE IA-A.2.8 — Correções locais de revogação pelo titular

**Data:** 2025-12-08 (UTC-3)  
**Base:** Auditoria IA-A.2.7 — achado **A27-P1-01**  
**Escopo:** exclusivamente repositório local — **Hosted não alterado nem validado**

---

## 1. Resumo executivo

O bloqueador **A27-P1-01** foi tratado localmente separando **autorização de uso** (exige aluno elegível) de **autorização de encerramento** (exige apenas `auth.uid()` / JWT na Edge).

**Decisão:** operações separadas (`set_student_ai_individual_consent` + Edge `revoke`) com ordem **consent-first** já existente em `disableStudentAiIndividualFully`, em vez de nova RPC monolítica — menor superfície e reutiliza histórico append-only.

**Veredito local IA-A.2.8:** **Concluída** nos critérios da fase (com pendências de Postgres/Hosted). **Não** declarar staging ou produção prontos.

---

## 2. Diagnóstico anterior (matriz de fluxo)

| Operação | Gate antes (A2.7) | Identidade |
|----------|-------------------|------------|
| `ai-proxy` | `assert_student_ai_individual_access` | JWT + RPC |
| BYOK `upsert` | access + consent, `requireByok: false` | JWT |
| BYOK `validate` / `status` | `assertStudentAiProfileOnly` | JWT |
| BYOK `revoke` | **profile_only** (bloqueava ex-aluno) | JWT → `user.id` |
| `set_student_ai_individual_consent(true)` | profile gate | `auth.uid()` |
| `set_student_ai_individual_consent(false)` | **profile gate** (bloqueava ex-aluno) | `auth.uid()` |
| `get_student_ai_individual_consent_status` | só autenticado | `auth.uid()` |
| `get_ai_credential_status` | só autenticado | `auth.uid()` |
| Frontend `fetchStudentAiConsentStatus` | erro → `opted_in: false` | — |
| `AiCredentialsPage` !eligible | saída antecipada — **sem UI de teardown** | — |

**Causa raiz A27-P1-01:** o mesmo `_student_ai_individual_profile_gate` aplicado a **opt-out** e à Edge **revoke**, impedindo o titular de encerrar após mudança de `gym_role` / `tenant_role` ou `access_blocked`.

---

## 3. Decisão arquitetural

| Alternativa | Escolha |
|-------------|---------|
| RPC única `teardown_own_student_ai` | **Não** — duplicaria lógica de eventos e Edge BYOK |
| Opt-out SQL sem gate + revoke Edge sem gate + `disableStudentAiIndividualFully` | **Sim** |

**Consent-first:** mantido — opt-out RPC primeiro; revoke credencial depois; falha no revoke **não** reativa consentimento.

**Idempotência:** opt-out e `revokeUserCredential` (update com `revoked_at`) são repetíveis.

**Atomicidade:** não prometida entre Postgres e Edge (duas camadas).

---

## 4. Arquivos

### Criados

- `supabase/migrations/052_ia_a28_owner_teardown_consent_optout.sql`
- `services/__tests__/studentAiA28Teardown.test.ts`
- Este relatório

### Modificados

- `supabase/functions/ai-byok-credential/index.ts` — `revoke` sem `assertStudentAiProfileOnly`
- `services/studentAiConsentService.ts` — `knowledge: known | unknown`; `revokeByokCredentialOnly`
- `pages/AiCredentialsPage.tsx` — teardown para não elegíveis; UI `unknown`
- `services/__tests__/studentAiHardening.test.ts` — teste `knowledge unknown`
- `docs/MIGRATIONS_BILLING_ORDER.md` — entrada **052** (índice **45**)

### Inalterados (gates de uso preservados)

- `ai-proxy/index.ts`
- `assert_student_ai_individual_access` (050/051)
- `upsert` / `validate` na Edge BYOK

---

## 5. Alterações por componente

### 052 — `set_student_ai_individual_consent`

- `p_opted_in = true` → gate de perfil **antes** (inalterado semanticamente).
- `p_opted_in = false` → **apenas** `auth.uid()`; sem gate de aluno; funciona com `access_blocked` e ex-staff.

### Edge `ai-byok-credential`

- `revoke`: JWT + `revokeUserCredential(supabase, user.id)` — titular apenas; sem consentimento ativo; sem elegibilidade.

### `studentAiConsentService`

- `fetchStudentAiConsentStatus`: `knowledge: 'unknown'` em falha RPC; não trata erro como opt-out confirmado.

### `AiCredentialsPage`

- Perfil não elegível com adesão/chave/`unknown`: card **Encerrar IA opcional**.
- Botão **Remover chave (adesão já desativada)** via `revokeByokCredentialOnly`.
- Cadastro/opt-in bloqueados se `knowledge === 'unknown'` ou não elegível.

### `get_ai_credential_status`

- **Sem alteração SQL** — já usa `auth.uid()`, sem gate de perfil (adequado para ex-aluno consultar estado mínimo para teardown). `byokCredentialService` prioriza RPC direta.

---

## 6. Matriz de autorização — depois

| Operação | Elegibilidade aluno | Consent | BYOK | Autenticação JWT |
|----------|--------------------:|--------:|-----:|------------------|
| `ai-proxy` | Sim | Sim | Sim | Sim |
| BYOK `upsert` | Sim | Sim | — | Sim |
| BYOK `validate` | Sim | Não | — | Sim |
| BYOK `status` (Edge) | Sim | Não | — | Sim |
| BYOK `revoke` | **Não** | **Não** | — | Sim (titular) |
| Consent opt-in | Sim | — | — | Sim |
| Consent opt-out | **Não** | — | — | Sim (titular) |
| `get_*_status` RPCs | Não | — | — | Sim (titular) |

---

## 7. Testes e verificações

| Comando | Resultado |
|---------|-----------|
| Jest focal (A28 + A26 + hardening + policy + gateway) | **47 PASS** |
| `npm run build` | **PASS** |
| `npm test` (suite completa) | Não reexecutado nesta fase |
| `tsc --noEmit` / lint | Não executados (dívida conhecida / script opcional) |

**Falhas pré-existentes conhecidas:** `promotionalRemoved.test.ts`, `Button.test.tsx` (secondary).

### Cobertura nova (mocks)

- SQL 052 opt-out sem gate
- Edge revoke sem profile (estático)
- `knowledge unknown` vs `known`
- consent-first / falha parcial revoke
- opt-out concorrente (mock)

**Não validado:** concorrência PostgreSQL real (A27-P2-02); revoke HTTP E2E Hosted.

---

## 8. Migrations

Ordem lógica: **`030 → 031 → 050 → 051 → 052`**

| Índice `MIGRATIONS_BILLING_ORDER` | Arquivo |
|-----------------------------------|---------|
| 45 | `052_ia_a28_owner_teardown_consent_optout.sql` |

**Nenhuma migration aplicada** nesta fase.

---

## 9. Classificação

| Item | Estado |
|------|--------|
| A27-P1-01 corrigido no repo | **Sim** (depende aplicar **052** + deploy Edge) |
| Testado com mocks | **Sim** |
| PostgreSQL real | **Não testado** |
| Supabase Hosted | **Não validado** |
| Rate limit 051 | **Inalterado** nesta fase |
| Pendência concorrência rate limit | **Registrada** (A27-P2-02) |

---

## 10. Riscos remanescentes

- Hosted sem **052** ou Edge antiga → opt-out/revoke ainda bloqueados em produção.
- Status BYOK via Edge ainda exige perfil; ex-aluno usa RPC `get_ai_credential_status` (comportamento aceito).
- `validate` estrutural ainda exige perfil aluno (não é encerramento).
- Histórico append-only pode acumular múltiplos `opt_out` em repetições (aceitável).

---

## 11. Confirmações operacionais

- Nenhum SQL Hosted  
- Nenhum deploy  
- Nenhum secret  
- Nenhuma chamada Gemini real  
- Nenhum commit/push  

**IA-A.2.9 não iniciada.**

---

## 12. Tabela resumo de critérios de conclusão

| Critério | Atendido localmente |
|----------|---------------------|
| Titular opt-out sem elegibilidade (052) | Sim |
| Titular revoke sem elegibilidade (Edge) | Sim |
| Terceiros não revogam | Sim (`user.id` / `auth.uid()`) |
| Consent-first | Sim |
| Falha revoke não reativa IA | Sim |
| `ai-proxy` / `upsert` bloqueados | Sim (sem mudança) |
| Status sem segredos | Sim |
| Falha consulta ≠ opt-out | Sim (`knowledge`) |
| Testes específicos | Sim (47 focal) |
| Build | Sim |
| Relatório | Sim |