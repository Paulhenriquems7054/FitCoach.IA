# FASE 046.4 — Correções de segurança e consistência para staging

**Projeto:** FitCoach.IA  
**Data:** 2025-12-03  
**Escopo:** repositório local — sem SQL/DML no Hosted, deploy, commit ou push

---

## 1. Diagnóstico dos riscos (ref. 046.3)

| Risco | Nível | Tratamento 046.4 |
|-------|-------|------------------|
| TOCTOU rate limit (`COUNT` + `INSERT` separados) | MÉDIO | `pg_advisory_xact_lock` + reserva de linha `master_pending` na mesma transação RPC |
| Crescimento ilimitado `master_claim_attempts` | BAIXO | `purge_master_claim_attempts()` + índice `created_at` |
| Enumeração (`email_mismatch`, `owner_already_claimed`, etc.) | MÉDIO | Cliente recebe só `invalid_code` (exceto `rate_limited`, `not_authenticated`, sucesso/`already_owner`) |
| Bloqueio admin staff em outra academia | MÉDIO (produto) | Bloqueio restrito a **outro `companies.owner_id`**, não membership `admin` |
| PT/professor perde `gym_id`/`tenant_role` | MÉDIO | `v_preserve_legacy` estendido (membership profissional + `tenant_role` PT) |
| `provision_failed.detail` = SQLERRM | BAIXO | Removido na 027 + reforço na 029 |
| `duplicate_email` com `company_id` | BAIXO | Removido da resposta RPC |

---

## 2. Arquivos alterados

| Arquivo | Alteração |
|---------|-----------|
| `supabase/migrations/027_owner_claim_and_provision_commercial.sql` | `duplicate_email` sem `company_id`; `provision_failed` sem `SQLERRM` |
| `supabase/migrations/029_master_claim_staging_hardening.sql` | **Novo** — rate limit transacional, purge, claim anti-enumeração, apply profissional, provision idempotente |
| `services/claimAcademyService.ts` | Mapeamento anti-enumeração; mensagem genérica única para negações |
| `services/platformProvisionService.ts` | Ignora `detail` legado no cliente |
| `utils/masterClaimLegacyContext.ts` | Regras profissionais + segundo ownership |
| `utils/masterClaimRateLimit.ts` | **Novo** — modelo de janela para testes |
| `services/__tests__/claimAcademyService.test.ts` | Genericidade e RPC |
| `services/__tests__/masterClaimLegacyContext.test.ts` | PT, professor, ownership |
| `services/__tests__/masterClaimRateLimit.test.ts` | **Novo** — limites e purge lógico |
| `services/__tests__/platformProvisionService.test.ts` | Sem vazamento de `detail` |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada **029** |

**Preservado:** join code, webhooks, cupons 042, Cakto/Stripe inalterados nas migrations desta fase.

---

## 3. Estratégia transacional do rate limit

1. **`pg_advisory_xact_lock(424601, hashtext(uid::text))`** — serializa todas as RPCs `redeem_master_code` por usuário até o fim da transação.
2. **`_master_claim_reserve_attempt(uid, company_id?, exclude_attempt_id?)`** — conta na janela de 15 minutos; respeita exclusão da tentativa corrente na checagem por academia.
3. **Reserva imediata:** após passar no limite global, `INSERT` com `outcome = 'master_pending'`; no retorno, `UPDATE` para o outcome interno (`master_email_mismatch`, etc.).
4. **Limite por academia:** após `FOR UPDATE` da empresa, nova checagem com `company_id` antes de associar a tentativa.
5. Constantes: **15/15 min** global, **8/15 min** por (`user_id`, `company_id`).

Funções antigas `master_claim_rate_limited` / `master_claim_company_rate_limited` permanecem revogadas (substituídas); corpo legado da 028 obsoleto após apply da 029.

---

## 4. Estratégia de retenção

| Item | Valor |
|------|--------|
| Função | `public.purge_master_claim_attempts(p_older_than_days DEFAULT 90, p_safety_margin_minutes DEFAULT 20)` |
| Autorização | `GRANT EXECUTE` **somente** `service_role`; REVOKE anon/authenticated |
| Regra | Apaga apenas `created_at` anterior ao corte **e** fora da margem de segurança (≥ 20 min, acima da janela de 15 min) |
| Operação futura | Job manual/cron com service_role (não criado nesta fase) |
| Índice | `idx_master_claim_attempts_created_at` |

---

## 5. Regras de papéis profissionais

**Preservação (`_redeem_master_code_apply`):** `v_preserve_legacy` verdadeiro se:

- aluno ativo (`company_licenses` ou `company_memberships.student`) em outra empresa; **ou**
- membership ativa `instructor` / `personal_trainer` / `admin` em outra empresa; **ou**
- `users.tenant_role` ∈ (`personal`, `personal_trainer`).

Com preservação: mantém `gym_id` / `academy_id` / `academias_id` / `tenant_role` / `is_gym_managed` quando o ponteiro atual ≠ empresa claimada.

**Propriedade (anti-apropriação):**

- Impede claim se `comp.owner_id` já é outro usuário → resposta genérica `invalid_code`.
- Impede **segundo ownership** se o usuário já é `owner_id` de **outra** empresa ativa (não bloqueia por membership `admin`/`instructor`/`personal_trainer` isolada).
- Upsert `company_memberships.role = owner` apenas na academia claimada (staff profissional em outras academias permanece).

**Não alterado:** `student_academy_links` (legado 013); campos legacy preservados.

---

## 6. Estratégia anti-enumeração

**Respostas públicas (`redeem_master_code`):**

| Situação interna | JSON `error` ao cliente |
|------------------|-------------------------|
| Código inválido / curto | `invalid_code` |
| E-mail não confirmado | `invalid_code` |
| E-mail divergente | `invalid_code` |
| Academia expirada | `invalid_code` |
| Outro proprietário | `invalid_code` |
| Já owner outra empresa | `invalid_code` |
| Exceção SQL | `invalid_code` |
| Rate limit | `rate_limited` |
| Sem sessão | `not_authenticated` |
| Sucesso / reclaim | `ok: true` (+ `already_owner` quando idempotente) |

Diagnóstico: coluna `master_claim_attempts.outcome` (ex.: `master_email_mismatch`, `master_owner_taken`).

Frontend: `mapClaimAcademyError` unifica negações sensíveis na mesma mensagem.

---

## 7. Tratamento de erros (provisionamento)

- `027` e `029`: `provision_failed` **sem** `detail`.
- `duplicate_email` **sem** `company_id`.
- `platformProvisionService`: não propaga `detail` ao UI; log `warn` se RPC legada ainda enviar campo.

Códigos de negócio (`unauthorized`, `invalid_commercial`, etc.) mantidos para Super Admin.

---

## 8. Testes executados

| Suíte | Resultado |
|-------|-----------|
| `claimAcademyService.test.ts` | PASS |
| `masterClaimLegacyContext.test.ts` | PASS |
| `masterClaimRateLimit.test.ts` | PASS |
| `platformProvisionService.test.ts` | PASS |
| `joinCodeService.test.ts` | PASS |
| `components/ui/*.test.tsx` | FAIL pré-existente (`React.act`) |
| `npm run build` | PASS |

### Testes de integração SQL (executar em staging após apply)

Documentados para validação real de concorrência:

1. **Paralelo 20× `redeem_master_code`** com mesmo `auth.uid()` e códigos inválidos — esperar ≤ 15 linhas `master_pending`/outcomes distintos de spam e demais `master_rate_limited`.
2. **Sessões concorrentes** dois claims válidos na mesma empresa (e-mails distintos) — um `success`, outro `invalid_code` (owner tomado); um único `owner_id`.
3. **8+ tentativas** mesmo `company_id` + código válido + e-mail errado — `rate_limited` na 9ª.
4. **`purge_master_claim_attempts(90, 20)`** via service_role — registros &lt; 20 min permanecem; antigos removidos.

---

## 9. Resultado do build

`npm run build` — **sucesso** (Vite 5.4.21).

---

## 10. Riscos remanescentes

| Risco | Nível |
|-------|-------|
| UI legacy que só lê `user.gymId` em perfil híbrido | MÉDIO |
| Mesmo dono legal em dois CNPJs bloqueado (dois `owner_id`) | MÉDIO (produto) |
| Rate limit só por `auth.uid()` (contas múltiplas) | BAIXO |
| Sem cron de purge automatizado | BAIXO |
| Hosted ainda em 026 até apply autorizado | ALTO operacional |
| Testes de concorrência só em staging | MÉDIO até rodar SQL |

---

## 11. Impacto sobre migrations 027, 028 e 029

| Ordem | Arquivo | Papel |
|-------|---------|-------|
| 21 | `027` | Claim JSONB + provision comercial (**patch 046.4** em provision) |
| 22 | `028` | P1 base (tabela, apply aluno, rate limit inicial) |
| 23 | `029` | **Obrigatória** para staging 046.4 (substitui redeem/apply/provision endurecidos) |

**Staging recomendado:** `026 → 027 → 028 → 029` em sequência contínua.

Aplicar 028 sem 029 deixa TOCTOU e enumeração da 046.3. **Não declarar pronto para produção.**

---

## 12. Consultas READ-ONLY para staging (pós-apply)

```sql
-- Funções 046.4 presentes
SELECT proname, pg_get_function_identity_arguments(oid)
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname IN (
    'redeem_master_code',
    '_master_claim_reserve_attempt',
    'purge_master_claim_attempts',
    'provision_company_for_platform_super_admin'
  );

-- ACL purge (somente service_role)
SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public' AND routine_name = 'purge_master_claim_attempts';

-- Índice retenção
SELECT indexname FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'master_claim_attempts';

-- Corpo sem SQLERRM (busca textual no def; revisão manual)
SELECT proname, pg_get_functiondef(oid) LIKE '%SQLERRM%' AS exposes_sqlerrm
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname = 'provision_company_for_platform_super_admin';
```

---

## 13. Veredito

**Pronto para autorização de apply em staging** do pacote **027 + 028 + 029**, com smoke tests e consultas acima. **Não** pronto para produção sem ciclo completo em staging e aceite explícito da política de um `owner_id` por usuário.

**Fase 047 não iniciada.** Aguardando avaliação.