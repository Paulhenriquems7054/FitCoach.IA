# FASE IA-A.5.5-R2 — Validação SQL e segurança do resolvedor de contexto

**Data:** 2025-12-14  
**Objeto:** `supabase/migrations/054_resolve_coach_context.sql` (pós-R1)  
**Decisões D1–D5:** tratadas como aprovadas (sem alteração nesta fase).

**Não executado:** deploy, SQL no Supabase Hosted, commit/push, IA-A.5.6.

---

## 1. Conclusão executiva

| Veredito | **APROVADO COM RESSALVAS** |
|----------|---------------------------|
| SQL local 054 | Comportamento alinhado a D1–D5 nos cenários testados, com **1 ressalva semântica** em `staff_company` (cenário 14). |
| Segurança | Isolamento por `auth.uid()` + ausência de `p_user_id`; EXECUTE só `authenticated`; **RLS do invocador não se aplica dentro do DEFINER**. |
| Gateway / BYOK | Testes Jest comprovam ordem RPC → BYOK e falha fechada; mocks (não substituem SQL). |

---

## 2. Ambiente utilizado

| Item | Valor |
|------|--------|
| PostgreSQL | `localhost:5432` (`psql` 18, usuário `postgres`) |
| Supabase local (`54322`) | **Indisponível** (connection refused) |
| Banco isolado | `fitcoach_054_r2` (DROP/CREATE por sessão de teste) |
| Harness | `supabase/tests/resolve_coach_context_054_r2_harness.sql` |
| Migration aplicada | `supabase/migrations/054_resolve_coach_context.sql` (somente no banco isolado) |
| JWT simulado | `set_config('request.jwt.claim.sub', …)` + `SET ROLE authenticated` |
| `auth.uid()` | Stub compatível com `coupon_023b3_bootstrap.sql` |

---

## 3. Inspeção estática do SQL (054)

### 3.1 Assinatura e retorno

- **Função:** `public.resolve_coach_context(p_intent TEXT DEFAULT 'student_self', p_company_id_hint UUID DEFAULT NULL)`
- **Retorno:** `JSONB` com contrato `ok` + `code` + campos de contexto ou erro.
- **Volatilidade:** `STABLE` (somente leitura).
- **Sem** parâmetro de identidade manipulável — `uid := auth.uid()` (L19).

### 3.2 Branches (ordem de avaliação)

1. `NOT_AUTHENTICATED` se `uid IS NULL`.
2. Detecção opcional de tabelas (`to_regclass`) — degradação segura se schema parcial.
3. `personal_client` / `student_personal_trainer` → `PERSONAL_CLIENT_LINK_NOT_PROVEN`.
4. **`staff_company`** — memberships ativas; hint ou única empresa staff; papéis `v_staff_roles`; `permitted_actions`.
5. **`student_company`** — licenças aluno ativas; hint ou única licença; ambiguidade.
6. Intents desconhecidos → `INVALID_INTENT`.
7. **`student_self`** — hint estrito (licença ou `LICENSE_NOT_FOUND`); 0/1/N licenças (D1); legado; B2C.
8. Fallback **`student_b2c`**.

### 3.3 Filtros `auth.uid()`

Todas as leituras em `company_licenses`, `company_memberships` e `student_academy_links` incluem `user_id` / `student_user_id = uid`.  
**Hint não substitui identidade:** só restringe empresa entre vínculos **já pertencentes** ao `uid`.

### 3.4 Legado

- Contagem de links `active` → `AMBIGUOUS_LEGACY_ACADEMY` se **> 1** (D3).
- Se `academy_subscriptions` existe e `academy_subscription_id` não nulo: exige linha com `status = 'active'`; senão `LEGACY_SUBSCRIPTION_INACTIVE`.
- Sucesso: `company_id` **NULL** (sem fusão MT).

### 3.5 NULL e ambiguidades

| Caso | Código |
|------|--------|
| Múltiplas licenças MT sem hint | `AMBIGUOUS_COMPANY` |
| Hint sem licença | `LICENSE_NOT_FOUND` |
| Hint com tabela `company_licenses` ausente | `LICENSE_TABLE_UNAVAILABLE` |
| Múltiplos staff sem hint | `AMBIGUOUS_COMPANY` (D4) |

`seat_role` student: `(seat_role IS NULL OR seat_role = 'student')` — compatível com backfill 023.

### 3.6 Staff e permissões (D2, D5)

- Papéis: `owner`, `admin`, `instructor`, `personal_trainer` (CHECK 040).
- `coach.view_company_students_meta` apenas `owner` / `admin`.
- `instructor` e `personal_trainer`: só `coach.chat`.

### 3.7 Hardening

| Controle | Presente |
|----------|----------|
| `SECURITY DEFINER` | Sim |
| `SET search_path = pg_catalog, public` | Sim |
| Objetos qualificados `public.*` | Sim |
| `REVOKE ALL` PUBLIC/anon | Sim |
| `GRANT EXECUTE` → `authenticated` | Sim |
| `anon` negado | Sim |

---

## 4. Testes reais PostgreSQL (matriz R2)

Comando reprodutível (PowerShell):

```powershell
# Schema (parte inicial do harness) → 054 → fixtures + SELECT test_r2_run_all()
# Ver automação em sessão R2 (split no marcador "-- Fixtures").
```

| # | Cenário | Esperado | Resultado | `ok` |
|---|---------|----------|-----------|------|
| 1 | Aluno B2C | `student_b2c` | `student_b2c` | ✓ |
| 2 | Uma licença (`student_self`, D1) | `student_company` | `company_id` Co A | ✓ |
| 3 | Duas licenças sem hint | `AMBIGUOUS_COMPANY` | `AMBIGUOUS_COMPANY` | ✓ |
| 4 | Hint válido | OK + empresa | Co B | ✓ |
| 5 | Hint inválido | `LICENSE_NOT_FOUND` | `LICENSE_NOT_FOUND` | ✓ |
| 6 | Licença revogada | `NO_ACTIVE_STUDENT_LICENSE` | idem | ✓ |
| 7 | Um vínculo legado | `legacy_b2b_academy` | sub id presente | ✓ |
| 8 | Múltiplos legados (D3) | `AMBIGUOUS_LEGACY_ACADEMY` | idem | ✓ |
| 9 | Assinatura legada inativa | `LEGACY_SUBSCRIPTION_INACTIVE` | idem | ✓ |
| 10 | Owner (D5) | meta + chat | `coach.view_company_students_meta` | ✓ |
| 11 | Admin | meta + chat | role `admin` | ✓ |
| 12 | Instructor (D5) | só chat | sem meta | ✓ |
| 13 | Personal trainer | só chat | role OK | ✓ |
| 14 | Papel `student` em `staff_company` | **Esperado R1:** `STAFF_ROLE_NOT_ALLOWED` | **`NO_ACTIVE_MEMBERSHIP`** | ✗ |
| 15 | Membership revogada | `MEMBERSHIP_NOT_FOUND` | idem | ✓ |
| 16 | Sem JWT (`auth.uid()` null) | `NOT_AUTHENTICATED` | idem | ✓ |
| 99 | Isolamento (attacker + hint alheio) | `LICENSE_NOT_FOUND` | idem | ✓ |

**16/17** cenários funcionais passaram; **cenário 14** documenta ressalva (abaixo).

### 4.1 Ressalva técnica — cenário 14

Usuário com **apenas** membership `student` (sem linha staff) chamando `staff_company` com hint da mesma empresa:

- O `COUNT` inicial (L64–69) considera só papéis staff → **0** → retorna `NO_ACTIVE_MEMBERSHIP` **antes** de validar que existe membership `student` e negar com `STAFF_ROLE_NOT_ALLOWED`.

**Impacto:** mensagem de erro menos precisa; **não** há escalada de privilégio (não retorna `ok: true`).  
Se o usuário tiver staff em outra empresa e hint em empresa onde é só `student`, o fluxo chega a `STAFF_ROLE_NOT_ALLOWED` (L109) — comportamento correto.

**Correção opcional (futura, fora R2):** com hint, resolver membership ativa independente do papel antes do contagem staff-only.

---

## 5. Evidências de isolamento

- **Teste 99:** usuário `attacker` com hint da empresa Co A (licença de outro aluno) → `LICENSE_NOT_FOUND`; `user_id` na resposta permanece o do JWT stub.
- **Sem parâmetro `user_id`** na RPC — cliente Supabase não pode impersonar.
- Leituras sempre correlacionadas a `uid := auth.uid()`.

---

## 6. Auditoria SECURITY DEFINER

### 6.1 Metadados medidos no banco isolado

| Atributo | Valor |
|----------|--------|
| Owner | `postgres` |
| `prosecdef` | `true` |
| `authenticated.rolbypassrls` | `false` |
| `postgres.rolbypassrls` | `true` |

### 6.2 Como o isolamento é garantido (e o que não é garantido)

**Não é garantido:** que políticas RLS do papel `authenticated` filtrem linhas **dentro** da função. O owner `postgres` executa com privilégios elevados e **ignora RLS** nas tabelas consultadas.

**É garantido (por desenho):**

1. Predicados explícitos `… user_id = uid` / `student_user_id = uid` em cada query.
2. Hint validado apenas como subconjunto dos vínculos do `uid`.
3. Nenhum `SELECT` expõe colunas sensíveis legadas (ex.: `activation_code` não lida).
4. `EXECUTE` negado a `anon` e PUBLIC.

### 6.3 RLS nas tabelas (harness / produção)

| Tabela | RLS harness | Nota produção |
|--------|-------------|---------------|
| `company_licenses` | SELECT own | 023 revoga DML cliente; SELECT own típico |
| `company_memberships` | SELECT own | 040 |
| `student_academy_links` | SELECT own | **015** revoga SELECT `authenticated` — leitura legado depende de RPCs DEFINER |
| `academy_subscriptions` | ENABLE, sem policy SELECT no harness | 013 políticas restritivas; DEFINER lê `status` por id do link do aluno |

**Risco residual:** regressão futura que remova filtros `uid` no corpo da função — mitigação: testes SQL + revisão de migration.

---

## 7. Integração Gateway (sem alterar BYOK)

Suíte executada:

```text
npm test -- services/coach/__tests__/ services/ai/__tests__/aiContextBuilder.test.ts
  services/ai/__tests__/aiGateway.test.ts services/__tests__/studentAiPolicy.test.ts
→ 5 suites, 52 testes passed
```

| Requisito | Evidência |
|-----------|-----------|
| RPC antes do Gemini | `GeminiBYOKProvider.complete` chama `resolveAIContextAuthorized` antes de `invokeAiWithPolicy` |
| Erro RPC interrompe geração | `aiGateway.test.ts` — `LICENSE_NOT_FOUND` → `invokeAiWithPolicy` **not** called |
| RPC indisponível sem fallback de contexto | `resolveCoachContextService` lança `COACH_CONTEXT_RPC_UNAVAILABLE`; sem `validateAIContextScope` no provider |
| Resposta inválida | `mapRpcPayload` → erro; testes 17–18 (mock) |
| Nova resolução por request | Sem cache no serviço |
| `getAICoachTip` | Inalterado; `student_personal` → intent `student_self`; compatível com D1 |
| BYOK / cotas | `invokeAiWithPolicy` mockado mas não modificado; `studentAiPolicy.test.ts` passa |

**Limitação:** integração Gateway comprovada por **mocks Jest**, não pelo banco `fitcoach_054_r2`.

---

## 8. Limitações da fase

1. Schema de teste **minificado** (não replica todas as policies 013–015/023).
2. Supabase Auth/JWT real não usado — stub `request.jwt.claim.sub`.
3. Cenário 14 com código de erro divergente do naming R1.
4. D4 (dois staff sem hint) não exercitado no harness (admin de teste tem uma única membership staff ativa).
5. Migration **054 não aplicada** no Hosted (conforme restrição).

---

## 9. Riscos residuais

| Risco | Severidade | Mitigação sugerida |
|-------|------------|-------------------|
| DEFINER + owner superuser | Média | Manter filtros `uid`; auditoria em staging pós-deploy |
| `staff_company` + só membership student | Baixa | Ajuste SQL opcional (mensagem `STAFF_ROLE_NOT_ALLOWED`) |
| Hosted sem migration 054 | Operacional | Piloto `completeAI` falhará RPC até deploy autorizado |
| Índice único legado 1 active/aluno | Baixa | `AMBIGUOUS_LEGACY_ACADEMY` protege dados inconsistentes |

---

## 10. Artefatos

| Arquivo | Função |
|---------|--------|
| `supabase/migrations/054_resolve_coach_context.sql` | Objeto validado (**sem edição R2**) |
| `supabase/tests/resolve_coach_context_054_r2_harness.sql` | Harness + `test_r2_run_all()` |
| `docs/audits/FASE_IA_A5_5_R1_REVISAO_CORRETIVA.md` | Base R1 |

---

## 11. Encerramento

Validação R2 concluída localmente. **Nenhuma operação remota** foi realizada.  
Aguardar revisão humana antes de aplicar 054 em staging/Hosted.

**Veredito final: APROVADO COM RESSALVAS** (cenário 14 + cobertura D4 parcial no harness).