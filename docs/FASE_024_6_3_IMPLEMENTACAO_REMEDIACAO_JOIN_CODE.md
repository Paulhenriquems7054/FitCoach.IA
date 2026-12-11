# FASE 024.6.3 — Implementação da remediação `join_code`

**Projeto:** FitCoach.IA  
**Data:** 2026-11-24  
**Hosted:** **não alterado** — migrations **não aplicadas**; Edge **não deployada**  
**Git:** commit / push **não realizados** (conforme autorização)

---

## 1. Resumo executivo

| Área | Status |
|------|--------|
| Etapa A — bypasses | **IMPLEMENTADO** (repo): signup sem master/aluno; `acceptInvite` student bloqueado; `addCompanyLicense` descontinuado |
| Etapa B — hardening RPC | **IMPLEMENTADO**: `022b_join_code_privilege_hardening.sql` |
| Etapa C — vagas / `seat_role` | **IMPLEMENTADO**: `023_join_code_seat_role.sql`; backfill classificatório **BLOQUEADO** até C.02 Hosted |
| Etapa D — legados | **IMPLEMENTADO** (controle): 013 preservado; join `FC-` redirecionado; cupom B2C preservado |
| Etapa E — multiacademia | **PARCIAL**: RPC `get_user_company_links`; guards app (ex. `academiaLimitsService`) **PENDENTE** |
| Etapa F — Cakto | **IMPLEMENTADO** (repo): metadata sem `master_code`; join provisionado |
| Etapa G — testes | **TESTADO** (Jest join); concorrência SQL **NÃO EXECUTADO**; build Vite **TESTADO** |

**Pronto para revisão local:** sim. **Pronto para apply Hosted:** **não** — evidências Apêndice A/C.02 **NÃO VERIFICADAS**.

---

## 2. Correções A–G

### A — Bypasses

| Caminho | Ação |
|---------|------|
| `LoginPage` master no signup | Removido; cupom só B2C; `FC-` → mensagem `#/academy-join` |
| `LandingPage` | Bloqueio `isSharedJoinCode` |
| `redeem_master_code` aluno | `023b` retorna `use_join_code` |
| `acceptInvite` student | Erro orientando join code |
| `addCompanyLicense` | Retorno fixo de descontinuação |
| `supabaseService` authFlow | Não chama 013 para `FC-` |
| `activationCodeService` | Rejeita join code antes da RPC |
| PT `createInvite` | **Preservado** em `StudentManagementPage` |

### B — Hardening

- `022b`: REVOKE helpers; REVOKE `get_active_licenses_count` para cliente; re-GRANT RPCs join.

### C — Vagas

- Coluna `seat_role` default `'student'`.
- Contagem só `seat_role = 'student'`.
- REVOKE INSERT/UPDATE/DELETE em `company_licenses` para `anon`/`authenticated`.
- **Backfill** admin/staff em licenças legadas: **não executado** (regra fase).

### D — Legados

- Tabelas e RPCs 013/cupons **mantidos**.
- Novas adesões aluno **companies** → join only.

### E — Multiacademia

- `redeem_company_join_code` (023): não bloqueia segunda empresa; `COALESCE` em `gym_id`/`academy_id`.
- `get_user_company_links` + `userCompanyLinksService.ts`.
- Uso em limites/autorização: **PENDENTE** (ainda lê `academias_id` em vários serviços).

### F — Cakto / Stripe

- Pagamentos/faturas: metadata `has_join_code` sem expor código.
- Stripe: **sem alteração**.

### G — Testes

| Suite | Resultado |
|-------|-----------|
| `joinCodeService`, `activationCodeService`, `userCompanyLinksService`, `joinCodeUtils` | **TESTADO** — 17 casos PASS |
| `npm run build` | **TESTADO** — PASS |
| `npm test` completo | **FALHA pré-existente** (React.act UI) |
| SQL concorrência última vaga | **NÃO EXECUTADO** (`supabase/tests/join_code_concurrency_last_seat.sql` esqueleto) |
| `tsc --noEmit` | **NÃO EXECUTADO** (dívida histórica do projeto) |

---

## 3. Arquivos criados

| Arquivo |
|---------|
| `supabase/migrations/022b_join_code_privilege_hardening.sql` |
| `supabase/migrations/023_join_code_seat_role.sql` |
| `supabase/migrations/023b_redeem_master_owner_only.sql` |
| `utils/joinCodeUtils.ts` |
| `services/userCompanyLinksService.ts` |
| `services/__tests__/userCompanyLinksService.test.ts` |
| `services/__tests__/joinCodeUtils.test.ts` |
| `supabase/tests/join_code_concurrency_last_seat.sql` |
| `docs/FASE_024_6_3_IMPLEMENTACAO_REMEDIACAO_JOIN_CODE.md` |

---

## 4. Arquivos modificados

| Arquivo |
|---------|
| `pages/LoginPage.tsx` |
| `pages/LandingPage.tsx` |
| `services/masterCodeService.ts` |
| `services/companyService.ts` |
| `services/inviteService.ts` |
| `services/activationCodeService.ts` |
| `services/supabaseService.ts` |
| `services/__tests__/activationCodeService.test.ts` |
| `supabase/functions/cakto-webhook/index.ts` |
| `docs/MIGRATIONS_BILLING_ORDER.md` |

---

## 5. Migrations locais (ordem)

| Ordem | Arquivo |
|-------|---------|
| 13 | `022_join_code_shared_adhesion.sql` |
| 14 | `022b_join_code_privilege_hardening.sql` |
| 15 | `023_join_code_seat_role.sql` |
| 16 | `023b_redeem_master_owner_only.sql` |

**Rollback (staging):** restaurar backup; reverter funções 011/012 de `redeem_master_code` e `get_active_licenses_count` se necessário.

---

## 6. RPCs corrigidas / novas

| RPC | Mudança |
|-----|---------|
| Helpers 022 | REVOKE (022b) |
| `get_active_licenses_count` | Contagem aluno + REVOKE cliente |
| `count_company_student_licenses` | `seat_role = student` |
| `redeem_company_join_code` | `seat_role`, multi sync parcial |
| `get_user_company_links` | **Nova** (023) |
| `redeem_master_code` | Só owner/admin (023b) |

---

## 7. Matriz de cenários (§9) — classificação

| # | Cenário | Classificação |
|---|---------|----------------|
| 1–8 | Estados preview/redeem | **NÃO TESTADO** (SQL) |
| 9 | Última vaga concorrente | **NÃO TESTADO** |
| 10 | Adesão duplicada | **TESTADO** (mock redeem) |
| 11–12 | Multi-academia / PT | **PARCIAL** (SQL + RPC links; guards **PENDENTE**) |
| 13–14 | Staff sem vaga | **IMPLEMENTADO** (SQL); **NÃO TESTADO** |
| 15 | Rotação outro tenant | **IMPLEMENTADO** (022); **NÃO TESTADO** SQL |
| 16 | INSERT licença cliente | **IMPLEMENTADO** REVOKE + `addCompanyLicense` |
| 17–18 | Rate limit / tenant | **IMPLEMENTADO** SQL; **NÃO TESTADO** |
| 19–20 | Cadastro sem cupom/invite aluno | **TESTADO** (fluxo UI) |
| 21 | Webhook Cakto duplicado | **NÃO TESTADO** e2e |
| 22 | Stripe | **PRESERVADO** |
| 23 | Usuários antigos | **PRESERVADO** |
| 24–25 | Rotação/revogação | **IMPLEMENTADO** UI+RPC; **NÃO TESTADO** SQL |

---

## 8. Riscos restantes

1. **Hosted:** `seat_role` em dados reais sem C.02 — contagem conservadora com default `student`.
2. **Guards app** ainda usam `users.academy_id` / `academias_id` singulares.
3. **013** ainda ativo para legado `academy_subscriptions`.
4. **Migrations 022–023b** não aplicadas — RPC inexistentes em prod até staging.
5. **Owner claim** via master exige e-mail/owner_id alinhados (023b).

---

## 9. Consultas Hosted necessárias

- **C.02** — colunas `companies`, `seat_role` em `company_licenses`
- **C.04/C.05** — RLS `company_licenses`
- **C.08** — `payment_status`
- **C.09** — trigger `protect_users_billing_columns` (019+)

---

## 10. Plano de publicação

1. Usuário executa Apêndice A/C no Hosted (READ-ONLY).
2. Apply **010–019** se faltante, depois **022 → 022b → 023 → 023b** em **staging**.
3. Testes manuais join + master owner + PT invite.
4. Deploy **cakto-webhook** com autorização.
5. Deploy frontend.
6. Auditoria independente (próxima fase) antes de prod.

---

## 11. Plano de rollback

- Backup PITR antes do apply.
- Reverter migrations por restore ou SQL de funções legadas 011/012.
- Reverter deploy webhook/app se necessário.

---

## 12. Condição final da fase

| Regra | Cumprido |
|-------|----------|
| Sem commit/push | Sim |
| Sem SQL Hosted | Sim |
| Sem deploy Edge | Sim |
| Implementação local | Sim |
| Relatório | Este documento |

**Aguardando revisão do usuário e auditoria final independente antes de commit ou publicação.**

---

**Fim — FASE 024.6.3**