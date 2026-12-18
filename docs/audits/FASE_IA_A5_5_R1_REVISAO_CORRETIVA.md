# FASE IA-A.5.5-R1 — Revisão corretiva do resolvedor de contexto do Coach Virtual

**Data:** 2025-12-14  
**Base:** [`FASE_IA_A5_5_IMPLEMENTACAO_RESOLVED_COACH_CONTEXT.md`](./FASE_IA_A5_5_IMPLEMENTACAO_RESOLVED_COACH_CONTEXT.md), revisão técnica IA-A.5.5  
**Escopo:** apenas local — **nada aplicado no Supabase Hosted**, sem deploy, sem commit/push.

---

## 1. Resumo executivo

A revisão **R1** corrige falhas de semântica na migration local `054_resolve_coach_context.sql` (hint inválido, legado multi-vínculo, papéis staff) e alinha testes TypeScript (matriz de 20 cenários com mocks + regressão BYOK em suíte dedicada).

**Confirmado:**

| Item | Status |
|------|--------|
| Migration 054 aplicada no Hosted | **Não** |
| SQL executado remotamente | **Não** |
| `invokeAiWithPolicy` alterado | **Não** |
| BYOK / cotas / consumo alterados | **Não** |
| IA-A.5.6 iniciada | **Não** |
| Novos chamadores de `completeAI` | **Não** |

---

## 2. Problemas identificados (versão IA-A.5.5 pré-R1)

| # | Problema | Risco |
|---|----------|-------|
| P1 | `student_self` com `p_company_id_hint` inválido podia **ignorar o hint** e cair em legado B2B ou B2C | Violação de intent empresarial explícito; mistura de tenant |
| P2 | `student_self` sem hint com **várias** licenças MT não retornava erro de desambiguação consistente | Seleção implícita ou comportamento indefinido |
| P3 | Legado: escolha do vínculo **mais recente** (`ORDER BY` / `LIMIT 1` sem contagem) com vários `student_academy_links` ativos | Academia arbitrária |
| P4 | Legado: **assinatura** `academy_subscriptions` nem sempre validada antes de `legacy_b2b_academy` | Acesso com assinatura inativa/ausente |
| P5 | `staff_company`: membership **student** ou papel fora do CHECK podia ser tratado como staff | Privilégio indevido em `permitted_actions` |
| P6 | Documentação R1 exigia matriz de testes e auditoria **SECURITY DEFINER** explícita (limitações declaradas) | Gap de evidência para staging |

---

## 3. Correções realizadas

### 3.1 `student_self` e `p_company_id_hint`

**Decisão documentada (compatibilidade):** `student_self` continua sendo o intent usado pelo piloto `getAICoachTip` (`scope.kind: student_personal` → `coachContextHintsFromScope` → `student_self`). Ele **não** é exclusivo B2C: representa *“contexto pessoal do aluno autenticado”*, resolvido pelo servidor nesta ordem quando **não há hint**:

1. Uma licença MT aluno → `student_company` (sem exigir intent `student_company` no cliente).
2. Zero licenças → legado (regras R1) → `student_b2c`.

Quando **há hint**:

- Valida **somente** licença ativa `company_licenses` para `(auth.uid(), company_id, seat student)`.
- Falha → `LICENSE_NOT_FOUND` (sem fallback legado/B2C).
- Se `company_licenses` não existir no banco e hint foi enviado → `LICENSE_TABLE_UNAVAILABLE`.

### 3.2 Legado B2B (`student_academy_links`)

- Contagem de vínculos `status = 'active'`; se **> 1** → `AMBIGUOUS_LEGACY_ACADEMY` (sem `ORDER BY` arbitrário).
- Se **= 1**: se existir `academy_subscriptions`, exige `status = 'active'`; caso contrário → `LEGACY_SUBSCRIPTION_INACTIVE` (incl. `subscription_missing`).
- Sucesso → `context_kind: legacy_b2b_academy`, **`company_id` sempre NULL** (sem mapear legado → `companies`).

### 3.3 `staff_company`

- Lista fechada alinhada ao CHECK da migration **040**: `owner`, `admin`, `instructor`, `personal_trainer`.
- **`student`** e papéis fora da lista → `STAFF_ROLE_NOT_ALLOWED` (contagem de memberships staff ignora `student`).
- `coach.view_company_students_meta` apenas para `owner` e `admin` (não por mera membership ativa de instrutor/PT).
- Não existe papel `professor` na tabela — produto usa **`instructor`** (sinônimo documentado; ver §8).

### 3.4 TypeScript

- Constantes de erro em `coachContextErrors.ts` para códigos SQL novos/estáveis.
- `resolveCoachContextService`: falha de RPC ou payload inválido → `CoachContextError` (`COACH_CONTEXT_RPC_UNAVAILABLE`); **sem** fallback de contexto legado no builder.
- Comentário em `AIContextBuilder.ts`: não incorpora IndexedDB/histórico sem proveniência.

**Não alterado:** `invokeAiWithPolicy`, `GeminiBYOKProvider` (exceto já integrado em 5.5), `getAICoachTip`, edges.

---

## 4. Arquivos modificados (R1)

| Arquivo | Alteração |
|---------|-----------|
| `supabase/migrations/054_resolve_coach_context.sql` | Lógica R1 completa (`student_self`, legado, staff, GRANT/REVOKE) |
| `services/coach/coachContextErrors.ts` | Códigos `LICENSE_NOT_FOUND`, `AMBIGUOUS_LEGACY_ACADEMY`, etc. |
| `services/coach/__tests__/resolveCoachContext.scenarios.test.ts` | Matriz 1–20 (mock RPC) |
| `services/coach/__tests__/resolveCoachContextService.test.ts` | Caso hint inválido |
| `services/ai/context/AIContextBuilder.ts` | Comentário contrato (sem histórico local) |
| `docs/audits/FASE_IA_A5_5_R1_REVISAO_CORRETIVA.md` | Este relatório |

**Arquivos auditados sem diff obrigatório R1:** `resolvedCoachContextTypes.ts`, `coachContextHints.ts`, `GeminiBYOKProvider.ts`, `AIGateway.ts`, `geminiService.ts`.

---

## 5. Integração TypeScript (auditoria)

| Requisito | Evidência |
|-----------|-----------|
| Frontend não define identidade | RPC usa só `auth.uid()`; serviço não envia `user_id` |
| `companyId` é hint | `p_company_id_hint` + validação SQL em `company_licenses` / `company_memberships` |
| Resposta negativa interrompe geração | `resolveCoachContext` lança `CoachContextError` → propaga até `completeAI` |
| RPC indisponível sem fallback de contexto | `error` do `.rpc()` → `COACH_CONTEXT_RPC_UNAVAILABLE`; provider não chama `validateAIContextScope` |
| Contexto não validado não chega ao Gemini | `GeminiBYOKProvider.complete` chama `resolveAIContextAuthorized` **antes** de `invokeAiWithPolicy` |
| Histórico local sem proveniência | `AIContextBuilder` não importa `databaseService` (teste 19) |
| Re-resolução por solicitação | Sem cache em `resolveCoachContextService` |
| BYOK preservado | `invokeAiWithPolicy` intacto; testes `studentAiPolicy.test.ts` + `aiGateway.test.ts` |

**Fluxo piloto:** `getAICoachTip` → `completeAI` → `scope: { kind: 'student_personal' }` → intent **`student_self`** (sem `companyIdHint`).

**Efeito colateral compatível mas relevante:** aluno com **exatamente uma** licença MT passa a receber instrução `student_company` no system prompt mesmo via `student_self` (antes poderia cair em B2C se o SQL ignorasse licença única). Chamador **não** foi alterado nesta fase.

---

## 6. Compatibilidade — chamadores `completeAI`

| Chamador | Intent efetivo (via hints) | Alterado em R1? |
|----------|----------------------------|-----------------|
| `services/geminiService.ts` — `getAICoachTip` | `student_self` | Não |
| `services/ai/__tests__/aiGateway.test.ts` | Vários (testes) | Não |

Nenhum outro uso de `completeAI` em produção no repositório. **Não** migrar outros fluxos nesta fase.

---

## 7. Auditoria SECURITY DEFINER

### 7.1 Evidências no schema local (migration 054)

| Controle | Implementação |
|----------|----------------|
| `SECURITY DEFINER` | Sim (`054` L15) |
| `SET search_path = pg_catalog, public` | Sim (L16) |
| Identidade | `auth.uid()` only (L19) |
| Referências qualificadas | `public.company_licenses`, etc. |
| `REVOKE ALL` PUBLIC/anon | Sim (L382–383) |
| `GRANT EXECUTE` | Apenas `authenticated` (L384) |
| `STABLE` | Sim (leitura) |

### 7.2 Limitações (não comprovável só com arquivos locais)

| Tópico | Limitação | Mitigação proposta |
|--------|-----------|-------------------|
| **Proprietário da função** | Migration não define `OWNER`; em Hosted será role padrão do migrator (tipicamente `postgres` / supabase admin) | Em staging: `\df+ resolve_coach_context` e confirmar owner sem `BYPASSRLS` indevido |
| **FORCE RLS** | Migrations citam que **não** há FORCE RLS global (`021`); owner SECURITY DEFINER **ignora RLS** do invocador | Função **deve** filtrar todas as queries por `auth.uid()` (auditado no corpo); revisar que nenhum branch retorna linhas de outro usuário |
| **Privilégios do owner** | Owner lê tabelas independente de políticas do `authenticated` | Aceitável se semântica = consolidador; **não** retornar colunas sensíveis (`activation_code` em links — função não seleciona essa coluna) |
| `student_academy_links` | Migration **015** revoga SELECT para `authenticated`; leitura legado depende de DEFINER | Comportamento intencional; validar em staging com JWT real |
| `academy_subscriptions` | RLS/privilégios variam por ambiente legado | Função só lê `status` por `id` do link já filtrado por aluno |
| Prova de não-escalada | Não executamos SQL local contra Postgres nesta fase | Testes de integração SQL pós-deploy em staging (fora do escopo R1) |

**Afirmação conservadora:** RLS do **invocador** `authenticated` **não** garante isolamento dentro da função; o isolamento depende do **filtro explícito `user_id = uid`** em cada SELECT. Isso foi revisado no SQL R1.

---

## 8. Decisões de negócio que precisam de aprovação

| ID | Decisão | Padrão implementado R1 | Alternativa |
|----|---------|------------------------|-------------|
| D1 | `student_self` com 1 licença sem hint | Resolve `student_company` | Manter B2C até o UI enviar `student_company` + hint |
| D2 | Sinônimo **professor** vs **instructor** | Só `instructor` (CHECK 040) | Adicionar `professor` ao CHECK + RPC (migration nova) |
| D3 | Vários vínculos legados ativos | `AMBIGUOUS_LEGACY_ACADEMY` | Desambiguação por UI (hint de subscription id) — **não** implementado |
| D4 | `staff_company` sem hint com 2+ empresas | `AMBIGUOUS_COMPANY` | Obrigar hint no cliente (já suportado) |
| D5 | Instrutor/PT sem `coach.view_company_students_meta` | Apenas `coach.chat` | Alinhar a `listCompanyStudents` no app (fora do escopo RPC) |

---

## 9. Matriz de testes

**Legenda:** coluna **Mock RPC** = testes Jest com `supabase.rpc` mockado (**não** prova execução Postgres). **Integração SQL** = pendente staging pós-054.

| # | Cenário | Suite | Arquivo | Resultado |
|---|---------|-------|---------|-----------|
| 1 | Aluno B2C sem vínculo | Mock RPC | `resolveCoachContext.scenarios.test.ts` | Pass |
| 2 | Aluno 1 licença (`student_self` sem hint) | Mock RPC | idem | Pass |
| 3 | 2 licenças sem hint | Mock RPC | idem | Pass |
| 4 | 2 licenças, hint válido | Mock RPC | idem | Pass |
| 5 | Hint inválido | Mock RPC | idem + `resolveCoachContextService.test.ts` | Pass |
| 6 | Licença revogada | Mock RPC | idem | Pass |
| 7 | 1 vínculo legado ativo | Mock RPC | idem | Pass |
| 8 | 2 vínculos legados | Mock RPC | idem | Pass |
| 9 | Assinatura legada inválida | Mock RPC | idem | Pass |
| 10 | Membership owner | Mock RPC | idem | Pass |
| 11 | Membership admin | Mock RPC | idem | Pass |
| 12 | Membership instructor | Mock RPC | idem | Pass |
| 13 | Membership personal_trainer | Mock RPC | idem | Pass |
| 14 | Papel desconhecido (student) | Mock RPC | idem | Pass |
| 15 | Membership revogada | Mock RPC | idem | Pass |
| 16 | Intent personal sem vínculo | Mock RPC | idem | Pass |
| 17 | RPC indisponível | Mock RPC | idem | Pass |
| 18 | Resposta malformada | Mock RPC | idem | Pass |
| 19 | Histórico sem proveniência | Contrato | idem | Pass |
| 20 | Regressão BYOK | Unit (policy/gateway) | `studentAiPolicy.test.ts`, `aiGateway.test.ts` | Pass |
| — | Builder autorizado | Unit | `aiContextBuilder.test.ts` | Pass |
| — | Integração SQL 054 | — | — | **Não executado (R1)** |

### Comando de testes (2025-12-14)

```text
npm test -- services/coach/__tests__/ services/ai/__tests__/ services/__tests__/studentAiPolicy.test.ts
→ 6 suites, 54 tests passed
```

---

## 10. Build e typecheck

| Comando | Resultado |
|---------|-----------|
| `npm run build` | **OK** (Vite; aviso de chunk > 1500 kB) |
| `npx tsc --noEmit` | **Falha** — dívida antiga fora do escopo Coach (ex.: `utils/analytics.ts`, `utils/developerUtils.ts`, `utils/errorTracking.ts`) |

O escopo R1 (`services/coach`, `services/ai/context`, migration 054) não introduziu novos erros conhecidos no build de produção.

---

## 11. Limitações não resolvidas (R1)

1. **Personal aluno** — `PERSONAL_CLIENT_LINK_NOT_PROVEN` (sem tabela de vínculo comprovável; conforme IA-A.5.4).
2. **Testes SQL reais** — matriz depende de mocks; validação em Postgres local/staging fica para aprovação de deploy da 054.
3. **Índice único legado** (`idx_student_academy_links_one_active`) reduz ambiguidade na prática, mas R1 mantém `AMBIGUOUS_LEGACY_ACADEMY` para integridade sob dados divergentes.
4. **Hats / ActiveCompany / `get_platform_authorization_context`** — fora da RPC 054; Coach não sincroniza com sessionStorage.
5. **Dados de treino/chat etiquetados por tenant (IA-A.5.6)** — explicitamente não iniciado.

---

## 12. Próximo passo (aguardando aprovação explícita)

1. Revisão humana deste relatório e decisões **D1–D5**.
2. Aplicar `054_resolve_coach_context.sql` em **staging**, executar matriz SQL e checagem `\df+` / grants.
3. Somente após OK: Hosted produção.
4. **Não** iniciar IA-A.5.6 sem autorização.

---

*Fase IA-A.5.5-R1 encerrada localmente. Nenhuma migration remota foi aplicada.*