# FASE IA-A.5.5 — Implementação do resolvedor de contexto do Coach Virtual

**Data:** 2025-12-14  
**Base:** [`FASE_IA_A5_4_AUDITORIA_CONTEXTO_MULTIVINCULO.md`](./FASE_IA_A5_4_AUDITORIA_CONTEXTO_MULTIVINCULO.md)

**Não aplicado no Hosted:** migration `054_resolve_coach_context.sql` permanece apenas local.

---

## 1. Resumo executivo

Implementada a **primeira camada confiável** de contexto do Coach:

- RPC **`resolve_coach_context`** (migration **054**, `SECURITY DEFINER`, `auth.uid()`).
- Contrato TypeScript **`ResolvedCoachContext`** + serviço **`resolveCoachContext`**.
- **`AIContextBuilder`** consome **somente** o resultado da RPC (scope do cliente = hint).
- **`GeminiBYOKProvider`** integrado internamente; **`invokeAiWithPolicy` / BYOK inalterados**.
- **`getAICoachTip` não alterado** (ainda chama `completeAI` com `student_personal` → intent `student_self`).

Personal aluno **não resolvido** sem vínculo comprovável (`PERSONAL_CLIENT_LINK_NOT_PROVEN`).

---

## 2. Arquitetura implementada

```text
completeAI (inalterado contrato externo)
  → GeminiBYOKProvider
      → coachContextHintsFromScope(request.scope)  // hint
      → resolveAIContextAuthorized(hints)
          → resolveCoachContext (RPC)
      → scopeInstruction + invokeAiWithPolicy (BYOK)
```

---

## 3. Contratos e tipos

| Artefato | Caminho |
|----------|---------|
| `ResolvedCoachContext`, hints, intents | `services/coach/resolvedCoachContextTypes.ts` |
| `CoachContextError` | `services/coach/coachContextErrors.ts` |
| Mapeamento scope → hint | `services/ai/context/coachContextHints.ts` |

Separação: **identidade** (`userId` da RPC), **vínculo** (`linkSource`, `linkStatus`), **permissão** (`permittedActions`), **elegibilidade BYOK** (ainda em `invokeAiWithPolicy`).

---

## 4. RPC e migration local

**Arquivo:** `supabase/migrations/054_resolve_coach_context.sql`

**Assinatura:**

```sql
resolve_coach_context(p_intent TEXT DEFAULT 'student_self', p_company_id_hint UUID DEFAULT NULL)
```

**Intents:**

| Intent | Comportamento |
|--------|----------------|
| `student_self` | B2C; ou licença se hint válido; senão legado B2B se ativo; senão `student_b2c` |
| `student_company` | Exige `company_licenses` ativa; hint ou única licença; `AMBIGUOUS_COMPANY` se várias |
| `staff_company` | Exige `company_memberships` ativa; roles diferenciadas em `permitted_actions` |
| `personal_client` / `student_personal_trainer` | **`PERSONAL_CLIENT_LINK_NOT_PROVEN`** |

---

## 5. Segurança SQL

| Requisito | Evidência |
|-----------|-----------|
| `SECURITY DEFINER` | Mesmo padrão `get_user_company_links` (023) — consolida leitura com RLS nas tabelas base |
| `search_path = pg_catalog, public` | L54–55 migration |
| Identidade | `uid := auth.uid()` — sem `p_user_id` |
| Hint | `p_company_id_hint` só **desambigua** vínculo já existente |
| EXECUTE | `GRANT` apenas `authenticated`; `REVOKE` PUBLIC/anon |
| Sem service_role no cliente | Cliente usa `supabase.rpc` com JWT |
| Legado vs MT | `legacy_b2b_academy` **sem** `company_id` automático |

**Justificativa DEFINER:** espelha 023/014 — usuário autenticado precisa ler próprias licenças/memberships de forma atômica; não eleva privilégio entre tenants (filtro `user_id = uid`).

---

## 6. Validação dos dois modelos de vínculo

| Modelo | Validação na RPC |
|--------|------------------|
| Multi-tenant aluno | `company_licenses` status `active`, seat student |
| Multi-tenant staff | `company_memberships` status `active` |
| Legado B2B | `student_academy_links` status `active` → `legacy_b2b_academy` + `legacy_academy_subscription_id` |

**Não** funde legado com `company_id`.

---

## 7. Personal independente

- Intent `personal_client` → **negado** (`PERSONAL_CLIENT_LINK_NOT_PROVEN`).
- Scope UI `student_personal_trainer` mapeia para esse intent (`coachContextHints.ts`).
- **Sem** tabela inventada (conforme IA-A.5.4).

Personal como **staff** na academia: intent `staff_company` + membership `personal_trainer` → `coach.chat` apenas.

---

## 8. AIContextBuilder

**Arquivo:** `services/ai/context/AIContextBuilder.ts`

- `resolveAIContextAuthorized(hints)` → único caminho do provider.
- `resolveAIContext(scope)` → delega a hints (compatibilidade).
- **Não** lê IndexedDB/RAM.
- Instruções de sistema discriminam `contextKind` (academia MT, legado, staff, B2C).

---

## 9. Integração AI Gateway

| Componente | Alteração |
|------------|-----------|
| `GeminiBYOKProvider` | Usa `resolveAIContextAuthorized` |
| `AIGateway` / Registry | Sem mudança de contrato |
| `getAICoachTip` | **Sem alteração** (`geminiService.ts`) |
| BYOK | Ordem: contexto RPC → `invokeAiWithPolicy` |

---

## 10. Histórico sem proveniência

**Política nesta fase (documentada, não implementada):**

- Dados em `databaseService` (`completedWorkouts`, `chatMessages`, `assistantService` RAM) **fora** do contexto Coach.
- Futuro: coluna `data_realm_id` + `conversation_id` por `ResolvedCoachContext`.
- **Sem** migração de registros antigos na 5.5.

---

## 11. Revogação de vínculos

RPC consulta **estado atual** (`status = 'active'`). Vínculo revogado → códigos `NO_ACTIVE_*` / `LICENSE_NOT_FOUND`. Cache de autorização UI **não** usado na RPC.

Conversas existentes: **documentação** — encerramento de vínculo deve invalidar novas resoluções; histórico local não apagado nesta fase.

---

## 12. Testes e resultados

| Suite | Resultado |
|-------|-----------|
| `services/coach/__tests__/resolveCoachContextService.test.ts` | **PASS** (5) |
| `services/ai/__tests__/aiContextBuilder.test.ts` | **PASS** (3) |
| `services/ai/__tests__/aiGateway.test.ts` | **PASS** (11) |
| `services/ai/__tests__/validateAICompletionRequest.test.ts` | **PASS** |
| `services/__tests__/studentAiPolicy.test.ts` | **PASS** (regressão BYOK) |

**Total relacionado:** **33+ testes PASS** (execução local).

Testes são **unitários com mock RPC**; integração real exige Supabase local com migration 054 aplicada (**dependência deploy**).

---

## 13. Build e typecheck

- `npm run build` — **SUCCESS**
- `tsc --noEmit` global — dívida pré-existente do repo; módulos novos compilam via Vite.

---

## 14. Arquivos criados

- `supabase/migrations/054_resolve_coach_context.sql`
- `services/coach/resolvedCoachContextTypes.ts`
- `services/coach/coachContextErrors.ts`
- `services/coach/resolveCoachContextService.ts`
- `services/coach/__tests__/resolveCoachContextService.test.ts`
- `services/ai/context/coachContextHints.ts`
- `services/ai/__tests__/aiContextBuilder.test.ts`
- `docs/audits/FASE_IA_A5_5_IMPLEMENTACAO_RESOLVED_COACH_CONTEXT.md`

## 15. Arquivos modificados

- `services/ai/context/AIContextBuilder.ts`
- `services/ai/providers/GeminiBYOKProvider.ts`
- `services/ai/index.ts` (exports)
- `services/ai/__tests__/aiGateway.test.ts`

**Não modificados:** `getAICoachTip`, `invokeAiWithPolicy`, Edges, `validateAIContextScope.ts` (legado cliente-side, não usado pelo provider).

---

## 16. Riscos e limitações

| Risco | Nota |
|-------|------|
| RPC ausente no Hosted | Falha `COACH_CONTEXT_RPC_UNAVAILABLE` até apply 054 |
| Staff Coach + BYOK | Staff pode resolver contexto; BYOK ainda bloqueia não-aluno |
| `staff_company` mapeado para `AIContextScope` `student_personal` na resposta | Limitação tipo UI; contexto real em `coachContext` interno |
| Dupla academia+personal | Duas licenças exigem hint em `student_company` |

---

## 17. Critérios de aceitação

| Critério | Evidência |
|----------|-----------|
| Contrato `ResolvedCoachContext` | §3 |
| Identidade no backend | RPC `auth.uid()` |
| MT validado | SQL `company_licenses` |
| Legado separado | `legacy_b2b_academy` |
| Personal sem vínculo negado | `PERSONAL_CLIENT_LINK_NOT_PROVEN` |
| Academia/personal independentes | Intents + sem merge na RPC |
| Professor vs owner | `permitted_actions` diferenciadas |
| `activeHat` não usado | RPC não referencia hat |
| Histórico excluído | §10 |
| Vínculos encerrados | `status = active` only |
| AIContextBuilder | §8 |
| BYOK preservado | `studentAiPolicy.test.ts` |
| Testes isolamento | §12 |
| Build | §13 |
| Migration só local | §4 |
| Sem Hosted/deploy/commit | operação |

---

## 18. Dependências de implantação futura

1. Aplicar **`054_resolve_coach_context.sql`** em **staging** → smoke `resolve_coach_context` + piloto coach.
2. Tabela **`personal_trainer_clients`** (produto) para intent personal.
3. Ferramentas Coach com `permitted_actions`.
4. Proveniência conversas/treinos.

---

## 19. Próxima fase recomendada

**IA-A.5.6** — `conversationId` + persistência etiquetada por `ResolvedCoachContext`; **não** migrar massa de chamadores antes de Hosted 054.

Aguardar revisão e autorização explícita.