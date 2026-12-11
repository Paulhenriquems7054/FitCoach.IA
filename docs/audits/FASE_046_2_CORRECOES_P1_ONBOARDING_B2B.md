# FASE 046.2 — Correções P1 do onboarding B2B

**Projeto:** FitCoach.IA  
**Data:** 2025-12-03  
**Escopo:** repositório local — **sem** SQL/DML no Hosted, deploy, commit ou push

---

## 1. Diagnóstico dos três riscos (046.1)

| Risco P1 | Situação antes (027) | Correção (028 + app) |
|----------|----------------------|----------------------|
| E-mail não confirmado | Claim permitido com qualquer sessão Auth | `email_confirmed_at IS NOT NULL` em `redeem_master_code`; erro `email_not_confirmed` |
| Brute force `master_code` | Sem rate limit dedicado | Tabela `master_claim_attempts` + limites server-side |
| Multi-academia / `gym_id` | `_redeem_master_code_apply` sobrescrevia ponteiros legacy | Preserva `gym_id`/`tenant_role` quando há aluno ativo em **outra** empresa; staff via `company_memberships` |

---

## 2. Arquivos alterados

| Arquivo | Alteração |
|---------|-----------|
| `supabase/migrations/028_master_claim_p1_hardening.sql` | **Criado** — P1 completo no Postgres |
| `services/claimAcademyService.ts` | Erros `email_not_confirmed`, `rate_limited` |
| `services/__tests__/claimAcademyService.test.ts` | Casos P1 ampliados |
| `utils/masterClaimLegacyContext.ts` | **Criado** — espelho testável da regra `v_preserve_legacy` |
| `services/__tests__/masterClaimLegacyContext.test.ts` | Testes aluno A + dono B |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada 028 |

**Não alterados:** Cakto, Stripe, webhooks, `preview`/`redeem` join, provisionamento 027 (salvo dependência de ordem).

---

## 3. Migrations locais

| Ordem | Arquivo | Aplicar após |
|-------|---------|--------------|
| 21 | `027_owner_claim_and_provision_commercial.sql` | 026 |
| 22 | `028_master_claim_p1_hardening.sql` | **027** |

**Hosted documentado:** 026 aplicada; **027 e 028 ainda não** (nesta fase). Staging recomendado: **026 → 027 → 028** em sequência.

---

## 4. Estratégia de rate limit

- Tabela: `public.master_claim_attempts` (sem armazenar código; só `outcome` + `company_id` opcional).
- Funções internas: `log_master_claim_attempt`, `master_claim_rate_limited`, `master_claim_company_rate_limited` — **sem GRANT** a `authenticated`.
- Limites (constantes na migration, comentário na tabela):
  - **15** tentativas / **15** minutos por `actor_user_id` (global antes e depois de resolver empresa).
  - **8** tentativas / **15** minutos por (`actor_user_id`, `company_id`) após `FOR UPDATE` da academia.
- Resposta: `rate_limited` (UI: mensagem genérica).
- Código inválido: `invalid_code` unificado (sem distinguir empresa).
- Concorrência: contagem após lock na linha `companies`; inserções de log serializam por transação RPC.

---

## 5. Estratégia de preservação de vínculos

Em `_redeem_master_code_apply` (028):

1. `v_preserve_legacy := true` se existir `company_licenses` ativa `student` em empresa **≠** claim, **ou** `company_memberships` `student` ativa em outra empresa.
2. `company_memberships`: upsert `owner` na empresa claimada (fonte de staff para `get_user_company_links` / `canAccessCompanyAsStaffAt`).
3. `users.gym_id` / `academy_id` / `academias_id`: mantidos se `v_preserve_legacy` e ponteiro atual ≠ empresa claimada; senão atualizados para a claimada.
4. `tenant_role` / `is_gym_managed`: preservados se `v_preserve_legacy`; senão `admin_academy` / `true`.
5. Bloqueio: usuário com membership `owner`/`admin` **ativa** em **outra** empresa não pode claim adicional (`owner_already_claimed`).

**Não alterado:** `student_academy_links` (legado 013); licenças de aluno não são removidas no claim.

**Campos legados** mantidos; telas modernas devem priorizar `ActiveCompanyContext` + RPC `get_user_company_links`.

---

## 6. Testes executados

| Suíte | Resultado |
|-------|-----------|
| `claimAcademyService.test.ts` | **PASS** (incl. email_not_confirmed, rate_limited, owner_already_claimed) |
| `masterClaimLegacyContext.test.ts` | **PASS** |
| `platformProvisionService.test.ts` | **PASS** |
| `joinCodeService.test.ts` | **PASS** |
| `components/ui/*.test.tsx` | FAIL pré-existente (`React.act`) |
| `npm run build` | **PASS** |

**Lacunas remanescentes (aceitas nesta fase):**

- Concorrência real dois claims (teste SQL integrado) — não automatizado no Jest.
- E-mail confirmado no RPC — coberto só por contrato JSON + migration; sem Postgres local.

---

## 7. Riscos remanescentes

| Risco | Nível |
|-------|-------|
| Telas que ignoram `ActiveCompanyContext` e usam só `user.gymId` podem abrir tenant errado para híbrido aluno+dono | MÉDIO |
| `provision_failed.detail` com `SQLERRM` (027) | BAIXO (Super Admin) |
| Rate limit por IP não implementado (só por `auth.uid()`) | BAIXO |
| Hosted com 026 apenas: frontend 046.2 depende de 027+028 para comportamento P1 | **ALTO até apply** |

---

## 8. Compatibilidade esperada com Hosted após 026

| Estado Hosted | Comportamento claim |
|---------------|---------------------|
| Só **026** | `redeem_master_code` ≈ **023b**; sem P1 |
| **026 + 027** | JSONB + comercial; **sem** e-mail confirmado / rate limit / preserve até **028** |
| **026 + 027 + 028** | Pacote P1 completo alinhado ao frontend atual |

Provisionamento: comercial correto só após **027**. P1 do claim só após **028**.

---

## 9. Dependências para apply futuro

1. Backup / staging.
2. SQL Editor: `027` inteiro, depois `028` inteiro (ou script concatenado documentado).
3. Validar READ-ONLY (046.1 seção L): ACL `_redeem_master_code_apply`, corpo `redeem_master_code`, tabela `master_claim_attempts`.
4. Teste manual: conta com e-mail **não** confirmado → `email_not_confirmed`; claim válido; aluno em A + claim B → `gym_id` permanece A; staff em B via seletor/membership.

---

## 10. Declaração

- Nenhuma operação no Supabase Hosted nesta fase.
- **027 não declarada pronta para produção** sem validação em staging com **028**.
- Fase 047 **não iniciada**.

**Aguardando avaliação.**