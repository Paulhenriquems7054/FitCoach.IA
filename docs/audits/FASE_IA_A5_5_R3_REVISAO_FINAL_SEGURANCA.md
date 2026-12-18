# FASE IA-A.5.5-R3 — Correção pontual e revisão final de segurança

**Data:** 2025-12-14  
**Objeto:** `public.resolve_coach_context` — migration `054_resolve_coach_context.sql`  
**Base:** R1, R2 ([`FASE_IA_A5_5_R2_VALIDACAO_SQL_LOCAL.md`](./FASE_IA_A5_5_R2_VALIDACAO_SQL_LOCAL.md))

**Não executado:** SQL/deploy no Supabase Hosted, commit, push, IA-A.5.6.  
**Aprovação desta fase não autoriza** aplicar 054 no projeto Supabase compartilhado.

---

## A. Resumo executivo

| Item | Conteúdo |
|------|----------|
| **Objetivo** | Corrigir classificação de erro no cenário #14 (`staff_company` + membership `student`) e revalidar segurança integral da RPC. |
| **Resultado** | Correção mínima em `staff_company`; **20/20** cenários SQL no banco isolado; **52** testes Jest; build OK. |
| **Veredito** | **1 — APROVADO — PRONTO PARA NOVA REVISÃO HUMANA.** |

---

## B. Diagnóstico do cenário #14

### Causa (Etapa A — antes da correção)

No branch `staff_company`, o `COUNT` (L64–69) considerava apenas papéis em `v_staff_roles`. Com contagem **0**, a função retornava imediatamente `NO_ACTIVE_MEMBERSHIP` (L71–73), **sem** avaliar membership ativa com papel `student` (nem o bloco de hint posterior).

**Distinção ausente:**

| Situação | Comportamento pré-R3 | Esperado |
|----------|----------------------|----------|
| Nenhum vínculo ativo | `NO_ACTIVE_MEMBERSHIP` | ✓ (mas indistinguível) |
| Vínculo ativo `student` | `NO_ACTIVE_MEMBERSHIP` | `STAFF_ROLE_NOT_ALLOWED` |
| Vínculo staff autorizado | Fluxo normal | ✓ |

### Correção realizada (Etapa B)

Substituído o retorno antecipado único por ramificação **R3** quando `v_membership_count = 0`:

1. **Com hint:** busca membership ativa `(uid, company_id_hint)`; ausente → `MEMBERSHIP_NOT_FOUND`; presente com papel não-staff → `STAFF_ROLE_NOT_ALLOWED`.
2. **Sem hint:** se existe qualquer membership ativa → `STAFF_ROLE_NOT_ALLOWED`; senão → `NO_ACTIVE_MEMBERSHIP`.

Não se alterou `v_staff_roles`, intents, filtros `uid`, nem semântica `student_self`.

### Justificativa técnica

Separa **existência de vínculo** e **autorização de papel** sem conceder privilégios: usuário `student` nunca atinge retorno `ok: true` em `staff_company`. Hint de outra empresa continua `MEMBERSHIP_NOT_FOUND` (teste 19).

---

## C. Arquivos alterados

| Caminho | Tipo | Justificativa |
|---------|------|----------------|
| `supabase/migrations/054_resolve_coach_context.sql` | Modificado | Correção cenário #14 + comentário R3 |
| `supabase/tests/resolve_coach_context_054_r2_harness.sql` | Modificado | Cenários R3 (17–19); cabeçalho R2/R3 |
| `docs/audits/FASE_IA_A5_5_R3_REVISAO_FINAL_SEGURANCA.md` | Criado | Este relatório |

**Não alterados:** `invokeAiWithPolicy`, `GeminiBYOKProvider`, Edge Functions, RLS remota, secrets, `.env`, outros chamadores `completeAI`.

---

## D. Revisão SECURITY DEFINER

### Metadados (banco `fitcoach_054_r2`, pós-R3)

| Atributo | Valor |
|----------|--------|
| Owner | `postgres` |
| `prosecdef` | `true` |
| `search_path` | `pg_catalog, public` |
| `GRANT EXECUTE` | `authenticated` apenas |
| `PUBLIC` / `anon` | `REVOKE` |
| `authenticated.rolbypassrls` | `false` |
| `postgres.rolbypassrls` | `true` |

**Afirmação explícita:** RLS do **invocador** não protege leituras dentro da função. Isolamento depende de **predicados `user_id = uid` / `student_user_id = uid`** e validação de hint sobre vínculos já do `uid`.

### D.1 Identidade e autorização (C1)

- Identidade: `uid := auth.uid()` apenas.
- Sem `p_user_id` manipulável.
- `p_company_id_hint` não concede acesso a tenant alheio — sempre combinado com `uid`.
- Hint inválido em `student_self`: sem fallback (R1).

### D.2 Isolamento dos SELECTs (C2)

| # | Tabela | Condição de isolamento | `auth.uid()` |
|---|--------|------------------------|--------------|
| 1–4 | `company_memberships` | `m.user_id = uid` (+ `company_id` se hint) | Sim |
| 5–8 | `company_licenses` | `cl.user_id = uid` (+ `company_id` se hint) | Sim |
| 9–10 | `student_academy_links` | `l.student_user_id = uid` | Sim |
| 11 | `academy_subscriptions` | `s.id = v_legacy_sub_id` onde link já filtrado por `uid` | Indireto |

**Não consulta** `companies` diretamente. Não há SELECT que retorne dados de outro usuário se `uid` for o JWT correto.

**R3:** novos SELECTs em `staff_company` mantêm `m.user_id = uid`.

### D.3 Demais controles (C3)

- Sem SQL dinâmico.
- Objetos `public.*` qualificados.
- Parâmetros limitados a intent + hint UUID (sem ampliação de escopo).

### D.4 Legado (C4)

- Links: `student_user_id = uid`, `status = 'active'`.
- Assinatura: só após link único validado; `NOT FOUND` ou `status <> 'active'` → `LEGACY_SUBSCRIPTION_INACTIVE`.
- Sucesso legado: `company_id` NULL.
- Sem fallback B2C quando hint empresarial inválido (R1).

### Riscos residuais

- Owner superuser + regressão futura removendo filtros `uid` (mitigação: harness SQL + revisão staging).
- Mensagem `STAFF_ROLE_NOT_ALLOWED` sem hint com múltiplas memberships só-student retorna primeiro `LIMIT 1` (informativo; ainda nega).

---

## E. Matriz de testes SQL reais

**Ambiente:** PostgreSQL `localhost:5432`, banco `fitcoach_054_r2` (DROP/CREATE + schema harness + migration 054).  
**Harness:** `supabase/tests/resolve_coach_context_054_r2_harness.sql` → `SELECT * FROM test_r2_run_all()`.

| ID | Dados / cenário | Esperado | Obtido | Resultado |
|----|-----------------|----------|--------|-----------|
| 1 | Aluno sem vínculo | `student_b2c` | `student_b2c` | PASS |
| 2 | 1 licença, `student_self` | `student_company` | Co A | PASS |
| 3 | 2 licenças sem hint | `AMBIGUOUS_COMPANY` | idem | PASS |
| 4 | Hint licença válido | OK Co B | idem | PASS |
| 5 | Hint inválido | `LICENSE_NOT_FOUND` | idem | PASS |
| 6 | Licença revogada | `NO_ACTIVE_STUDENT_LICENSE` | idem | PASS |
| 7 | 1 legado | `legacy_b2b_academy` | sub id | PASS |
| 8 | 2 legados | `AMBIGUOUS_LEGACY_ACADEMY` | idem | PASS |
| 9 | Sub legada inativa | `LEGACY_SUBSCRIPTION_INACTIVE` | idem | PASS |
| 10 | Owner + hint | meta + chat | idem | PASS |
| 11 | Admin | meta | idem | PASS |
| 12 | Instructor | só chat | idem | PASS |
| 13 | Personal trainer | só chat | idem | PASS |
| **14** | **Student + `staff_company` + hint** | **`STAFF_ROLE_NOT_ALLOWED`** | **`STAFF_ROLE_NOT_ALLOWED`** | **PASS** |
| 15 | Membership revogada | `MEMBERSHIP_NOT_FOUND` | idem | PASS |
| 16 | Sem auth | `NOT_AUTHENTICATED` | idem | PASS |
| 17 | B2C + `staff_company` | `NO_ACTIVE_MEMBERSHIP` | idem | PASS |
| 18 | Só student, sem hint | `STAFF_ROLE_NOT_ALLOWED` | idem | PASS |
| 19 | Admin hint empresa sem vínculo | `MEMBERSHIP_NOT_FOUND` | idem | PASS |
| 99 | Attacker + hint alheio | `LICENSE_NOT_FOUND` | idem | PASS |

**Total: 20/20 PASS.** Nenhum teste com mock classificado como SQL real.

---

## F. Testes Gateway / BYOK

```text
npm test -- services/coach/__tests__/ services/ai/__tests__/aiContextBuilder.test.ts
              services/ai/__tests__/aiGateway.test.ts services/__tests__/studentAiPolicy.test.ts
→ 5 suites, 52 tests PASS
```

| Requisito | Status |
|-----------|--------|
| RPC antes de `invokeAiWithPolicy` | Comprovado (`GeminiBYOKProvider` + testes gateway) |
| Falha contexto → sem Gemini | `CoachContextError` → `invokeAiWithPolicy` não chamado |
| RPC indisponível sem fallback | `COACH_CONTEXT_RPC_UNAVAILABLE` |
| Hint não impõe tenant | SQL 99 + serviço sem `user_id` cliente |
| BYOK / cotas inalterados | Sem diff em `invokeAiWithPolicy`; `studentAiPolicy` PASS |
| `getAICoachTip` | Não modificado |

**Regressões:** nenhuma.

---

## G. Build e TypeScript

| Verificação | Resultado |
|-------------|-----------|
| `npm run build` | ✓ OK |
| Arquivos alterados nesta fase | Somente `.sql` + doc — sem TS |
| `tsc --noEmit` global | Não reexecutado; dívida pré-existente documentada em R1/R2 (fora do escopo) |
| Erros novos em TS | Nenhum (sem mudanças TS) |

---

## H. Controle de escopo

| Confirmação | Sim/Não |
|-------------|---------|
| SQL apenas em `fitcoach_054_r2` local | **Sim** |
| Hosted / remoto | **Não** |
| Deploy / commit / push | **Não** |
| `invokeAiWithPolicy` | **Não alterado** |
| `GeminiBYOKProvider` | **Não alterado** |
| Edge / RLS remota / secrets / env | **Não** |
| IA-A.5.6 | **Não iniciada** |
| `git status` / `git diff` | **Não disponível** (`git` ausente no PATH do ambiente) |

Arquivos criados/modificados listados na seção C (substitui diff Git).

---

## I. Riscos remanescentes

### Bloqueadores

Nenhum identificado para revisão humana da **implementação local** da 054.

### Ressalvas

- Migration **não aplicada** no Hosted — piloto `completeAI` depende de deploy futuro autorizado.
- Harness usa schema mínimo; políticas 013–015 completas não reproduzidas 1:1.
- D4 (dois staff sem hint) não tem linha dedicada no harness (admin de teste tem uma staff ativa).

### Melhorias futuras (fora R3)

- Teste SQL dedicado D4 com duas `company_memberships` staff.
- Deploy 054 em **staging** com JWT Supabase real antes de produção.

---

## J. Recomendação final

**1 — APROVADO — PRONTO PARA NOVA REVISÃO HUMANA.**

A RPC local atende decisões D1–D5, cenário #14 corrigido, isolamento por `auth.uid()` documentado, e regressão Gateway/BYOK preservada. Decisão de aplicar `054` no Supabase compartilhado permanece **explícita e separada**.

---

*Fase R3 encerrada. Aguardar revisão humana. Não aplicar migration no Hosted nesta etapa.*