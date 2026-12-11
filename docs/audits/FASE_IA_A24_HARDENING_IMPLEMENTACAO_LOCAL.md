# FASE IA-A.2.4 — HARDENING IA INDIVIDUAL BYOK (implementação local)

**Data:** 2025-12-07  
**Escopo:** Repositório local apenas — **nenhuma operação no Supabase Hosted.**

---

## 1. Resumo

Implementado hardening da **Opção A (BYOK individual só alunos)** com:

- Consentimento **persistente** (migration **050**).
- Gate central **`assert_student_ai_individual_access`** (`auth.uid()`).
- Edge Functions **`ai-proxy`** e **`ai-byok-credential`** validando via cliente JWT + RPC (não `service_role` para decisão).
- Frontend alinhado: adesão explícita, revogação consent-before-BYOK, limpeza UI no logout.
- **Sem** chamadas Gemini no cadastro BYOK (validação estrutural).
- **Sem** reintrodução de cotas comerciais ou `VITE_GEMINI_API_KEY`.

**Classificação geral:** IMPLEMENTADO LOCALMENTE + TESTADO LOCALMENTE — **NÃO VALIDADO NO HOSTED.**

---

## 2. Evidência revalidação (Etapa 1)

| Item | Estado |
|------|--------|
| Migrations numéricas até **049** | Confirmado em `supabase/migrations/` |
| **030** BYOK, **031** rate limit | Existentes, não presumidos no Hosted |
| Próximo ID livre após **049** | **`050_student_ai_individual_consent.sql`** |
| Edges `ai-proxy`, `ai-byok-credential` | Existentes — endurecidas nesta fase |
| Opt-in prévio | `sessionStorage` — **substituído** como autoridade |

---

## 3. Arquivos criados

| Arquivo | Classificação |
|---------|----------------|
| `supabase/migrations/050_student_ai_individual_consent.sql` | IMPLEMENTADO LOCALMENTE |
| `supabase/functions/_shared/student_ai_gate.ts` | IMPLEMENTADO LOCALMENTE |
| `supabase/functions/_shared/gemini_key_structural.ts` | IMPLEMENTADO LOCALMENTE |
| `services/studentAiConsentService.ts` | IMPLEMENTADO LOCALMENTE |
| `services/studentAiConsentConstants.ts` | IMPLEMENTADO LOCALMENTE |
| `services/studentAiAccessCodes.ts` | IMPLEMENTADO LOCALMENTE |
| `services/studentAiLocalUi.ts` | IMPLEMENTADO LOCALMENTE |
| `services/byokKeyStructural.ts` | IMPLEMENTADO LOCALMENTE |
| `services/__tests__/studentAiHardening.test.ts` | TESTADO LOCALMENTE |
| `docs/audits/FASE_IA_A24_HARDENING_IMPLEMENTACAO_LOCAL.md` | Este documento |

---

## 4. Arquivos modificados

| Arquivo | Alteração |
|---------|-----------|
| `supabase/functions/ai-proxy/index.ts` | Gate RPC antes de rate limit/Gemini |
| `supabase/functions/ai-byok-credential/index.ts` | Gate + rate BYOK + structural key |
| `services/invokeAiWithPolicy.ts` | RPC `assert_student_ai_individual_access` |
| `services/studentAiProfile.ts` | `access_blocked`, papéis plataforma |
| `services/studentAiPolicyErrors.ts` | Código conta bloqueada |
| `services/studentAiOptInSession.ts` | Marcado legado (não autoridade) |
| `pages/AiCredentialsPage.tsx` | Adesão RPC, revogação ordenada |
| `components/Header.tsx` | Limpa UI local no logout |
| `hooks/useAutoLogout.ts` | Limpa UI local no logout |
| `services/__tests__/studentAiPolicy.test.ts` | Mocks RPC consent |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada **050** |
| `services/studentAiAccessCodes.ts` | Mapeamento códigos backend |

---

## 5. Migration 050 e RPCs

**Arquivo:** `050_student_ai_individual_consent.sql`  
**Ordem:** após **030** (BYOK) e logicamente após **049** na sequência numérica do repo.

**Tabelas:**

- `student_ai_individual_consent` — estado vigente
- `student_ai_individual_consent_events` — histórico append-only (`opt_in` / `opt_out`)

**RPCs (GRANT `authenticated` onde aplicável):**

| RPC | Finalidade |
|-----|------------|
| `get_student_ai_individual_consent_status()` | Consulta `auth.uid()` |
| `set_student_ai_individual_consent(p_opted_in, p_terms_version)` | Adesão/revogação |
| `assert_student_ai_individual_access(p_require_byok)` | Gate central fail-closed |
| `_student_ai_individual_profile_gate(p_user_id)` | Interna SECURITY DEFINER |

**Rate limit:** `_ai_proxy_rate_limit_for_operation` atualizada com `byok_upsert` (5/min) e `byok_validate` (15/min).

**Versão dos termos:** `fitcoach-ia-individual-byok-v1` (`services/studentAiConsentConstants.ts`) — **identificador técnico**; conteúdo jurídico **PENDENTE DE AUTORIZAÇÃO** do produto/compliance.

---

## 6. Fluxo de autorização

### Antes

`JWT → perfil (cliente) → sessionStorage → status BYOK → ai-proxy` (Edge só JWT + BYOK).

### Depois

`JWT → assert_student_ai_individual_access (Postgres, auth.uid) → Edge ai-proxy → BYOK + rate → Gemini`  
Cliente: `invokeAiWithPolicy` chama a **mesma RPC** antes de `invokeAiProxy`.

**Precedência perfil (SQL + `studentAiProfile.ts`):** papéis bloqueadores > aluno; nega `platform_developer` / `platform_super_admin`; `access_blocked = true` nega IA.

---

## 7. Fluxo de consentimento

1. Aluno marca adesão na UI e clica **Confirmar adesão** → `set_student_ai_individual_consent(true, terms_version)`.
2. Evento append `opt_in` em `student_ai_individual_consent_events`.
3. Cadastro chave só com consent ativo → Edge `upsert` valida gate `requireByok: false`.

---

## 8. Fluxo de revogação

1. `set_student_ai_individual_consent(false)` — bloqueia novas chamadas imediatamente.
2. `revokeByokCredential()` (Edge) — melhor esforço.
3. Se (2) falhar: consent permanece revogado; UI avisa retry (`disableStudentAiIndividualFully`).

---

## 9. Proteções nas Edge Functions

| Função | Proteções |
|--------|-----------|
| `ai-proxy` | JWT; RPC gate (perfil + consent + BYOK); rate 031; sem apiKey no body |
| `ai-byok-credential` | JWT; profile/consent por ação; rate BYOK; upsert sem Gemini; structural key |

**Não utilizado:** `service_role` para decidir elegibilidade (somente leitura credencial/rate).

---

## 10. Testes executados

| Suíte | Resultado |
|-------|-----------|
| `studentAiPolicy.test.ts` | **PASS** |
| `studentAiHardening.test.ts` | **PASS** |
| `aiGatewayService.test.ts` | **PASS** |
| **Total IA (3 arquivos)** | **24 testes PASS** |
| `npm run build` | **PASS** |

**Falhas pré-existentes (não introduzidas nesta fase):** `promotionalRemoved.test.ts`, `components/ui/__tests__/Button.test.tsx` ao rodar `npm test` completo com `--testPathPattern=studentAi` (suíte ampla do Jest).

**Typecheck global:** não executado como gate (`tsc --noEmit` com dívida histórica no repo).

---

## 11. Regressão rotas migradas (Etapa 10)

| Consumidor | `invokeAiWithPolicy` | Classificação |
|------------|----------------------|---------------|
| `chatbot/services/geminiService.ts` | Sim | IMPLEMENTADO LOCALMENTE |
| `services/assistantService.ts` | Sim (gateway online); Ollama offline separado | IMPLEMENTADO LOCALMENTE |
| `services/geminiService.ts` | Sim | IMPLEMENTADO LOCALMENTE |
| `Layout.tsx` / `AiAccessGate` | `getStudentAiEligibility` | IMPLEMENTADO LOCALMENTE |
| Live | Bloqueado BYOK (`BYOK_LIVE_PENDING`) | Inalterado |

**Legado não reativado para IA opcional:** `novoAiAccessService`, `aiAccessService`, `TrialExpiredPaywall`, `AiTrialCounter` — não alterados nesta fase (sem auditoria de remoção).

---

## 12. Problemas / riscos restantes

| ID | Severidade | Descrição | Status |
|----|------------|-----------|--------|
| R-01 | Alta | Migration **050** + Edges **não** no Hosted | NÃO VALIDADO NO HOSTED |
| R-02 | Média | B2C sem `gym_role`/`tenant_role=student` continua inelegível | Comportamento mantido |
| R-03 | Média | Rotação AES não implementada | Pendência IA-A.2.3 |
| R-04 | Baixa | Testes Deno das Edges não automatizados em Jest | Cobertura via RPC mock no cliente |

---

## 13. Pendências Hosted e autorizações

- Aplicar **030**, **031**, **050** em staging/prod — **PENDENTE DE AUTORIZAÇÃO**
- Deploy `ai-proxy`, `ai-byok-credential` — **PENDENTE DE AUTORIZAÇÃO**
- Secret `AI_CREDENTIALS_ENCRYPTION_KEY` — **PENDENTE DE AUTORIZAÇÃO**
- Validação E2E real — **PENDENTE**

---

## 14. Declaração Hosted

Nenhum SQL foi executado no Supabase Hosted. Nenhum deploy de Edge Function. Nenhum secret criado ou alterado. Nenhuma chamada real à API Gemini. Nenhum commit ou push.

---

## 15. Conclusão local

Critérios da fase **IA-A.2.4** atendidos **no repositório local**. O sistema **não** está pronto para produção até validação Hosted completa.