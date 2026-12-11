# FASE 023-B.3 — Reestruturação migrations 020/021 + PostgreSQL

**Data:** 2025-11-24  
**Classificação:** **PREPARADA PARA STAGING** (somente artefatos locais; Hosted/produção não tocados; aguarda autorização explícita para aplicar migrations).

---

## A. Diagnóstico inicial

| Item | Resultado |
|------|-----------|
| Git | `git` indisponível no PATH (`C:\Program Files\Git\bin\git.exe` → erro interno *fork bomb*). **Estado do repositório não verificado via CLI.** |
| Migrations cupons numeradas | `010–019` (históricas, não editadas), monolito `020_coupon_architecture_transactional.sql` (LOCAL, não aplicado no Hosted) **substituído** por `020a` + `020b`. |
| Legado cupons | `migration_criar_sistema_cupons_cakto.sql`, `012_audit_remediation.sql` (`validate_and_apply_coupon` legado), triggers `increment_coupon_usage` / `decrement_coupon_usage`. |
| PostgreSQL local | **Disponível** — PostgreSQL 18 (`psql`), serviço `postgresql-x64-18` Running. |
| Docker / Supabase local | Docker Desktop **não responde** (pipe ausente). `supabase` CLI presente no PATH; **não usado** contra Hosted. |
| Frontend | Já migrado (023-B.2): `preview_coupon_code` + `validate_and_apply_coupon`; sem `from('coupons'|'user_coupon_links')`. |

**Alterações planejadas (executadas):** dividir 020 → 020a (aditiva) + 020b (consolidação); revisar 021; atualizar `MIGRATIONS_BILLING_ORDER.md` e testes; harness PostgreSQL isolado; corrigir sintaxe `RAISE` (PG 18) em 020b.

---

## B. Arquivos criados e modificados

| Arquivo | Ação |
|---------|------|
| `supabase/migrations/020a_coupon_preview_additive.sql` | **Criado** |
| `supabase/migrations/020b_coupon_apply_transactional_consolidation.sql` | **Criado** |
| `supabase/migrations/020_coupon_architecture_transactional.sql` | **Removido** (não era histórico aplicado no Hosted) |
| `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql` | **Modificado** (pré-reqs 020a/020b; reforço `check_coupon_payment_access`) |
| `docs/MIGRATIONS_BILLING_ORDER.md` | **Modificado** (ordem 11a / 11b / 12) |
| `services/__tests__/couponArchitecture.test.ts` | **Modificado** (asserções 020a/020b) |
| `supabase/tests/coupon_023b3_bootstrap.sql` | **Criado** |
| `supabase/tests/coupon_023b3_integration.sql` | **Criado** |
| `supabase/tests/coupon_023b3_concurrent_last_slot.ps1` | **Criado** |
| `supabase/tests/run_coupon_023b3_pg_tests.ps1` | **Criado** |
| `docs/FASE_023_B3_RELATORIO.md` | **Criado** (este documento) |

---

## C. Responsabilidade de cada migration

| Migration | Responsabilidade |
|-----------|------------------|
| **020a** | `unique_user_coupon_link` (idempotente); `preview_coupon_code`; `check_coupon_payment_access` → preview; grants. **Não** remove triggers; **não** altera `validate_and_apply_coupon`. |
| **020b** | Remove triggers/funções legadas de contagem; `validate_and_apply_coupon` transacional (`FOR UPDATE`, `auth.uid()`, idempotência, GUC `coupon_apply`, contador só na RPC); grants mínimos. |
| **021** | RLS `coupons` / `user_coupon_links` sem policies públicas; `REVOKE` tabelas; reforço EXECUTE das RPCs privilegiadas (B2B, recargas, cupom, preview/check). Sem `FORCE ROW LEVEL SECURITY`. |

---

## D. Matriz de compatibilidade

| Etapa | Frontend antigo (SELECT/`check_coupon_*` legado) | Frontend novo (preview + apply RPC) | Observação |
|-------|--------------------------------------------------|-------------------------------------|------------|
| Só até 019 | Apply 012 + triggers; preview inexistente | Parcial (preview falha até 020a) | Baseline atual típico Hosted |
| **+ 020a** | `check_coupon_payment_access` uniformizado; apply legado **inalterado** | Preview OK; apply ainda legado 012 | Deploy seguro **só 020a** antes do bundle frontend novo |
| **+ 020b** | Apply passa a criar `user_coupon_links`; triggers removidos | Apply transacional/idempotente | Requer frontend que usa RPC (já no repo) |
| **+ 021** | **Quebra** acesso direto a tabelas | OK via RPCs apenas | Publicar 021 **somente** após cliente sem `from(coupons\|user_coupon_links)` |

---

## E. Auditoria de consumidores

| Símbolo | Classificação | Evidência |
|---------|---------------|-----------|
| `preview_coupon_code` | **Ativo** | `couponService.ts`, `supabaseService.couponService.validateCoupon` |
| `validate_and_apply_coupon` | **Ativo** | `couponService.applyCouponToUser`, `authFlowService.registerWithInvite` |
| `check_coupon_payment_access` | **Legado alcançável (SQL/Hosted)** | Só migrations + `migration_criar_sistema_cupons_cakto.sql`; **sem** chamada TS |
| `increment_coupon_usage` / `decrement_coupon_usage` | **Legado DB** | Removidos em 020b; eram triggers em `migration_criar_*` |
| `coupons` / `user_coupon_links` (cliente) | **Sem referência executável TS** | Testes estáticos; `promotionService` usa IndexedDB/settings, **outro domínio** |
| `apply_paid_recharge` / `processar_recarga_paga` | **Ativo (recargas)** | `recargaService.ts`; grants reforçados em 021 |
| `activate_b2b_code` / `redeem_master_code` | **Ativo (B2B/master)** | `b2bCodeService`, `masterCodeService`, `InviteCodeEntry` (B2B fallback) |
| `InviteCodeEntry` / `LoginOrRegister` | **Legado alcançável UI** | `App.tsx` comenta remoção de rotas; `LoginPage` concentra fluxo |
| `LoginPage` | **Ativo** | Auth + cupom via `authFlowService` / `couponService` |

---

## F. Evidências dos testes

### PostgreSQL local (banco isolado `fitcoach_coupon_test_023b3`)

Runner: `supabase/tests/run_coupon_023b3_pg_tests.ps1`

| # | Cenário | Resultado |
|---|---------|-----------|
| 1–5 | Preview válido / inexistente / expirado / inativo / esgotado | **PASSOU** |
| 6–7 | Não autenticado / outro `user_id` | **PASSOU** |
| 8–9 | Apply válido + idempotência | **PASSOU** |
| 10 | Concorrência 2 conexões, `LASTSLOT` `max_uses=1` | **PASSOU** (`current_uses=1`, 1 vínculo) |
| 11–13 | Billing trigger + contador único + sem vínculo duplicado | **PASSOU** |
| 14–15 | Grants RPC + revogação SELECT/INSERT tabelas pós-021 | **PASSOU** |

Saída: `COUPON_023B3_INTEGRATION_OK`, `COUPON_023B3_CONCURRENT_OK`.

**Correções durante validação:** sintaxe `RAISE EXCEPTION` duplicada (PG 18); GUC `auth` com `set_config(..., false)` + `BEGIN` na sessão de testes.

### Outras verificações

| Verificação | Resultado |
|-------------|-----------|
| `services/__tests__/couponArchitecture.test.ts` | **PASSOU** (15 testes) |
| `npm run build` | **PASSOU** |
| `npm test` completo | **FALHOU** (React `act` em testes UI — dívida conhecida) |
| `tsc --noEmit` | **NÃO EXECUTADO** (dívida histórica documentada em AGENTS.md) |
| B2B/recargas (Jest serviço) | **PASSOU** (`applyPaidRechargeSecurity`, `phase1GapClosure`, etc.) |

---

## G. RLS, grants, owners e search_path

- **020a/020b:** funções `SECURITY DEFINER` com `search_path = pg_catalog, public`.
- **021:** `ENABLE ROW LEVEL SECURITY` em `coupons` e `user_coupon_links` **sem policies** para `anon`/`authenticated` → negação por padrão; acesso só via DEFINER (owner da função, sem `FORCE RLS` documentado).
- **REVOKE ALL** em tabelas para `PUBLIC`, `anon`, `authenticated`.
- **EXECUTE:** `validate_and_apply_coupon` → só `authenticated`; preview/check → `anon` + `authenticated`; recargas/B2B conforme blocos condicionais em 021.

---

## H. Rollback e recuperação

| Falha | Recuperação | Irreversível? |
|-------|-------------|----------------|
| **020a** | `DROP FUNCTION preview_coupon_code, check_coupon_payment_access`; constraint pode permanecer | Não |
| **Frontend novo antes de 020b** | Preview funciona; apply continua legado | Não |
| **020b** | Reaplicar função 012 + recriar triggers de `migration_criar_*` **se** contadores estiverem consistentes; auditar `user_coupon_links` | Parcial (vínculos criados permanecem) |
| **021** | `REVOKE`/`ENABLE RLS` revertidos manualmente; restaurar GRANTs anteriores **só** com inventário pré-migration | Não se backup pré-021 |

Rollback completo em staging: **restore backup** continua sendo a via mais segura (documentado em `MIGRATIONS_BILLING_ORDER.md`).

---

## I. Sequência recomendada para staging

1. Backup completo + `010`–`019` já aplicadas.  
2. **`020a_coupon_preview_additive.sql`** → smoke `preview_coupon_code` (anon + autenticado).  
3. Deploy frontend com `couponService` (se ainda não).  
4. **`020b_coupon_apply_transactional_consolidation.sql`** → smoke apply + idempotência + contador.  
5. **`021_coupon_rls_and_privilege_hardening.sql`** → validar que cliente **não** usa SELECT em tabelas.  
6. Monitorar `current_uses` vs `COUNT(user_coupon_links)`.

---

## J. Riscos residuais

- Hosted pode ainda ter triggers legados até 020b — risco de **contagem dupla** se aplicar 020b sem dropar triggers (020b dropa explicitamente).  
- `check_coupon_payment_access` no legado Cakto (SQL antigo) differia do novo shim — clientes SQL externos raramente usados no app TS.  
- **FORCE RLS** não habilitado: owners/BYPASSRLS meritam revisão se política de hardening exigir.  
- Testes PG usam stub `auth.uid()` — comportamento equivalente ao Supabase, mas staging ainda deve repetir smoke com JWT real.

---

## K. Confirmações de restrições

| Restrição | Cumprida |
|-----------|----------|
| Supabase Hosted / produção | **Não acessado** |
| Deploy / publish frontend | **Não** |
| Commit / push | **Não** |
| `.env` / secrets | **Não alterados** |
| Migrations históricas 010–019 | **Não alteradas** |
| Staging automático | **Não** |

---

## Critério de conclusão

Requisitos de **PREPARADA PARA STAGING** atendidos localmente: separação 020a/020b, 021 revisada, testes PostgreSQL reais **PASSOU**, build **PASSOU**, recuperação documentada. **Próximo passo:** aprovação explícita para aplicar no ambiente de staging/Hosted.