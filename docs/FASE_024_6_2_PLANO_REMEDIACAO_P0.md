# FASE 024.6.2 — Plano de remediação dos bloqueadores P0 do `join_code`

**Projeto:** FitCoach.IA  
**Referências:** [024.6](./FASE_024_6_IMPLEMENTACAO_CODIGO_CONVITE.md) · [024.6.1](./FASE_024_6_1_AUDITORIA_CRITICA_JOIN_CODE.md) · [024.5.1](./FASE_024_5_1_FECHAMENTO_ARQUITETURAL_JOIN_CODE.md) · `supabase/migrations/022_join_code_shared_adhesion.sql`  
**Data:** 2026-11-24  
**Modo:** READ-ONLY — **nenhum arquivo de código alterado nesta fase**  
**Hosted:** **não consultado** nesta fase; classificação só com evidências **HOSTED (usuário)** em docs 023/024

---

## 1. Diagnóstico dos bloqueadores

| ID | Origem (024.6.1) | Bloqueador | Impacto |
|----|------------------|------------|---------|
| **P0-A** | C-01, A-02, A-04 | Adesão de **aluno** ainda possível sem `redeem_company_join_code` | Vagas, pagamento e auditoria inconsistentes |
| **P0-B** | C-02, M-01 | Helpers SQL da 022 **sem** `REVOKE EXECUTE` | Chamada direta por `authenticated` contorna rate limit / locks das RPCs |
| **P0-C** | M-02, A-01 | `count_company_student_licenses` = todo `company_licenses.active` | Admin/master e legado consomem vaga na contagem |
| **P1-M** | 024.6 §11, 024.5.1 §3 | Multi-academia / campos singulares em `users` | Segundo vínculo negado ou estado incoerente |
| **P1-H** | A-03, 024.6.1 §1.4 | Apply da 022 **sem** evidência Hosted completa | Falha de migration, RLS divergente, `payment_status` incorreto |

**Veredicto da 024.6.1:** REPROVADO — este plano define **como** sair do reprovado **sem** implementar ainda.

**Restrição de produto (fase 024.6.2):** *Não remover funcionalidades existentes* — correções devem **desligar caminhos de aluno**, **preservar** owners/admins/PT/B2C já pagantes e manter tabelas/RPCs legadas até cutover estável (deprecação + redirect, não DROP).

---

## 2. Matriz de bypasses (P0-A)

Evidência: código atual no repositório; achados **C-01** em [024.6.1 §4](./FASE_024_6_1_AUDITORIA_CRITICA_JOIN_CODE.md).

| # | Caminho | Arquivo / RPC | Vínculo aluno? | Cria `company_licenses`? | Verifica `max_licenses`? | Verifica assinatura/pagamento? | Privilégio admin? | Passa por `redeem_company_join_code`? | Proposta (sem remover feature) |
|---|---------|---------------|----------------|-------------------------|-------------------------|--------------------------------|-------------------|--------------------------------------|--------------------------------|
| B1 | **Master no signup** | `LoginPage.tsx` L671–693 → `masterCodeService` → `redeem_master_code` | **Sim** (não-admin) | **Sim** | **Sim** (`get_active_licenses_count`) | Só `companies.status` | **Sim** (email/owner) | **Não** | UI: campo “código academia” no signup → texto + link `#/academy-join`. Manter master só em fluxo **owner** pós-login (claim). SQL: deprecar `redeem_master_code` para papel aluno (ver etapa A.3). |
| B2 | **`validate_master_code` no signup** | `LoginPage.tsx` L277–291, `masterCodeService.ts` L32 | Preview vínculo | Não | Parcial (preview 011) | Parcial | Não | **Não** | Remover do wizard aluno; manter RPC para admin/owner se necessário. 022 já prevê REVOKE `anon` L705–714. |
| B3 | **Cupom B2C no signup** | `LoginPage.tsx` L694–713, `couponService`, `LandingPage.tsx` L162+ | **Não** (B2C plano) | Não | N/A | Via RPC cupom | Não | **Não** | **Preservar** cupom para plano individual; **não** tratar como adesão academia. Documentar separação; opcional redirect texto “código academia ≠ cupom”. |
| B4 | **`acceptInvite` aluno** | `inviteService.ts` L135–240; `LoginPage.tsx` L764–770 | **Sim** (`student`) | **Não** | **Não** | **Não** | Não (só `tenant_role`) | **Não** | `?invite=` já zera estado L87–94 — **acceptInvite inerte** se `inviteInfo` nunca é setado (grep: só `setInviteInfo(null)`). **Formalizar:** não reintroduzir `validateInvite` no mount; student `acceptInvite` retorna erro “use join code”. **Manter** `createInvite(..., 'personal')` em `StudentManagementPage.tsx` L1204+. |
| B5 | **RPC 013** | `activationCodeService.ts` L76 → `redeem_academy_activation_code` | **Sim** (modelo `academy_subscriptions`) | **Não** (usa `student_academy_links`) | **Sim** (`licenses_used`) | Status assinatura | Não | **Não** | **Preservar** para titular legado 013; **bloquear** uso com código que mapeia para mesma academia já em `companies` (fase D). Novos alunos B2B Cakto → só join. UI: `ActivationScreen.tsx` — mensagem se produto for B2B companies. |
| B6 | **Signup `supabaseService`** | `supabaseService.ts` L1104 `validateAndActivateCode` | Se código academia 013 | Via RPC 013 | Via RPC 013 | Via RPC 013 | Não | **Não** | Mesmo que B5; não chamar 013 quando input for `FC-` (join) ou fluxo companies. |
| B7 | **`addCompanyLicense`** | `companyService.ts` L254–339 | **Sim** | **Sim** (INSERT/UPDATE cliente) | Count sem `FOR UPDATE` | `companies.status` | Não | **Não** | **Deprecar** chamadas; função passa a chamar RPC futura ou falhar com mensagem. Migration: REVOKE INSERT/UPDATE em `company_licenses` para `authenticated` (validar Hosted C.05). Repo legado: só SELECT policies em `migration_criar_companies_licenses.sql` L223–246 — **INSERT cliente não está na policy listada**; risco depende do que está no Hosted (**NÃO VERIFICADA**). |
| B8 | **`academy_subscriptions` UI** | `StudentManagementPage.tsx` `activationCode` L931+ | Depende do fluxo | Modelo paralelo | Parcial | Parcial | Não | **Não** | Exibir join code (já `AcademyJoinCodeAdmin`); legado 013 só se assinatura 013 ainda ativa no tenant. |
| B9 | **Convite `invites` (SELECT)** | `inviteService.validateInvite` L95–99 | Se aceito | Não | Não | Não | PT possível | **Não** | RLS `invites` — confirmar Hosted; student path desligado em B4. |

### 2.1 Quem **não** deve ser afetado

| Grupo | Preservação |
|-------|-------------|
| **Owner / admin companies** | Claim via owner (`redeem_master` admin branch `011` L137–142) ou webhook; `get_owner_join_code` / rotação |
| **PT** | `createInvite` role `personal` + `acceptInvite` quando `invitedRole === 'personal'` (sem licença aluno) |
| **Aluno já em `company_licenses`** | `already_linked` na redeem L392–402; sem migrar licenças |
| **B2C cupom / Stripe** | Fluxos `validate_and_apply_coupon`, `user_subscriptions` inalterados para **não-academia** |
| **013 legado** | Usuários já em `student_academy_links` até migração explícita (P1) |

### 2.2 Critério P0-A

**Toda nova adesão de aluno ao modelo `companies` + vaga** passa por `preview_company_join_code` → `redeem_company_join_code` autenticado, exceto usuários cobertos por política de **grandfathering** documentada (licença já ativa).

---

## 3. Matriz de permissões das RPCs e helpers (P0-B)

### 3.1 Estado atual na 022 (repositório)

| Função | SECURITY | search_path | Grants explícitos na 022 | Evidência |
|--------|----------|-------------|---------------------------|-----------|
| `generate_company_join_code` | DEFINER | `pg_catalog, public` | REVOKE PUBLIC; GRANT `service_role` | L80–112 |
| `normalize_join_code` | INVOKER (sql) | default | **Nenhum** | L117–123 |
| `count_company_student_licenses` | DEFINER | `pg_catalog, public` | **Nenhum** | L125–136 |
| `is_company_payment_allowed` | INVOKER (sql) | default | **Nenhum** | L138–145 |
| `company_join_rate_limited` | DEFINER | `pg_catalog, public` | **Nenhum** | L147–165 |
| `log_join_code_attempt` | DEFINER | `pg_catalog, public` | **Nenhum** | L167–177 |
| `resolve_company_for_join_code` | DEFINER | `pg_catalog, public` | **Nenhum** | L179–201 |
| `assert_company_join_owner_or_admin` | DEFINER | `pg_catalog, public` | **Nenhum** | L203–236 |
| `preview_company_join_code` | DEFINER | `pg_catalog, public` | REVOKE PUBLIC, anon; GRANT `authenticated` | L326–328 |
| `redeem_company_join_code` | DEFINER | `pg_catalog, public` | idem | L453–455 |
| `get_owner_join_code` | DEFINER | `pg_catalog, public` | idem | L507–509 |
| `rotate_company_join_code` | DEFINER | `pg_catalog, public` | idem | L562–564 |

**Achado M-01 / C-02:** helpers DEFINER sem `REVOKE` → em PostgreSQL, `PUBLIC` costuma ter EXECUTE por default em funções — risco de **enumeração** (`resolve_company_for_join_code`), **log falso** (`log_join_code_attempt`), **bypass de assert** se retorno for consultável.

### 3.2 Matriz alvo (proposta — migration `022b_join_code_privilege_hardening.sql` ou bloco final da 022 corrigida)

| Função | `anon` | `authenticated` | `service_role` | Cliente chama direto? |
|--------|--------|-------------------|----------------|------------------------|
| `preview_company_join_code` | ❌ | ✅ | ❌ | **Sim** |
| `redeem_company_join_code` | ❌ | ✅ | ❌ | **Sim** |
| `get_owner_join_code` | ❌ | ✅ | ❌ | **Sim** |
| `rotate_company_join_code` | ❌ | ✅ | ❌ | **Sim** |
| `generate_company_join_code` | ❌ | ❌ | ✅ | **Não** (webhook) |
| `normalize_join_code` | ❌ | ❌ | ❌ | **Interna** (ou INVOKER sem grant) |
| `count_company_student_licenses` | ❌ | ❌ | ❌ | **Interna** |
| `is_company_payment_allowed` | ❌ | ❌ | ❌ | **Interna** |
| `company_join_rate_limited` | ❌ | ❌ | ❌ | **Interna** |
| `log_join_code_attempt` | ❌ | ❌ | ❌ | **Interna** |
| `resolve_company_for_join_code` | ❌ | ❌ | ❌ | **Interna** |
| `assert_company_join_owner_or_admin` | ❌ | ❌ | ❌ | **Interna** |

**Padrão SQL proposto (cada helper):**

```sql
REVOKE ALL ON FUNCTION public.<name>(...) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.<name>(...) FROM anon, authenticated;
-- sem GRANT → só owner/superuser e chamadas de outras funções mesmo role
```

**Legado a revisar na mesma etapa (fora 022, ainda chamável):**

| Função | Evidência repo | Proposta |
|--------|----------------|----------|
| `validate_master_code` | `011` GRANT authenticated; 022 REVOKE anon | Manter authenticated **só** até UI owner; avaliar negar alunos via lógica interna |
| `redeem_master_code` | `011` L168–169 GRANT authenticated | Restringir ramo aluno; manter admin/owner |
| `get_active_licenses_count` | `024.4` — EXEC `anon`/`authenticated` no Hosted **NÃO VERIFICADA** | Apêndice C.06/C.07; REVOKE cliente se existir |

### 3.3 Checklist DEFINER (todas as RPCs join)

| Controle | Estado 022 | Ação |
|----------|------------|------|
| `auth.uid()` nulo → erro | Sim redeem/preview L346–348 | Manter |
| `search_path` fixo | Sim | Manter |
| Sem retorno de `join_code` em preview | Sim | Manter |
| `assert` multi-tenant em rotate/get | Sim L484–486 | Manter |
| Helpers não invocáveis por cliente | **Não** | **P0-B** |

---

## 4. Diagnóstico da contagem de vagas (P0-C)

### 4.1 Implementação atual

```125:136:supabase/migrations/022_join_code_shared_adhesion.sql
CREATE OR REPLACE FUNCTION public.count_company_student_licenses(p_company_id UUID)
...
  SELECT COUNT(*)::INTEGER
  FROM public.company_licenses cl
  WHERE cl.company_id = p_company_id
    AND cl.status = 'active';
```

- **Divergência** com [024.5.1 §3.1](./FASE_024_5_1_FECHAMENTO_ARQUITETURAL_JOIN_CODE.md): decisão **D1/D seat_role** — contar só aluno.
- `redeem_company_join_code` insere `company_memberships` com `consumes_seat = false` (L418–419) e licença em `company_licenses` — **vaga = licença**, não membership.
- `redeem_master_code` (`011` L147–148): INSERT licença para não-admin; admin **não** insere licença — mas licenças antigas de admin ainda contam em P0-C.

### 4.2 Hosted — `seat_role`

| Item | Classificação |
|------|----------------|
| Coluna `seat_role` em `company_licenses` | **NÃO VERIFICADA** (Apêndice C.02 não colado pelo usuário) |
| Conteúdo atual de licenças (só aluno vs misto) | **NÃO VERIFICADA** |

**Não presumir** coluna no Hosted. Plano em duas faixas:

| Faixa | Condição Hosted | Ação |
|-------|-----------------|------|
| **C-a** | Coluna ausente | Migration adiciona `seat_role TEXT NOT NULL DEFAULT 'student' CHECK (...)` + backfill: linhas onde `user_id = companies.owner_id` ou `users.gym_role IN ('admin','trainer')` → `seat_role != 'student'` ou remover linha admin |
| **C-b** | Coluna já existe (improvável) | Alinhar CHECK e funções |

### 4.3 Funções a unificar

| Função | Uso | Correção |
|--------|-----|----------|
| `count_company_student_licenses` | preview/redeem 022 | `AND seat_role = 'student'` (ou equivalente sem coluna: subquery usuários com membership staff **excluídos** — mais frágil) |
| `get_active_licenses_count` | `redeem_master_code` 011 L129 | Mesmo filtro — **evitar dupla FSOT** (024.4) |
| `companyService.addCompanyLicense` count L280–284 | Cliente | Alinhar ou desligar (P0-A) |

### 4.4 `company_memberships` na contagem

- Staff: `role IN ('owner','admin','instructor','personal_trainer')`, `consumes_seat = false` — **não** devem entrar na contagem.
- Aluno redeem: licença **obrigatória**; membership `role=student` é metadado de autorização futura, não contador.

### 4.5 Concorrência (inalterada na correção)

Ordem redeem L361–416 já: `FOR UPDATE` empresa → checagem licença existente → count → INSERT → `unique_user_company`.  
**Testes obrigatórios** pós-correção: dois `redeem` simultâneos na última vaga (staging).

---

## 5. P1 — Multiacademia e vínculos

### 5.1 Dependências mapeadas

| Mecanismo | Evidência | Efeito |
|-----------|-----------|--------|
| `idx_student_academy_one_active` | `013` L48–50 | **Um** vínculo `student_academy_links` ativo por aluno |
| `redeem_academy_activation_code` | `013` L118–120 | Bloqueia segundo vínculo 013 |
| `acceptInvite` | `inviteService.ts` L157–167 | Bloqueia se `users.academy_id` ≠ nova |
| `redeem_company_join_code` | 022 L428–432 | Só `academias_id`; **não** bloqueia licença em outra company |
| `unique_user_company` | repo `migration_criar_companies_licenses.sql` | Permite **múltiplas empresas** (uma linha por par) — **COMPATÍVEL COM EVIDÊNCIA** repo |
| `users.gym_id` / `academy_id` / `academias_id` | redeem join só última; master seta todos (`011` L155–157) | Autorização app pode ler campo **singular** errado |

### 5.2 Estratégia proposta (sem quebrar existentes)

1. **FSOT autorização:** `EXISTS (company_licenses active OR company_memberships active staff)` por `company_id` — alinhar `novoAiAccessService` / `academyLimitsService` (inventário na implementação).
2. **Campos singulares:** tratar `academias_id` como “última academia usada na UI”; guards usam lista via RPC nova `get_user_company_links` (leitura apenas) ou SELECT memberships permitido.
3. **013 vs companies:** não fundir na P0; P1 documenta coexistência até sunset 013.
4. **Segundo join:** produto decide (024.5 pendente); tecnicamente `unique_user_company` **permite** multi; remover bloqueio `acceptInvite` **não** é P0.

---

## 6. P1 — Compatibilidade Hosted

Classificação **somente** com evidências documentadas (usuário).

| Dependência | Status | Fonte |
|-------------|--------|-------|
| `schema_migrations` ausente | **CONFIRMADA** | FASE_023 C4.2 Bloco 1 |
| Colunas gate cupom/users | **CONFIRMADA** | C4.2.2 |
| CRUD `anon` em `coupons` / `user_coupon_links` | **CONFIRMADA** (pré-021) | C4.2.1 Bloco 5 |
| Triggers increment/decrement cupom | **CONFIRMADA** | C4.2.1 Bloco 3.1 |
| `companies` / `company_licenses` existem | **NÃO VERIFICADA** | Apêndice A/C.02 pendente |
| `join_code`, `company_memberships` | **NÃO VERIFICADA** | Pré-022 |
| `protect_users_billing_columns` 019+ | **NÃO VERIFICADA** | C.09 / ordem migrations |
| `payment_status` valores | **NÃO VERIFICADA** | C.08 |
| `validate_master_code` para `anon` Hosted | **INCOMPATÍVEL** com 022 local | Relato 024.6 + 022 L705 |
| `get_active_licenses_count` EXEC cliente | **NÃO VERIFICADA** | C.07 |
| RLS `company_licenses` INSERT cliente | **NÃO VERIFICADA** | C.04, C.05 |

**Não recomendar apply da 022** enquanto:

1. Ordem **010–019** (mínimo **019** para trigger INSERT) não estiver **CONFIRMADA**.
2. C.02/C.08 não validarem colunas e `payment_status`.
3. P0-A/P0-B/P0-C não tiverem migrations **`022b`** (ou 022 corrigida) no repo + staging testado.

### 6.1 Consultas Apêndice A ainda necessárias (READ-ONLY usuário)

Prioridade para **gate 022**:

| Bloco | Objetivo |
|-------|----------|
| **A.1** / existência tabelas | `companies`, `company_licenses` |
| **C.02** | Colunas `join_code*`, `payment_status`, `expires_at` |
| **C.04** | Policies `companies`, `company_licenses`, `invites` |
| **C.05** | Privilégios INSERT/UPDATE `company_licenses` |
| **C.06** | EXEC `generate_company_join_code` (pós-deploy função) |
| **C.07** | Versão `redeem_master_code` / `get_active_licenses_count` |
| **C.08** | Distribuição `payment_status` |
| **C.09** | Trigger `protect_users_billing_columns` |
| **C.12–C.14** (se existirem no 024.5.2) | Constraints `unique_user_company`, índices join |

---

## 7. Plano de execução (etapas A–G)

### Etapa A — Fechamento bypasses adesão (P0-A)

| Item | Detalhe |
|------|---------|
| **Arquivos** | `pages/LoginPage.tsx`, `pages/LandingPage.tsx`, `pages/ActivationScreen.tsx`, `pages/ActivationSuccessPage.tsx`, `services/masterCodeService.ts`, `services/inviteService.ts`, `services/supabaseService.ts`, `components/InviteCodeEntry.tsx` (se usado) |
| **Funções/RPC** | `redeem_master_code`, `validate_master_code`, `acceptInvite`, `redeem_academy_activation_code` (só escopo aluno companies) |
| **Alterações** | Redirect/copy para `#/academy-join`; signup sem master para aluno; `acceptInvite` rejeita `student`; 013 só se tenant legado |
| **Dependências** | RPC join deployadas (022 apply staging) |
| **Riscos** | Owners que hoje usam master no signup — oferecer fluxo admin alternativo |
| **Testes** | E2E: signup + join; signup com master admin; PT invite; cupom B2C |
| **Conclusão** | Nenhum teste manual cria licença aluno sem redeem join (exceto grandfathering) |
| **Repo vs Hosted** | **Só repo** para UI; **SQL** para restringir `redeem_master_code` ramo aluno |

### Etapa B — Segurança helpers (P0-B)

| Item | Detalhe |
|------|---------|
| **Arquivos** | `supabase/migrations/022b_join_code_privilege_hardening.sql` (novo) |
| **Alterações** | REVOKE EXECUTE helpers; opcional marcar `normalize_join_code` **PARALLEL SAFE** interno |
| **Dependências** | 022 apply |
| **Riscos** | Quebrar se algum cliente chamava helper (grep repo: **nenhum** TS) |
| **Testes** | `has_function_privilege('authenticated', ...)` READ-ONLY; Jest inalterado |
| **Conclusão** | C.06 estendido com lista helpers = false para authenticated |
| **Hosted** | Validar pós-apply |

### Etapa C — Contagem vagas (P0-C)

| Item | Detalhe |
|------|---------|
| **Arquivos** | `022b` ou `023_seat_role_and_license_count.sql` |
| **Alterações** | `seat_role`; backfill; `count_company_student_licenses`; `get_active_licenses_count`; preview/redeem/master |
| **Dependências** | C.02 confirma colunas existentes |
| **Riscos** | Backfill errado → bloquear vagas legítimas |
| **Testes** | SQL: owner com licença fantasma; admin sem vaga; N alunos = max |
| **Conclusão** | Contagem = apenas `seat_role=student` AND `active` |
| **Hosted** | Backfill script service_role após análise DISTINCT licenças |

### Etapa D — Compatibilidade fluxos antigos

| Item | Detalhe |
|------|---------|
| **Arquivos** | `docs/MIGRATIONS_BILLING_ORDER.md`, serviços legados, páginas activation |
| **Alterações** | Matriz “qual fluxo para qual tenant”; sunset gradual 013; invites só PT |
| **Testes** | Regressão 013 com usuário fixture; master admin |
| **Conclusão** | Documentação + feature flags; sem DROP tabelas |

### Etapa E — Multiacademia (P1)

| Item | Detalhe |
|------|---------|
| **Arquivos** | `inviteService.ts`, hooks permissão, `redeem` 022, possível RPC `list_user_companies` |
| **Alterações** | Autorização por vínculos; sync opcional campos singulares |
| **Hosted** | Confirmar `unique_user_company` (C.12) |
| **Conclusão** | Guards não dependem só de `academy_id` |

### Etapa F — Cakto / pagamentos

| Item | Detalhe |
|------|---------|
| **Arquivos** | `supabase/functions/cakto-webhook/index.ts` |
| **Alterações** | Já gera join_code (024.6); remover metadata `master_code` exposto (P2 B-05); idempotência preservada |
| **Deploy** | **Depende** Hosted secrets + 022 |
| **Testes** | Webhook replay; empresa duplicada |
| **Stripe** | Sem mudança (024.6) |

### Etapa G — Testes e auditoria final

| Item | Detalhe |
|------|---------|
| **Arquivos** | `services/__tests__/joinCodeService.test.ts`, novo `supabase/tests/join_code_concurrency.sql`, repetir **024.6.1** |
| **Critério GO** | 024.6.1 → APROVADO COM RESSALVAS mínimo; P0-A/B/C fechados em staging |

---

## 8. Arquivos previstos na implementação futura

| Arquivo | Etapa |
|---------|-------|
| `supabase/migrations/022b_join_code_privilege_hardening.sql` | B |
| `supabase/migrations/023_seat_role_license_count.sql` (nome sugestivo) | C |
| `pages/LoginPage.tsx` | A |
| `pages/LandingPage.tsx` | A |
| `services/masterCodeService.ts` | A |
| `services/inviteService.ts` | A, E |
| `services/companyService.ts` | A, C |
| `services/supabaseService.ts` | A |
| `pages/ActivationScreen.tsx` | A, D |
| `pages/ActivationSuccessPage.tsx` | A, D |
| `supabase/functions/cakto-webhook/index.ts` | F |
| `services/__tests__/joinCodeService.test.ts` | G |
| `supabase/tests/join_code_*.sql` | G |
| `docs/MIGRATIONS_BILLING_ORDER.md` | B, C |

**Não alterados neste plano:** `022_join_code_shared_adhesion.sql` original permanece histórico; correções em **022b/023** para não reescrever apply já ensaiado.

---

## 9. Migrations necessárias (resumo)

| Migration | Conteúdo | Bloqueador |
|-----------|----------|------------|
| **022** (existente) | join_code base | Pré-requisito |
| **022b** | REVOKE helpers; opcional fix `resolve_company` NOT FOUND | P0-B |
| **023** | `seat_role` + contagens + RLS `company_licenses` INSERT | P0-C, P0-A |
| **023b** (opcional) | `redeem_master_code` negar INSERT aluno / exigir join | P0-A |
| **024** (opcional P1) | RPC `list_user_company_links` | P1-M |

Ordem documentar em `MIGRATIONS_BILLING_ORDER.md` após autorização.

---

## 10. Testes de regressão

| Suite | Cobre |
|-------|--------|
| `joinCodeService.test.ts` | Mapeamento erros RPC |
| Novos testes `masterCodeService` | Aluno negado pós-023b |
| `activationCodeService.test.ts` | 013 intacto |
| SQL concorrência última vaga | P0-C |
| `npm run build` | UI A |
| Cenários 024.6 §13 (25) | G |
| Apêndice A pós-apply | Hosted READ-ONLY |

---

## 11. Critérios para remediação aprovada

| # | Critério |
|---|----------|
| R1 | P0-A: matriz bypass B1–B7 **fechada** para aluno novo em staging |
| R2 | P0-B: authenticated **sem** EXECUTE em helpers (evidência C.06) |
| R3 | P0-C: contagem aluno = licenças student ativas; teste última vaga |
| R4 | 022 + 022b (+023) aplicadas em **staging**, não prod sem GO |
| R5 | Apêndice A C.02, C.05, C.08 **CONFIRMADOS** |
| R6 | Cakto webhook staging provisiona `join_code` sem invite aluno |
| R7 | Re-auditoria tipo 024.6.1 com veredicto ≠ REPROVADO |

---

## 12. Condição de encerramento (024.6.2)

### P0 — solução definida no planejamento

| Bloqueador | Solução definida? |
|------------|-------------------|
| **P0-A** Bypasses | **Sim** — matriz §2 + etapa A + SQL 023b opcional |
| **P0-B** Helpers | **Sim** — matriz §3.2 + migration 022b |
| **P0-C** Vagas | **Sim** — `seat_role` + unificar contagens §4 |

### P0 — ainda sem solução **implementada**

Toda a coluna acima permanece **não implementada** até fase autorizada.

### P1 pendentes (planejados, não bloqueiam desenho P0)

- Multiacademia (§5)
- Anti-enumeração preview (M-04)
- Backfill `company_memberships` admin legado (M-05)
- Sync `gym_id`/`academy_id` no redeem (M-06)
- Hardening cupom Hosted pós-021 (evidência CONFIRMADA gap)

### Consultas Hosted necessárias

C.02, C.04, C.05, C.07, C.08, C.09, constraints `company_licenses` (Apêndice 024.5.2); confirmar ordem migrations 010–019 no projeto.

### Riscos que impedem apply da 022 **hoje**

1. Bypasses P0-A ativos no frontend + `redeem_master_code` aluno.  
2. Helpers expostos P0-B.  
3. Contagem vagas incorreta P0-C.  
4. Schema/trigger/payment_status **NÃO VERIFICADOS** no Hosted.  
5. Webhook join_code **não deployado** — prod seguiria invites/master legado.

---

## 13. Registro da fase

| Item | Valor |
|------|--------|
| Documento criado | `docs/FASE_024_6_2_PLANO_REMEDIACAO_P0.md` |
| Código / SQL alterado | **Nenhum** |
| Próximo passo | **Autorização expressa** para implementação (fase 024.6.3 ou equivalente) |

---

**Fim do plano FASE 024.6.2. Aguardando autorização para implementar.**