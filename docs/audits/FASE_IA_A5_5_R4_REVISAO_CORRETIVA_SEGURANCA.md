# FASE IA-A.5.5-R4 — Correção fail-closed da assinatura legada e cobertura D4

**Data:** 2025-12-15  
**Migration:** `054_resolve_coach_context.sql`  
**Veredito:** **APROVADA** (critérios da seção 11 atendidos no ambiente local isolado).

**Não executado:** Supabase Hosted, SQL remoto, deploy, commit, push, IA-A.5.6.

---

## 1. Objetivo e escopo

Correção pontual fail-closed para `legacy_b2b_academy`, testes D4 (duas memberships staff), regressão SQL/Jest/build e revisão de segurança. Sem alteração de Gateway, BYOK, RLS remota ou Edge Functions.

---

## 2. Arquivos alterados

| Arquivo | Alteração |
|---------|-----------|
| `supabase/migrations/054_resolve_coach_context.sql` | Validação legada obrigatória (R4) |
| `supabase/tests/resolve_coach_context_054_r2_harness.sql` | Usuário `dual_staff`, D4 (30–32), legado R4 (40–41) |
| `docs/audits/FASE_IA_A5_5_R4_REVISAO_CORRETIVA_SEGURANCA.md` | Este relatório |

---

## 3. Inspeção migrations 013–014 e 012b

### 3.1 `student_academy_links` (012b L46–56)

| Atributo | Valor |
|----------|--------|
| `academy_subscription_id` | `UUID NOT NULL` |
| FK | `REFERENCES public.academy_subscriptions(id) ON DELETE CASCADE` |
| `status` | CHECK (`active`, `blocked`, `expired`) |
| Índice | `idx_student_academy_links_one_active` — um `active` por `student_user_id` (012b; 013 recria `idx_student_academy_one_active`) |

### 3.2 `academy_subscriptions` (012b L23–37)

| Atributo | Valor |
|----------|--------|
| `status` | `TEXT NOT NULL DEFAULT 'active'` (sem CHECK rígido no baseline; valores usados incluem `cancelled` no harness) |
| RLS 013 | Policy `academy_subscriptions_select_linked_student` (SELECT para aluno vinculado) |
| RLS 014 | Remove SELECT direto amplo ao cliente; endurecimento adicional |

### 3.3 Compatibilidade harness

O harness replica `NOT NULL` + FK do 012b. **Estados estruturalmente impossíveis em produção:**

- `academy_subscription_id` NULL em link ativo (NOT NULL).
- Link ativo apontando para `id` inexistente com FK ativa (FK bloqueia DELETE da assinatura referenciada).

**Estados negativos testáveis:** assinatura `status <> 'active'` (teste 9); assinatura ausente com FK removida (teste 40); tabela `academy_subscriptions` ausente com links mantidos (teste 41, simula schema parcial).

---

## 4. Estrutura real e risco pré-R4

Condição pré-R4:

```sql
IF v_has_academy_sub AND v_legacy_sub_id IS NOT NULL THEN ... END IF;
-- sucesso legacy sem validar assinatura
```

Permitia `legacy_b2b_academy` quando a tabela não existia ou validação era omitida.

---

## 5. Correção na migration 054 (R4)

Após selecionar vínculo legado único do `uid`, **sempre**:

1. Se `NOT v_has_academy_sub` → `LEGACY_SUBSCRIPTION_INACTIVE` (`reason: subscription_table_unavailable`).
2. Se `v_legacy_sub_id IS NULL` → `LEGACY_SUBSCRIPTION_INACTIVE` (`subscription_id_missing`) — defensivo; 012b é NOT NULL.
3. `SELECT status` em `academy_subscriptions` por `id` do link.
4. `NOT FOUND` → `subscription_missing`.
5. `status IS DISTINCT FROM 'active'` → `LEGACY_SUBSCRIPTION_INACTIVE` + `subscription_status`.
6. Só então `ok: true`, `context_kind: legacy_b2b_academy`.

Intents `student_self` (regras MT/legado/B2C), `student_company`, `staff_company` **não alterados** além do bloco legado.

---

## 6. Testes negativos assinatura legada

| ID | Cenário | Esperado | Obtido | PASS |
|----|---------|----------|--------|------|
| 7 | Assinatura ativa | `legacy_b2b_academy` | sub `2000…001` | ✓ |
| 9 | Status `cancelled` | `LEGACY_SUBSCRIPTION_INACTIVE` | idem | ✓ |
| 40 | FK removida + DELETE assinatura (órfão) | `ok=false`, `subscription_missing` | idem | ✓ |
| 41 | DROP `academy_subscriptions` (sem CASCADE), link mantido | `subscription_table_unavailable` | idem | ✓ |
| — | `subscription_id` NULL | Impossível com NOT NULL 012b | Documentado | N/A |

---

## 7. Testes D4

Usuário `00000000-0000-4000-8000-000000000020`: **admin** Co A + **instructor** Co B.

| ID | Cenário | Esperado | Obtido | PASS |
|----|---------|----------|--------|------|
| 30 | `staff_company` sem hint | `AMBIGUOUS_COMPANY` | idem | ✓ |
| 31 | Hint Co A | `ok`, role `admin`, meta staff | idem | ✓ |
| 32 | Hint Co C (sem vínculo) | `MEMBERSHIP_NOT_FOUND` | idem | ✓ |

---

## 8. Regressão SQL integral

**Banco:** `fitcoach_054_r2` @ `localhost:5432` (DROP/CREATE por execução).  
**Harness:** `supabase/tests/resolve_coach_context_054_r2_harness.sql` → `test_r2_run_all()`.

| Métrica | Valor |
|---------|--------|
| Total executado | **25** cenários |
| Aprovados | **25** |
| Reprovados | **0** |
| SQL remoto | **Nenhum** |

Matriz completa: cenários R2/R3 (1–19, 99), D4 (30–32), legado R4 (40–41), mais 16 NOT_AUTHENTICATED — todos `ok=t` na última execução R4.

---

## 9. Jest (52 testes)

```text
npm test -- services/coach/__tests__/ services/ai/__tests__/aiContextBuilder.test.ts
              services/ai/__tests__/aiGateway.test.ts services/__tests__/studentAiPolicy.test.ts
→ 5 suites, 52 passed
```

Sem alteração em `invokeAiWithPolicy`, `GeminiBYOKProvider` ou testes forçados.

---

## 10. Build

```text
npm run build → ✓ OK (Vite)
```

---

## 11. Revisão de segurança (054 pós-R4)

| Controle | Status |
|----------|--------|
| `SECURITY DEFINER` + `search_path = pg_catalog, public` | Mantido |
| Identidade só `auth.uid()` | Mantido |
| SELECTs com `user_id` / `student_user_id = uid` | Mantido |
| Hint validado sobre vínculos do `uid` | Mantido |
| Legado fail-closed | **Reforçado R4** |
| Sem fallback em hint inválido / assinatura não comprovada | Mantido |
| `REVOKE` PUBLIC/anon; `GRANT EXECUTE` authenticated | Mantido |
| SQL dinâmico | Ausente |

Owner local: `postgres` (`rolbypassrls=true`). **Hosted não validado.**

---

## 12. Limitações do harness

- Schema mínimo; RLS 014 completa não reproduzida.
- Testes 40–41 alteram FK/tabela ao final da suíte (simulação, não produção).
- `subscription_id` NULL não inserível com esquema 012b.

---

## 13–14. Confirmações

| Item | Status |
|------|--------|
| Alterações no Hosted | **Não** |
| Deploy / commit / push | **Não** |
| Gateway / BYOK / Edges | **Não alterados** |

---

## 15. Pendências remanescentes

1. Aplicar **054** no projeto Supabase compartilhado — **decisão humana separada** (dev+prod no mesmo projeto).
2. Validar owner/grants da função no Hosted antes de deploy.
3. Nenhuma falha crítica aberta da R4 local.

---

## Resumo executivo

A RPC nega `legacy_b2b_academy` quando não comprova tabela de assinaturas, referência e `status = 'active'`. D4 coberto. **25/25** SQL + **52** Jest + build OK.

**Relatório:** `docs/audits/FASE_IA_A5_5_R4_REVISAO_CORRETIVA_SEGURANCA.md`

Aguardar revisão humana. **Não iniciar IA-A.5.6. Não aplicar 054 no Hosted nesta etapa.**