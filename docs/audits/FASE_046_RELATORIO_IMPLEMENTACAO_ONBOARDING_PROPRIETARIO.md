# FASE 046 — Relatório: onboarding do proprietário e fluxo B2B manual

**Projeto:** FitCoach.IA  
**Data:** 2025-12-03  
**Escopo:** repositório local — **nenhuma alteração remota executada nesta fase**

---

## A. Diagnóstico inicial

| Lacuna (Fase 045) | Situação após 046 |
|-------------------|-------------------|
| Sem UI para `redeem_master_code` | Página `#/claim-academy` + `claimAcademyService` |
| `linkUserToCompanyByMasterCode` sem uso | Fluxo usa `claimAcademyOwnership` → mesma RPC |
| `getCompanyByUserId` só `owner_id` | Fallback por `company_memberships` role `owner` |
| Provisionamento com `payment_status=paid` fixo | `commercial_kind` + `validity_days` (default `pending_payment`) |
| `expires_at` 30 dias fixo | Prazo explícito pelo Super Admin (1–1095 dias) |
| Textos master → alunos | Corrigidos em `SettingsPage` e provisionamento |
| RPC 023b permitia claim se e-mail batia com `owner_id` de terceiro | **027** bloqueia `owner_already_claimed` |

**Auditoria `redeem_master_code` (023b, pré-046):**

- Validação: `master_code` ativo + `status=active`, lock `FOR UPDATE`.
- E-mail: `auth.users.email` vs `companies.email` (case-insensitive).
- **Não** invalida `master_code` após uso (owner pode reativar sessão — mantido).
- **Não** havia JSONB nem bloqueio se `owner_id` já era outro usuário.
- `SECURITY DEFINER`, `search_path` seguro na 027.
- `EXECUTE`: `authenticated` (sem `anon`).

---

## B. RPCs e serviços auditados

| Artefato | Papel |
|----------|--------|
| `redeem_master_code` | Claim proprietário (027) |
| `_redeem_master_code_apply` | Helper interno (sem GRANT cliente) |
| `provision_company_for_platform_super_admin` | Comercial 027 |
| `validate_master_code` | Não usado na claim (evita enumeração prévia) |
| `preview_company_join_code` / `redeem_company_join_code` | Inalterados (alunos) |
| `claimAcademyService.ts` | Cliente da claim |
| `masterCodeService.ts` | Atualizado para respostas JSONB |
| `companyService.getCompanyByUserId` | Fallback membership |

---

## C. Implementação `#/claim-academy`

- Arquivo: `pages/ClaimAcademyPage.tsx`
- Rota registrada em `App.tsx`
- Login obrigatório; redireciona para `#/login`
- Campo código administrativo; mensagens genéricas via `mapClaimAcademyError`
- Sucesso → `#/student-management` + refresh links + leitura perfil `users`
- Link em `SettingsPage` quando não há academia carregada

---

## D. Fluxo de ativação do proprietário

1. Super Admin: `#/platform-provision-company` (situação comercial + validade).
2. Entrega segura: e-mail administrativo + código administrativo + código de vínculo (alunos).
3. Proprietário: cadastro/login com o **mesmo e-mail**.
4. `#/claim-academy` → informa código administrativo.
5. RPC `redeem_master_code`: define `owner_id`, membership `owner`, perfil admin.
6. Painel: `StudentManagementPage` + `AcademyJoinCodeAdmin` (join para alunos).

---

## E. Segurança da validação de identidade

- Identidade: somente `auth.uid()` + `auth.users.email` no servidor.
- Código sozinho **não** basta: exige e-mail igual ao `companies.email`.
- Terceiro com código: `email_mismatch` (mensagem sem vazar e-mail da empresa).
- Academia já com outro `owner_id`: `owner_already_claimed`.
- Respostas de código inválido unificadas em `invalid_code` (anti-enumeração).
- Código **não** é logado em `claimAcademyService` (apenas erros genéricos de RPC).

---

## F. Regras de propriedade e membership

- Primeiro claim: `UPDATE companies.owner_id`, `company_memberships` role `owner`.
- Reclaim pelo mesmo usuário: idempotente (`already_owner`).
- Transferência para outro proprietário: **não** implementada (exige Super Admin futuro).
- `master_code` permanece (não é uso único).
- Atualização de `users.gym_id` / `tenant_role` no claim (legado 023b) — **risco** se o usuário já era aluno noutra academia; documentado em Q.

---

## G. Ajustes no acesso ao painel

- `getCompanyByUserId`: `owner_id` ou membership `owner`.
- `assert_company_join_owner_or_admin` (022) reconhece `owner_id` e membership admin/owner.
- Claim não concede `platform_super_admin`.

---

## H. Ajustes na validade comercial

Migration **027** redefine provisionamento:

| `commercial_kind` | `payment_status` | Default dias |
|-------------------|------------------|--------------|
| `pending_payment` | `pending` | 90 |
| `paid_confirmed` | `paid` | 365 |
| `trial` | `trialing` | 14 |
| `pilot` | `active` | 60 |
| `courtesy` | `active` | 30 |

`expires_at` / `next_billing_date` = `NOW() + validity_days`.

Metadado: `address.platform_commercial_kind`.

---

## I. Trial, piloto, cortesia e pagamento

- **Alunos (`join_code`):** `is_company_payment_allowed` — `pending` **bloqueia** adesão; `trialing`/`active`/`paid` permitem (022/026).
- **Claim proprietário:** não exige `paid` (pode assumir com `pending_payment`).
- Cadastro manual **≠** pagamento confirmado (default `pending_payment` na UI).

Cakto/Stripe: **sem alteração** de webhooks.

---

## J. Correções de textos

- `SettingsPage`: join para alunos; master só arquivo interno; CTA claim.
- `PlatformProvisionCompanyPage`: instruções proprietário vs aluno; campos comerciais.

Pendência menor: `PremiumPage` / `ActivationSuccessPage` / e-mails Cakto ainda mencionam “código mestre” no sentido comercial legado — não alterados (fora do escopo anti-regressão webhook).

---

## K. Arquivos criados

- `pages/ClaimAcademyPage.tsx`
- `services/claimAcademyService.ts`
- `services/__tests__/claimAcademyService.test.ts`
- `supabase/migrations/027_owner_claim_and_provision_commercial.sql`
- `docs/audits/FASE_046_RELATORIO_IMPLEMENTACAO_ONBOARDING_PROPRIETARIO.md`

---

## L. Arquivos modificados

- `App.tsx`
- `pages/PlatformProvisionCompanyPage.tsx`
- `pages/SettingsPage.tsx`
- `services/platformProvisionService.ts`
- `services/masterCodeService.ts`
- `services/companyService.ts`
- `services/__tests__/platformProvisionService.test.ts`
- `docs/MIGRATIONS_BILLING_ORDER.md`

---

## M. Migrations locais

| Arquivo | Depende de | Aplicada Hosted nesta fase |
|---------|------------|---------------------------|
| `027_owner_claim_and_provision_commercial.sql` | 026 (recomendado) | **Não** (proibido) |

**Nota:** se o Hosted já tem **026** mas ainda **023b** antigo (RAISE / sem `owner_already_claimed`), aplicar **027** no momento autorizado.

---

## N. Testes executados

| Suíte | Resultado |
|-------|-----------|
| `claimAcademyService.test.ts` | PASS |
| `platformProvisionService.test.ts` | PASS |
| `joinCodeNormalization.test.ts`, `joinCodeService.test.ts`, `activationCodeService.test.ts` | PASS |
| `components/ui/*.test.tsx` | FAIL (pré-existente `React.act`) |
| `npm run build` | PASS |

---

## O. Falhas encontradas

- Testes UI legados (não introduzidos na 046).
- Multi-academia: claim ainda espelha `gym_id` único em `users` (dívida 023b).

---

## P. Dependências do Hosted

Ordem sugerida após autorização:

1. `026_platform_provision_company_join_slug.sql` (se ainda não aplicada)
2. `027_owner_claim_and_provision_commercial.sql`

Validação READ-ONLY pós-027:

```sql
SELECT proname FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND proname IN ('redeem_master_code', '_redeem_master_code_apply');
-- _redeem_master_code_apply existe; sem GRANT para authenticated
```

---

## Q. Riscos remanescentes

- Claim com conta que já era aluno em outra academia pode sobrescrever campos legacy em `users`.
- `pending_payment`: proprietário ativo, alunos bloqueados no join até mudança de `payment_status`.
- Frontend 046 + RPC 023b no Hosted até apply da 027: UI funciona parcialmente (sem `owner_already_claimed` / JSONB).

---

## R. Preservação Cakto, Stripe, multi-tenancy

- Sem mudanças em `cakto-webhook`, Stripe, cupons removidos (042).
- Join code e `#/academy-join` intactos.
- RLS não ampliada nesta fase; RPCs DEFINER mantêm autoridade no Postgres.

---

## S. Validar primeiro cliente (manual)

1. Super Admin provisiona com **piloto/trial** + dias adequados (não `paid_confirmed` sem pagamento).
2. Envia ao dono: e-mail cadastrado + código administrativo + código de vínculo.
3. Dono: login → `#/claim-academy`.
4. Dono: `#/student-management` → copiar **join code**.
5. Aluno: login → `#/academy-join`.
6. Se join falhar `payment_required`: ajustar `payment_status` via processo comercial (webhook futuro ou operação autorizada), não assumir paid no cadastro.

---

## T. Declaração — Hosted

Nesta fase **não** foram executados: SQL remoto, apply de migrations, deploy, commit ou push.

---

## Critérios de conclusão (local)

| # | Critério | Status |
|---|----------|--------|
| 1 | Proprietário ativa pelo app | Sim (`#/claim-academy`) |
| 2 | E-mail validado no backend | Sim (027) |
| 3 | Sem apropriação só com código | Sim |
| 4 | Transacional (`FOR UPDATE`) | Sim |
| 5 | Acesso ao painel | Sim (pós-claim) |
| 6 | Ver join code | Sim (`AcademyJoinCodeAdmin`) |
| 7 | Alunos só join_code | Sim |
| 8 | Validade comercial no Master | Sim |
| 9 | Cadastro ≠ paid automático | Sim (default pending) |
| 10 | Cakto/Stripe preservados | Sim |
| 11 | Testes serviços OK | Sim (UI legado falha) |
| 12 | Hosted documentado | Sim |

**Aguardando avaliação. Não iniciar Fase 047.**