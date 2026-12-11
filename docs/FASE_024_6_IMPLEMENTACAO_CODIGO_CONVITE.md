# FASE 024.6 — Implementação do código compartilhado de adesão

**Projeto:** FitCoach.IA  
**Data:** 2026-11-24  
**Hosted (`dbugchiwqwnrnnnsszel`):** **NENHUMA alteração aplicada**  
**Commit / push / deploy:** **Não realizados**

---

## 1. Resumo executivo

| Área | Classificação |
|------|----------------|
| Migration local `022_join_code_shared_adhesion.sql` | **IMPLEMENTADO** — **NÃO APLICADO NO HOSTED** |
| RPC preview/redeem/rotate/get_owner | **IMPLEMENTADO** (SQL repo) — **NÃO TESTADO** em Postgres |
| Serviço `joinCodeService.ts` | **IMPLEMENTADO** — **TESTADO** (Jest unitário mock) |
| UI aluno `#/academy-join` | **IMPLEMENTADO** |
| UI admin `AcademyJoinCodeAdmin` | **IMPLEMENTADO** (requer RPC no banco) |
| Cakto webhook (join_code, sem invite aluno) | **IMPLEMENTADO** — **NÃO APLICADO NO HOSTED** |
| Cupom / signup legado em `LoginPage` | **PENDENTE** (UI ainda presente; `?invite=` bloqueado com mensagem) |
| Multi-vínculo / remoção índices 013 | **PENDENTE** |
| Testes RPC concorrência | **NÃO TESTADO** (sem Supabase local por regra da fase) |

O repositório está **preparado** para cutover após aplicar a migration **022** em staging/Hosted com autorização.

---

## 2. Diagnóstico 024.6-A (repositório vs relatórios)

| Evidência | Origem |
|-----------|--------|
| FSOT B2B = `companies` + `company_licenses` | DOCUMENTAÇÃO 024.x + REPOSITÓRIO |
| `join_code` / `company_memberships` ausentes antes desta fase | REPOSITÓRIO |
| Hosted Apêndice A sem resultado do usuário nesta sessão | **NÃO VERIFICADO** |
| `validate_master_code` para `anon` no Hosted | HOSTED (usuário) — hardening em 022 local |
| Cupons e invites ainda no código | REPOSITÓRIO confirmado |

**Bloqueio mitigado:** implementação SQL e app não dependem de execução no Hosted; deploy exige migration manual.

---

## 3. Arquivos criados

| Arquivo | Descrição |
|---------|-----------|
| `supabase/migrations/022_join_code_shared_adhesion.sql` | Schema + RPCs + auditoria |
| `services/joinCodeService.ts` | Cliente RPC |
| `services/__tests__/joinCodeService.test.ts` | Testes unitários |
| `pages/AcademyJoinPage.tsx` | Fluxo aluno autenticado |
| `components/AcademyJoinCodeAdmin.tsx` | Cópia/rotação para owner |
| `docs/FASE_024_6_IMPLEMENTACAO_CODIGO_CONVITE.md` | Este relatório |

---

## 4. Arquivos modificados

| Arquivo | Mudança |
|---------|---------|
| `App.tsx` | Rota `#/academy-join` |
| `LoginPage.tsx` | `?invite=` descontinuado (mensagem → academy-join) |
| `StudentManagementPage.tsx` | Painel join; convite aluno removido; personal mantido |
| `supabase/functions/cakto-webhook/index.ts` | `join_code` provisionado; invites aluno removidos |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada 022 |

---

## 5. Dependências legadas (não removidas)

| Item | Classificação |
|------|----------------|
| `coupons`, `couponService`, signup cupom em `LoginPage` | **PENDENTE** desligar UI |
| `inviteService`, `acceptInvite` | **PENDENTE** (fluxo aluno desviado) |
| `masterCodeService`, `activationCodeService` | **PRESERVADO** (compatibilidade) |
| `academy_subscriptions` / RPC 013 | **PRESERVADO** |
| Tabelas antigas | **Nenhuma exclusão** |

---

## 6. Migration 022 (local)

**Conteúdo principal:**

- Colunas `join_code`, `join_code_version`, `join_code_rotated_at`, `join_code_revoked_at`
- Tabelas `company_memberships`, `join_code_events`, `join_code_attempts`
- `generate_company_join_code()` (service_role / webhook)
- `preview_company_join_code`, `redeem_company_join_code`, `get_owner_join_code`, `rotate_company_join_code`
- Trusted kind `redeem_join` em `protect_users_billing_columns`
- REVOKE `SELECT (join_code)` para clientes; REVOKE `validate_master_code` FROM `anon` (se existir)
- Backfill `join_code` para empresas existentes (no apply da migration)

**Status:** **NÃO APLICADO NO HOSTED**

---

## 7. RPCs criadas / modificadas

| RPC | Ação |
|-----|------|
| `preview_company_join_code` | **Criada** |
| `redeem_company_join_code` | **Criada** |
| `get_owner_join_code` | **Criada** |
| `rotate_company_join_code` | **Criada** |
| `generate_company_join_code` | **Criada** |
| `protect_users_billing_columns` | **Modificada** (+ `redeem_join`) |
| `validate_master_code` | **Grants** (REVOKE anon) |

---

## 8. RLS e grants (definidos na 022)

- `join_code` — column-level REVOKE para anon/authenticated
- RPCs join — EXECUTE apenas `authenticated` (preview/redeem/rotate/get_owner)
- `generate_company_join_code` — `service_role`
- `company_memberships` — SELECT authenticated; escrita via SECURITY DEFINER nas RPCs
- `join_code_events` / `join_code_attempts` — sem acesso direto cliente

**Validação em produção:** **NÃO EXECUTADA**

---

## 9. Frontend

| Fluxo | Status |
|-------|--------|
| Aluno: login → `#/academy-join` → preview → redeem | **IMPLEMENTADO** |
| Admin: `StudentManagementPage` + `AcademyJoinCodeAdmin` | **IMPLEMENTADO** |
| Signup sem cupom (trial) | **Parcial** — cupom ainda no wizard |
| LandingPage cupom | **PENDENTE** |
| ActivationScreen 013 / promo | **PRESERVADO** |

---

## 10. Cakto e Stripe

| Integração | Status |
|------------|--------|
| Cakto — `join_code` pós-empresa | **IMPLEMENTADO** no repo |
| Cakto — fim de `invites` aluno | **IMPLEMENTADO** no repo |
| Cakto — e-mail ajustado | **IMPLEMENTADO** |
| Stripe webhook | **Sem alteração** |

**Deploy Edge:** **NÃO REALIZADO**

---

## 11. Compatibilidade usuários antigos

| Grupo | Estratégia |
|-------|------------|
| Alunos em `company_licenses` | Inalterados |
| Alunos só em `invites` / `users.academy_id` | **PENDENTE** backfill (Fase pós-022 apply) |
| Usuários cupom B2C | Cupom **não** removido; signup ainda referencia serviços legados |
| Owners `master_code` | Mantido; `join_code` paralelo após migration |

---

## 12. Testes

| Teste | Resultado |
|-------|-----------|
| `services/__tests__/joinCodeService.test.ts` (7 casos) | **TESTADO** — PASS |
| `npm run build` (Vite) | **TESTADO** — PASS |
| `npm test` completo | **NÃO** — falhas React.act em UI tests (pré-existente) |
| RPC integração / concorrência última vaga | **NÃO TESTADO** — sem Postgres disponível nesta fase |
| Cenários 1–25 da especificação | Ver tabela §13 |

---

## 13. Matriz de cenários (especificação §11)

| # | Cenário | Status |
|---|---------|--------|
| 1–8 | Preview/redeem estados | **NÃO TESTADO** (SQL) / lógica em 022 |
| 9 | Concorrência última vaga | **NÃO TESTADO** |
| 10 | Idempotência already_linked | **TESTADO** (Jest mock redeem) |
| 11–14 | Multi-academia / PT | **PENDENTE** (013 index; inviteService) |
| 15 | Aluno rotação | **IMPLEMENTADO** (RPC nega não-owner) — **NÃO TESTADO** SQL |
| 16–18 | RLS cliente | **IMPLEMENTADO** em 022 — **NÃO TESTADO** Hosted |
| 19–20 | Cadastro sem cupom/invite | **PARCIAL** |
| 21 | Cakto provisionamento | **IMPLEMENTADO** repo — **NÃO TESTADO** e2e |
| 22 | Stripe | **PRESERVADO** |
| 23 | Usuários antigos | **PENDENTE** backfill |
| 24–25 | Rotação / concorrência | **NÃO TESTADO** SQL |

---

## 14. Riscos remanescentes

| Risco | Severidade |
|-------|------------|
| 022 não aplicada — RPC inexistentes em prod | **Crítico** até apply |
| Webhook deploy pendente — invites ainda criados em prod | **Alto** |
| LoginPage ainda aplica cupom no signup | **Alto** |
| `acceptInvite` ainda callable | **Médio** |
| Divergência ACL Hosted vs 022 | **Médio** |
| `company_memberships.role=student` com `consumes_seat=false` — contagem só `company_licenses` | **Baixo** (alinhado à spec sem `seat_role`) |

---

## 15. Divergências repositório × Hosted

| Item | Repo pós-022 | Hosted |
|------|--------------|--------|
| `join_code` | Definido | **NÃO VERIFICADO** |
| RPC join | Definidas | **NÃO VERIFICADO** |
| Cupons CRUD amplo | 021 no repo | C4.2 usuário: CRUD true |
| `schema_migrations` | CLI | Ausente (relato usuário) |

---

## 16. Instruções para aplicação controlada no Hosted

1. **Backup** ou snapshot do projeto.
2. Revisar **Apêndice A** (`FASE_024_5_2`) se ainda não executado.
3. Aplicar migrations em ordem até **021** somente se política do projeto permitir; aplicar **022** em staging primeiro.
4. Verificar `GRANT EXECUTE` das RPCs join e ausência de `anon` em `validate_master_code`.
5. **Deploy** Edge Function `cakto-webhook` (versão deste repo).
6. Smoke: owner `get_owner_join_code`; aluno `preview` + `redeem` em conta teste.
7. Feature flag gradual: comunicar academias código compartilhado.
8. Planejar backfill invites → licenças antes de revogar RLS em `invites`.

---

## 17. Critérios de aceitação (§12) — status

| Critério | Atendido? |
|----------|-----------|
| Fluxo único aluno por join | **Parcial** (UI principal pronta; legado presente) |
| Backend controla validação | **Sim** (SQL 022) — **NÃO APLICADO NO HOSTED** |
| Licença transacional | **Sim** (022) |
| Multi-vínculo | **Não** |
| Frontend sem cupom/invite aluno | **Parcial** |
| Cakto/Stripe compatíveis | **Sim** (repo) |
| Testes críticos | **Parcial** |
| Nenhuma alteração Hosted | **Sim** |

---

## 18. Registro formal

- **Implementação no repositório:** concluída nesta fase dentro do escopo acima.
- **Produção:** aguarda autorização expressa para migration 022, deploy webhook e remoção completa de fluxos legados no signup.
- **Próximos passos sugeridos:** Fase 024.6.1 — limpar `LoginPage`/`LandingPage` cupom; relaxar 013 one-active; testes SQL em staging; resultados Apêndice A anexados.

---

**Fim do relatório FASE 024.6.**