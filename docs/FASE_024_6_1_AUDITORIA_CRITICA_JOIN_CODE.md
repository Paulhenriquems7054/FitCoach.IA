# FASE 024.6.1 — Auditoria crítica da implementação do `join_code`

**Projeto:** FitCoach.IA  
**Referência:** [FASE 024.6](./FASE_024_6_IMPLEMENTACAO_CODIGO_CONVITE.md)  
**Data:** 2026-11-24  
**Modo:** READ-ONLY — **nenhum arquivo de código alterado nesta fase**  
**Hosted:** **não consultado** pelo agente; somente evidências **HOSTED (usuário)** em fases 023/024

---

## Resumo executivo

| Veredicto | **REPROVADO — CORREÇÕES NECESSÁRIAS** |
|-----------|----------------------------------------|
| Migration 022 (repo) | Estrutura **consistente** com 024.5.1; lacunas de grants, contagem de vagas e acoplamento ao trigger `protect_users_billing_columns` |
| RPCs join (repo) | Lógica transacional **majoritariamente correta** (`FOR UPDATE`, idempotência, ordem vínculo→vagas); anti-enumeração **parcial** |
| Frontend / integrações | Fluxo novo **presente**, mas **múltiplos caminhos paralelos** ainda permitem adesão **sem** `redeem_company_join_code` |
| Hosted | Objetos da 022 **NÃO VERIFICADOS**; legado cupom/invites **COMPATÍVEL COM EVIDÊNCIA** de C4.2 até apply da 022 |

A implementação **não** está pronta para apply em produção sem corrigir bypasses de adesão, endurecer funções auxiliares e validar `payment_status` / schema no Hosted.

---

## 1. Auditoria da migration `022_join_code_shared_adhesion.sql`

### 1.1 Pontos conformes (REPOSITÓRIO)

| Item | Evidência | Avaliação |
|------|-----------|-----------|
| `join_code` + `join_code_version` + rotação/revogação | L12–16 | OK |
| Unicidade | `idx_companies_join_code_upper` L18–20 | OK |
| Entropia | `FC-` + `encode(gen_random_bytes(10), 'hex')` ≈ 80 bits L98, L536 | OK (hex, não Base32 — aceitável pela spec “equivalente”) |
| `company_memberships` | L27–46 | OK (nova tabela; **NÃO VERIFICADO** no Hosted) |
| `join_code_events` / `join_code_attempts` | L51–75 | OK; sem acesso direto cliente |
| `search_path` nas RPCs | `pg_catalog, public` nas principais | OK |
| Ordem redeem | Lock → status → vínculo → vagas → insert L361–408 | Alinhado 024.5.1 |
| `redeem_join` no trigger | L620–653, L644–652 | OK conceitual |
| Documentação ordem | `MIGRATIONS_BILLING_ORDER.md` item 022 | OK |

### 1.2 Achados na migration

| ID | Sev. | Achado | Local |
|----|------|--------|-------|
| M-01 | **Alta** | Funções auxiliares (`log_join_code_attempt`, `company_join_rate_limited`, `resolve_company_for_join_code`, `assert_company_join_owner_or_admin`, `count_company_student_licenses`) **sem** `REVOKE EXECUTE` de `PUBLIC`/`authenticated` — risco de chamada direta contornando regras da RPC | L147–236 |
| M-02 | **Alta** | `count_company_student_licenses` conta **todos** `company_licenses.status = 'active'` — não distingue aluno vs legado `redeem_master_code`/insert manual; **não** há coluna `seat_role` | L125–136, L404–408 |
| M-03 | **Média** | `resolve_company_for_join_code` usa `RETURNS public.companies` e `RETURN NULL` (L199) — em PL/pgSQL o padrão é checar `NOT FOUND`; possível comportamento indefinido em versões | L179–200 |
| M-04 | **Média** | `preview_company_join_code` devolve erros distintos (`academy_unavailable`, `payment_required`, `subscription_expired`, `no_available_seats`) — **enumeração parcial** de estados da academia vs `invalid_code` | L280–311 |
| M-05 | **Média** | `assert_company_join_owner_or_admin` ignora `users.gym_role = admin` sem linha em `company_memberships` — admins legados **não** rotacionam até backfill | L203–235 |
| M-06 | **Média** | `redeem_company_join_code` atualiza só `users.academias_id` (não `academy_id`/`gym_id`) — autorização multi-tenant no app pode **dessincronizar** | L428–432 |
| M-07 | **Média** | `protect_users_billing_columns` **recriada inteira** na 022 — apply exige 019+ anteriores; rollback parcial é difícil | L582–702 |
| M-08 | **Baixa** | Coluna `join_code_version NOT NULL DEFAULT 1` em `ADD COLUMN` — OK em PG; reexecução idempotente nas colunas | L14–16 |
| M-09 | **Baixa** | Backfill L721–741 usa geração inline (não GUC) — OK em migration; falha silenciosa `RAISE NOTICE` | L740–741 |
| M-10 | **Baixa** | Não há RPC `revoke_company_join_code` (só `join_code_revoked_at` previsto na spec) | — |
| M-11 | **Info** | `REVOKE SELECT (join_code)` L572 — eficácia real depende de políticas `companies` e bypass **SECURITY DEFINER** em `get_owner_join_code` | L569–577, L488 |

### 1.3 RLS e grants (022)

| Objeto | Estado na migration | Lacuna |
|--------|---------------------|--------|
| RPCs join | REVOKE PUBLIC/anon; GRANT authenticated | OK |
| `company_memberships` | RLS ON; só GRANT SELECT authenticated; sem policies definidas | Inserções só via DEFINER — **aceitável** se helpers não forem executáveis |
| `join_code_events` | REVOKE total | OK |
| Helpers | Sem REVOKE | **M-01** |

### 1.4 Compatibilidade Hosted (evidência usuário)

| Dependência | Classificação |
|-------------|---------------|
| `companies` / `company_licenses` existem | **NÃO VERIFICADO** (Apêndice A pendente) |
| `company_memberships`, `join_code` | **NÃO VERIFICADO** (pré-022) |
| `pgcrypto` / `extensions` | **NÃO VERIFICADO** |
| `unique_user_company` em `company_licenses` | **COMPATÍVEL COM EVIDÊNCIA** repo `migration_criar_companies_licenses.sql` |
| `protect_users_billing_columns` versão 019+ | **INCOMPATÍVEL / NÃO VERIFICADO** se Hosted não aplicou 019 |
| `payment_status` valores reais | **NÃO VERIFICADO** — whitelist `paid/active/trialing` L138–145 é **INFERÊNCIA** |
| Cupons CRUD anon (C4.2) | **INCOMPATÍVEL** com endurecimento desejado — independente da 022 |

---

## 2. Auditoria das RPCs

### 2.1 Matriz resumida

| Função | Executor | Auth | Papel | Enumeração | Rate limit | PII/Código | Duplicidade | Última vaga | Escalada |
|--------|----------|------|-------|------------|------------|------------|-------------|-------------|----------|
| `preview_company_join_code` | authenticated | Sim | Aluno qualquer | Parcial (M-04) | Sim (30/15min) | Nome academia (80 chars) | N/A | Preview sem lock | Não | Não |
| `redeem_company_join_code` | authenticated | Sim | Aluno | Generic invalid | Sim (10/15min) | Retorna `company_id` | Sim + UNIQUE | **Sim** `FOR UPDATE` | Não promove admin |
| `get_owner_join_code` | authenticated | Sim | owner/admin membership | N/A | Não | **Retorna código completo** ao autorizado | N/A | N/A | **Não** para outra empresa se `assert` OK |
| `rotate_company_join_code` | authenticated | Sim | Idem | N/A | Não | Retorna novo código | N/A | N/A | **Não** se `assert` falha |
| `generate_company_join_code` | service_role (+GUC webhook) | N/A | Backend | N/A | N/A | N/A | Unicidade loop | N/A | Não |

### 2.2 Detalhes por função

**`preview_company_join_code`** (`022` L241–328)

1. **Executor:** `authenticated` (L327–328).
2. **Autenticação:** obrigatória (L254–256).
3. **Papel:** qualquer usuário autenticado — correto para aluno.
4. **Enumeração:** código inválido vs revogado unificado; **estados comerciais** diferenciados (**M-04**).
5. **Abuso:** rate limit por `actor_user_id` (L258–261).
6. **Sensível:** `company_display_name` (L303, L317) — aceitável; **não** expõe `join_code`.
7–10. Preview não muta licença; sem concorrência.

**`redeem_company_join_code`** (`022` L333–455)

1–2. Idem preview.
3. **Não** valida “só aluno” — owner pode resgatar e ganhar licença de aluno (**não** admin, mas consome vaga) — **Média** produto.
4. `invalid_code` genérico para not found/revoked (L368–374).
5. Rate limit (L350–353).
6. Retorna `company_id`, `seats_remaining` — uuid enumerável apenas para quem já conhece código.
7. `already_linked` antes de vagas (L392–402) — **correto**.
8. `FOR UPDATE` + count + insert (L361–416) — **correto**; constraint `unique_user_company` (L412) — proteção final.
9. Não verifica segunda academia (multi-vínculo) — **por design pendente** 024.5.
10. **Não** altera `gym_role`/`tenant_role` — **não** escala privilégio (L644–652 no trigger).

**`get_owner_join_code`** (`022` L460–509)

- Autorização: `assert_company_join_owner_or_admin(p_company_id)` (L484–486) — **não** permite outra academia se `p_company_id` fornecido corretamente.
- **Risco:** admin só por `company_memberships`; owner por `owner_id` — **M-05**.
- Expõe `join_code` completo no JSON (L497–498) — **intencional** para owner; cliente guarda em state React (**frontend**).

**`rotate_company_join_code`** (`022` L511–564)

- Mesma autorização; `FOR UPDATE` empresa (L530).
- Aluno sem permissão (L526–527).
- Licenças existentes não revogadas — **correto**.

**`generate_company_join_code`** (`022` L80–112)

- Apenas `service_role` (L111–112).
- Webhook Cakto chama via cliente service role — **correto** no código Edge (não deployado).

### 2.3 Risco: outra academia

| Ação | Outro tenant? | Evidência |
|------|---------------|-----------|
| Consultar join | Não (sem SELECT coluna; redeem exige código) | 022 L572 |
| Rotacionar | Não se `assert` false | L526–527 |
| `get_owner` | Não se `assert` false | L484–486 |
| Passar `p_company_id` de terceiros | Negado | `assert_company_join_owner_or_admin` |

---

## 3. Controle de licenças

| Requisito | Atendido? | Evidência |
|-----------|-----------|-----------|
| Só alunos ativos contam | **Parcial** | `count_company_student_licenses` = qualquer `active` (**M-02**) |
| PT/professor/admin sem vaga | **Parcial** | Join não cria licença para PT; legado `invite` não usa licença |
| Vínculo antes de vagas | **Sim** | L392–408 |
| Revalidar após `FOR UPDATE` | **Sim** (no mesmo bloco pós-lock) | L392+ |
| Duas adesões última vaga | **Mitigado** em RPC; **não testado** | L361–416 |
| Duplicata mesma academia | **Sim** | L392–402, ON CONFLICT L412–416 |
| `seat_role` no Hosted | **NÃO VERIFICADO** — coluna **ausente** no 022 (usa contagem bruta) | — |
| `company_memberships` no Hosted | **NÃO VERIFICADO** | INSERT redeem L418–423 |

---

## 4. Fluxos antigos ainda ativos (adesão sem join RPC)

| Caminho | Arquivo / função | Consome vaga? | Licença RPC join? |
|---------|------------------|---------------|-------------------|
| `redeem_master_code` no signup | `LoginPage.tsx` L673–683, `masterCodeService.ts` | Sim (se aluno) | **Não** |
| `validate_master_code` no signup | `LoginPage.tsx` L277–291 | — | **Não** |
| `acceptInvite` | `LoginPage.tsx` L764–770, `inviteService.ts` L135+ | **Não** | **Não** |
| `createInvite` → `?invite=` | `StudentManagementPage.tsx` L1206+ (personal), links antigos aluno removidos na UI | Parcial | **Não** |
| `redeem_academy_activation_code` | `activationCodeService.ts` L76 | Modelo 013 | **Não** |
| Cupom signup | `LoginPage.tsx` cupom/master L671–713 | N/A B2C | **Não** |
| `addCompanyLicense` / UPDATE licenças | `companyService.ts` L254+ | Manual | **Não** |
| `ActivationSuccessPage` + invite link | `ActivationSuccessPage.tsx` ~L180 | — | **Não** |
| `LandingPage` cupom | `LandingPage.tsx` | B2C | **Não** |
| `InviteCodeEntry` cupom | `InviteCodeEntry.tsx` | — | **Não** |
| `?invite=` URL | `LoginPage.tsx` L87–93 | Bloqueado mensagem; **acceptInvite** morto se `inviteInfo` null | Bypass reduzido |

**Crítico:** **`redeem_master_code` no cadastro** e **`acceptInvite`** (se `inviteInfo` for reposto) e **`inviteService` UPDATE `users`**** permitem vínculo **fora** do join.

---

## 5. Auditoria frontend

### 5.1 `joinCodeService.ts`

| Item | Avaliação |
|------|-----------|
| Só RPC, sem SELECT `companies` | OK |
| Erros RPC genéricos → `invalid_code` (L54–55, L105–106) | OK segurança; perde UX em `rate_limited` |
| Não loga código | OK |
| Cobertura testes | 7 casos mock — **TESTADO** unitário |

### 5.2 `AcademyJoinPage.tsx`

| Item | Avaliação |
|------|-----------|
| Exige user logado | OK |
| Preview → confirm → redeem | OK |
| `rate_limited` / `payment_required` | Mapeados via `mapJoinCodeError` parcial |

### 5.3 `AcademyJoinCodeAdmin.tsx`

| Item | Avaliação |
|------|-----------|
| Código completo em state/memória | OK para admin |
| UI mostra masked (L80) | OK |
| Rotação confirmação | OK |

### 5.4 `LoginPage.tsx` / `LandingPage.tsx`

| Item | Sev. |
|------|------|
| Cupom + master no signup | **Crítico** bypass |
| `acceptInvite` ainda no fluxo signup | **Alto** (código legado) |
| `?invite=` descontinuado na UI inicial | **Médio** (mensagem apenas) |

### 5.5 Inserção direta pelo cliente

| Local | Risco |
|-------|-------|
| `companyService.addCompanyLicense` | **Alto** se RLS/grants permitirem INSERT no Hosted |
| `inviteService.acceptInvite` UPDATE `users` | **Alto** sem licença |

---

## 6. Cakto e Stripe (código repo; **Edge não implantada**)

| Item | Avaliação | Evidência |
|------|-----------|-----------|
| Gera `join_code` | Sim | `cakto-webhook/index.ts` L414–433 |
| Não cria invite aluno (fluxo principal) | Sim | L455 comentário |
| Idempotência | Preservada | `cakto_webhooks` L130+ (padrão existente) |
| Duplicata join | Loop unicidade SQL + RPC | 022 L536–539 |
| Logs com código | **Média** — não loga join em claro; **ainda** `master_code` em metadata payments L470 | L468–473 |
| E-mail com join | Sim | `sendActivationEmail` joinCode |
| Stripe | **Sem alteração** | **COMPATÍVEL** |

**Risco:** `UPDATE companies.join_code` via service role após RPC — depende de coluna existir pós-migration (**NÃO APLICADO NO HOSTED**).

---

## 7. Testes e lacunas

| Suíte | Status |
|-------|--------|
| `joinCodeService.test.ts` (7) | **TESTADO** — mock RPC |
| Concorrência última vaga SQL | **NÃO TESTADO** |
| Integração RPC real | **NÃO TESTADO** (sem Postgres/local por regra) |
| Cenários 024.6 §11 (25) | **PENDENTE** |

---

## 8. Falhas por severidade

### Críticas

| ID | Descrição |
|----|-----------|
| C-01 | **Múltiplos caminhos de adesão** (`redeem_master_code`, `acceptInvite`, possível INSERT `company_licenses`) **contornam** `redeem_company_join_code` |
| C-02 | Helpers SQL **sem REVOKE EXECUTE** (**M-01**) — possível abuso se chamáveis |

### Altas

| ID | Descrição |
|----|-----------|
| A-01 | Contagem de vagas inclui **qualquer** licença ativa, não só aluno (**M-02**) |
| A-02 | `LoginPage` ainda promove **master_code** e **cupom** no cadastro |
| A-03 | Hosted **não confirmado** para apply da 022 (schema, 019, payment_status) |
| A-04 | `companyService` INSERT/UPDATE licenças no cliente — bypass de vagas se ACL fraca |

### Médias

| ID | Descrição |
|----|-----------|
| B-01 | Preview com erros comerciais distinguíveis (**M-04**) |
| B-02 | Admin `gym_role` sem `company_memberships` não gerencia join (**M-05**) |
| B-03 | Sincronização só `academias_id` no redeem (**M-06**) |
| B-04 | `ActivationSuccessPage` ainda incentiva `?invite=` |
| B-05 | Cakto metadata ainda grava `master_code` |

### Baixas

| ID | Descrição |
|----|-----------|
| L-01 | Sem RPC revoke dedicada; sem testes concorrência |
| L-02 | Formato hex vs Base32 na spec |

---

## 9. Correções priorizadas (só especificação — não implementadas nesta fase)

| Prioridade | Ação |
|------------|------|
| P0 | Remover/desativar `redeem_master_code` e `acceptInvite` do **fluxo aluno**; redirect para `#/academy-join` |
| P0 | `REVOKE EXECUTE` em todas as funções helper da 022 para `PUBLIC`, `anon`, `authenticated` |
| P1 | Adicionar `seat_role` ou filtrar contagem (só linhas criadas por redeem_join) |
| P1 | Bloquear INSERT/UPDATE cliente em `company_licenses` (RLS) — validar no Hosted |
| P1 | Executar Apêndice A 024.5.2 e ajustar whitelist `payment_status` |
| P2 | Unificar erros preview anti-enumeração |
| P2 | Backfill `company_memberships` para admins/owners |
| P2 | Testes SQL concorrência (staging) |
| P3 | Atualizar `ActivationSuccessPage`, `LandingPage`, metadata pagamento sem `master_code` |

---

## 10. Conclusão

**REPROVADO — CORREÇÕES NECESSÁRIAS**

A migration 022 e as RPCs de join no **repositório** formam uma base **tecnicamente razoável** para resgate transacional com lock e idempotência, mas o **sistema como um todo** ainda **não** opera com um único fluxo de adesão: caminhos legados permanecem ativos, a contagem de vagas é imprecisa, helpers SQL podem ficar expostos, e o **Hosted não foi validado** para receber a 022.

**Não aplicar a migration 022 em produção** até:

1. Fechar bypasses P0–P1 no app/SQL.  
2. Evidência Hosted (companies, constraints, ordem migrations).  
3. Testes de concorrência em ambiente autorizado.

---

## 11. Registro da fase 024.6.1

| Item | Valor |
|------|--------|
| Arquivo criado | `docs/FASE_024_6_1_AUDITORIA_CRITICA_JOIN_CODE.md` |
| Arquivos de código alterados | **Nenhum** |
| SQL / Hosted executado | **Nenhum** |
| Consulta remota ao Hosted pelo agente | **Não** |

---

**Fim do relatório FASE 024.6.1.**