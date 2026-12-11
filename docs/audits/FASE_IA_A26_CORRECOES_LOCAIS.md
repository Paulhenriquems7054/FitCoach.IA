# FASE IA-A.2.6 — Correções locais de segurança e regressão BYOK

**Data de execução:** 2025-12-07 (fuso local do operador, UTC-3)  
**Escopo:** exclusivamente repositório local — **sem** SQL Hosted, deploy, secrets ou Gemini real.

---

## A. Escopo

| Item | Valor |
|------|--------|
| Referência de achados | `docs/audits/FASE_IA_A25_AUDITORIA_SEGURANCA_READONLY.md` |
| Implementação base | `docs/audits/FASE_IA_A24_HARDENING_IMPLEMENTACAO_LOCAL.md` |
| Branch / git | Git não disponível no PATH do ambiente de execução — estado inicial não verificado via CLI |
| Hosted | Migrations **030 / 031 / 050 / 051** e Edges **não** aplicadas nem validadas nesta fase |

**Confirmação operacional:** nenhum `supabase db push`, `functions deploy`, DDL/DML remoto, configuração de `AI_CREDENTIALS_ENCRYPTION_KEY`, chamada Gemini paga, Docker/`supabase start`, commit ou push foi executado.

---

## B. Achados corrigidos

### A25-P1-01 — Rate limit incompatível com BYOK

| Campo | Detalhe |
|-------|---------|
| **Causa raiz** | Migration **031** limitava `ai_proxy_rate_limit_consume` a operações Gemini; `byok_upsert` / `byok_validate` retornavam `operation_not_allowed`. |
| **Arquivos** | `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql` |
| **Solução** | Ramo `v_byok` com whitelist explícita; limites próprios (`byok_upsert`: 5/min, `byok_validate`: 15/min) via `_ai_proxy_rate_limit_for_operation`; operações desconhecidas continuam bloqueadas no ramo Gemini. |
| **Justificativa** | Reutilizar a mesma tabela de buckets **sem** bucket `__global__` nem contador `ai_proxy_inflight` evita acoplamento com cotas de proxy e mantém limites BYOK independentes. |
| **Evidência** | Teste estático `studentAiA26Regression.test.ts` (bloco BYOK sem `ai_proxy_inflight`); Edge `ai-byok-credential` continua chamando `consumeAiProxyRateLimit` com `byok_*`. |

### A25-P1-02 — Acúmulo de inflight

| Campo | Detalhe |
|-------|---------|
| **Causa raiz** | BYOK consumia rate limit no modelo Gemini (incremento de `ai_proxy_inflight`) sem `ai_proxy_rate_limit_release` na Edge. |
| **Arquivos** | `051_ia_a26_byok_rate_profile_gate_fix.sql` |
| **Solução** | BYOK retorna após incrementar só `ai_proxy_rate_buckets` da operação — **não** reserva slot inflight; Gemini inalterado (`consume` + `release` no `ai-proxy`). |
| **Justificativa** | Separar concorrência de chamadas longas ao Google de cadastro/validação estrutural de chave; elimina necessidade de `release` em caminho que nunca adquiriu slot. |
| **Evidência** | Mesmo teste estático do ramo `IF v_byok THEN … RETURN allowed true` antes de qualquer `INSERT INTO public.ai_proxy_inflight`. |

### A25-P2-01 — Permissões da RPC interna

| Campo | Detalhe |
|-------|---------|
| **Causa raiz** | `_student_ai_individual_profile_gate` revogava `PUBLIC` mas não explicitamente `anon` / `authenticated`. |
| **Arquivos** | `051_ia_a26_byok_rate_profile_gate_fix.sql` |
| **Solução** | `REVOKE ALL` de `PUBLIC`, `anon` e `authenticated` na função interna; RPC pública `assert_student_ai_individual_profile_only` com `GRANT EXECUTE TO authenticated` (+ `service_role`). |
| **Evidência** | Asserção regexp no teste estático da migration 051. |

### A25-P2-02 — Divergência Developer

| Campo | Detalhe |
|-------|---------|
| **Causa raiz** | Gate SQL não bloqueava `users.role = 'developer'` sem linha em `platform_admin_roles`; TS já bloqueava papéis de plataforma. |
| **Arquivos** | `051_…sql`, `services/studentAiProfile.ts`, `services/invokeAiWithPolicy.ts` |
| **Solução** | SQL: `IF v_saas_role = 'developer'`; TS: `user.role === 'developer'` + bloqueios de plataforma existentes; `access_blocked` negado no SQL e no helper de perfil. |
| **Evidência** | `studentAiA26Regression.test.ts` (matriz de perfis); `studentAiPolicy.test.ts` (developer plataforma). |

### A25-P2-03 — Status vs autorização de uso

| Campo | Detalhe |
|-------|---------|
| **Causa raiz** | `assertStudentAiProfileOnly` usava gate com consentimento (via `assert_student_ai_individual_access` ou equivalente). |
| **Arquivos** | `051_…sql`, `supabase/functions/_shared/student_ai_gate.ts`, `supabase/functions/ai-byok-credential/index.ts` |
| **Solução** | Nova RPC `assert_student_ai_individual_profile_only()`; Edge: `status` e `validate` → perfil só; `upsert` → `assertStudentAiIndividualAccess({ requireByok: false })` (consent obrigatório, BYOK ainda não exigido para cadastro); `revoke` → perfil só; `ai-proxy` inalterado (consent + BYOK). |
| **Evidência** | Leitura de código nas Edges; testes de consentimento em `studentAiHardening.test.ts`. |

### A25-P3-02 (melhoria relacionada) — Login sem limpar UI IA legada

| Campo | Detalhe |
|-------|---------|
| **Arquivos** | `pages/LoginPage.tsx` |
| **Solução** | `clearStudentAiLocalUiState()` nos fluxos de troca de sessão (demo dev, login local com signOut Supabase, limpeza pré-login). |

---

## C. Migrations

| Ordem | Arquivo | Depende de |
|-------|---------|------------|
| 44 | `051_ia_a26_byok_rate_profile_gate_fix.sql` | **031**, **050** |

Documentado em `docs/MIGRATIONS_BILLING_ORDER.md`.

**Nenhuma migration foi aplicada** em banco local nem Hosted nesta fase.

---

## D. Edge Functions

| Arquivo | Alterações / gates |
|---------|-------------------|
| `_shared/student_ai_gate.ts` | `assertStudentAiProfileOnly` → RPC `assert_student_ai_individual_profile_only`; fail-closed em erro RPC. |
| `ai-byok-credential/index.ts` | Matriz de ações (ver tabela); rate `byok_upsert` / `byok_validate`; revoke com gate de perfil; fail-closed em rate limit (503/429). |
| `ai-proxy/index.ts` | Sem alteração nesta fase — continua `assertStudentAiIndividualAccess` + consume/release inflight. |

| Operação | Perfil elegível | Consentimento | BYOK | Rate limit |
|----------|----------------:|--------------:|-----:|------------|
| `status` | Sim | Não | Não | Não |
| `validate` (estrutural) | Sim | Não | Não | `byok_validate` |
| `upsert` | Sim | Sim (`requireByok: false`) | Não no gate | `byok_upsert` |
| `revoke` | Sim | Não | N/A | Não |
| `ai-proxy` | Sim | Sim | Sim | Gemini + inflight |

Credencial: identidade JWT; chave não retornada ao cliente; validação estrutural sem chamada Google (inalterado).

---

## E. Testes

### Suítes IA/BYOK executadas (PASS)

| Suíte | Cenários principais | Resultado |
|-------|---------------------|-----------|
| `studentAiPolicy.test.ts` | Política, perfil, mapeamento erros | PASS |
| `studentAiHardening.test.ts` | Opt-in/out, consent-first, revoke BYOK, structural key | PASS |
| `studentAiA26Regression.test.ts` | Matriz perfis, contrato SQL 051, RPC fail-closed | PASS (após ajuste asserção BYOK) |
| `aiGatewayService.test.ts` | Gateway mock, sem Gemini real | PASS |
| `byokErrors.test.ts` / `byokRedact.test.ts` | Sanitização | PASS |

**Total nas suítes acima:** 40 testes — **aprovados** (execução focal 2025-12-07).

### `npm test` (projeto inteiro)

| Resultado | Detalhe |
|-----------|---------|
| Parcial | 310 testes; **2 falhas pré-existentes** (`promotionalRemoved.test.ts`, `Button.test.tsx` — variant secondary); não atribuídas à IA-A.2.6. |
| `studentAiA26Regression` | Falhou na 1ª execução completa por mock/logger/path — corrigido antes do fechamento da fase. |

### Build

| Comando | Resultado |
|---------|-----------|
| `npm run build` | **Aprovado** (~1m48s); aviso pré-existente `platformProvisionService.ts` duplicate key `rpc_not_deployed`. |

### Não executados / limitações

| Item | Motivo |
|------|--------|
| Typecheck global (`tsc --noEmit`) | Dívida conhecida no repositório (AGENTS.md) — não reexecutado integralmente nesta fase. |
| Lint | Não executado como gate separado. |
| Testes Deno das Edges | Sem harness no repo; validação por inspeção + SQL estático. |
| Rate limit / inflight em Postgres real | Sem Supabase local/Hosted autorizado. |
| Matriz E2E Edge HTTP | Apenas contrato de código e mocks TS. |

### Checklist de regressão (rastreio)

| # | Requisito | Cobertura |
|---|-----------|-----------|
| 1–5 | Exclusividade aluno / developer / compostos / anon / access_blocked | Matriz TS + SQL |
| 6–8 | Consent + BYOK para uso; status sem consent | Edge + RPC 050/051 + hardening |
| 9 | Status de terceiros | Edge ignora `userId` body |
| 10–11 | Revogação consent-first | `studentAiHardening.test.ts` |
| 12–14 | Rate BYOK + Gemini | SQL 051 + Edge |
| 15–16 | Inflight BYOK | SQL (sem inflight no ramo BYOK) |
| 17 | RPC fail-closed | `studentAiA26Regression` |
| 18–20 | Sem chave global / sem Gemini real / sem cotas B2B | `aiGatewayService` mocks; sem alteração em `academiaLimits` |

---

## F. Pendências

- Aplicação e grants efetivos de **030–051** no Supabase Hosted.
- Deploy e secrets (`AI_CREDENTIALS_ENCRYPTION_KEY`) nas Edges Hosted.
- Testes de integração Postgres (rate limit concorrente, grants `EXECUTE` reais).
- E2E browser com JWT de teste.
- Rotação AES BYOK.
- Validação de chave junto ao Google (fora de escopo BYOK estrutural).
- Aprovação jurídica dos termos de consentimento.
- Correção das falhas Jest em `promotionalRemoved` e `Button` (pré-existentes).

---

## G. Estado final

| Dimensão | Classificação |
|----------|----------------|
| Correções no repositório local | **Concluídas** (P1/P2 da A25 + P3-02 Login) |
| Testes locais (IA/BYOK) | **Aprovados** |
| Testes locais (projeto inteiro) | **Parciais** (2 falhas pré-existentes) |
| Build | **Aprovado** |
| Migrations locais | **Criadas** (`051`) |
| Migrations Hosted | **Não verificadas** |
| Edge Functions Hosted | **Não verificadas** |
| Secret de criptografia Hosted | **Não verificado** |
| Staging | **Não autorizado / não executado** |
| Produção | **Não validada** |

---

## Arquivos criados ou modificados (resumo)

**Criados:** `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql`, `services/__tests__/studentAiA26Regression.test.ts`, este relatório.

**Modificados:** `supabase/functions/_shared/student_ai_gate.ts`, `supabase/functions/ai-byok-credential/index.ts`, `services/studentAiProfile.ts`, `services/invokeAiWithPolicy.ts`, `pages/LoginPage.tsx`, `docs/MIGRATIONS_BILLING_ORDER.md`.