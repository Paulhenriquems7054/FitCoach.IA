# FASE 024.2 — Definição da fonte única B2B e especificação do convite compartilhado

**Projeto:** FitCoach.IA  
**Data:** 2026-11-24  
**Pré-requisito:** [`FASE_024_1_AUDITORIA_ARQUITETURA_ACESSO_CONVITES.md`](./FASE_024_1_AUDITORIA_ARQUITETURA_ACESSO_CONVITES.md)  
**Escopo:** READ-ONLY — somente este arquivo foi criado  
**Hosted:** não consultado nesta fase  

---

## 1. Resumo executivo

### Decisão proposta (fundamentada no repositório)

| Domínio | Fonte única da verdade (FSOT) | Evidência principal |
|---------|------------------------------|---------------------|
| **Academia B2B (entidade comercial)** | `public.companies` | `cakto-webhook/index.ts` cria academia; `companyService.ts`; `StudentManagementPage` stats |
| **Vagas / licenças de aluno** | `public.company_licenses` + `companies.max_licenses` | `get_active_licenses_count()`; `redeem_master_code` (011); `addCompanyLicense` |
| **Código compartilhado (adesão aluno)** | **`companies.master_code`** (hoje) **ou** coluna dedicada derivada do mesmo gerador — **não** `invites` | `generate_master_code()`; `redeem_master_code`; UNIQUE em `master_code` |
| **Assinatura financeira academia** | `companies` (`payment_status`, `expires_at`, `cakto_*`) + `payments`/`invoices` via webhook | Webhook Cakto academia |
| **Plano / limites comerciais** | `companies.plan_type`, `plan_name`, `max_licenses`; catálogo `subscription_plans` / `app_plans` nos webhooks | `CONFIGURAR_PLANOS_ACADEMIAS.sql`, webhook |
| **Acesso aluno à features (runtime)** | `users` + `get_student_academy_access` **ou** licença ativa em `company_licenses` + `academiaLimitsService` | `subscriptionService.ts`; RPC 016 |

### Modelo paralelo a **consolidar / aposentar**

| Estrutura | Papel no repo | Relação com FSOT |
|-----------|---------------|------------------|
| `academy_subscriptions` + `student_academy_links` | Migrations **012b–015**, RPC **013/014** | **Não** alimentada pelo webhook Cakto (grep Edge: **zero** referências). Caminho **`activationCodeService`** — alinhado conceitualmente ao convite compartilhado, mas **órfão** do fluxo comercial atual. |
| `invites` + `invite_usages` | Convite **uso único**, validação **cliente** | **Substituir** pelo resgate RPC compartilhado. |
| `coupons` / `user_coupon_links` | B2C / legado Cakto | **Aposentar** (produto 024). **Não** aplicar 020a/b/021. |

### Código compartilhado

O repositório **já implementa** adesão por código compartilhado com vagas no servidor via **`redeem_master_code`** (`011_phase1_gap_closure.sql`), atrelado a **`companies.master_code`**. A documentação em `CODIGOS_CONVITE_ACADEMIA.md` afirma que alunos não usam `master_code`, mas a **RPC contradiz** para alunos não-admin (INSERT em `company_licenses`). O fluxo dominante na UI (`LoginPage` + `inviteService`) **não usa** essa RPC.

### Multi-vínculo

- **`company_licenses`:** `UNIQUE (company_id, user_id)` — **permite** o mesmo usuário em **várias** academias (várias linhas). Evidência: `migration_criar_companies_licenses.sql` L105–106.
- **`student_academy_links`:** índice **um** `active` por `student_user_id` (`012b`, `013`) — **impede** multi-academia no modelo 012b.
- **`users.academy_id` / `gym_id`:** campo **singular**; `redeem_master_code` e `acceptInvite` **sobrescrevem** — **impede** modelo “várias academias ativas” sem redesign.

### Conclusão da fase

**FSOT B2B = `companies` + `company_licenses`**, com evolução do par **`preview_*` / `redeem_*`** inspirado em **011 + 013** (transação, `FOR UPDATE`, idempotência). **`academy_subscriptions`** vira **candidata a fusão ou aposentadoria** após confirmação Hosted. **Cupons:** matriz de aposentadoria na §10.

---

## 2. Evidências — estrutura `companies`

### 2.1 Schema (repositório)

| Campo | Função | Fonte |
|-------|--------|-------|
| `id` | PK academia | `migration_criar_companies_licenses.sql` |
| `name`, `email`, `phone`, `cnpj`, `address` | Cadastro | idem |
| `plan_type`, `plan_name` | Plano contratado | CHECK IN academy_* slugs |
| `max_licenses` | Teto de vagas | NOT NULL |
| `master_code` | Código **único** `ACADEMIA-XXX` | UNIQUE; `generate_master_code()` |
| `status` | `active` / `suspended` / `cancelled` | |
| `payment_status`, `cakto_*`, `monthly_amount` | Pagamento Cakto | |
| `started_at`, `expires_at`, `cancelled_at`, `next_billing_date` | Ciclo de vida | |
| `owner_id` | Admin academia | FK `users` |
| `subscription_id` | Ligação opcional `user_subscriptions` | |

### 2.2 Vínculo aluno — `company_licenses`

| Campo | Função |
|-------|--------|
| `company_id`, `user_id` | Par único (`unique_user_company`) |
| `status` | `active` / `revoked` / `expired` |
| `activated_at`, `revoked_at` | Desligamento → `revokeCompanyLicense` decrementa via status |

**Contagem de vagas:** `get_active_licenses_count(company_uuid)` — COUNT `company_licenses` WHERE `status = 'active'` (`migration_criar_companies_licenses.sql` L150+).

### 2.3 RPCs e SQL

| RPC | Função | Arquivo |
|-----|--------|---------|
| `generate_master_code()` | Gera `master_code` único | `migration_criar_companies_licenses.sql` |
| `validate_master_code(TEXT)` | Preview vagas + plano | `011_phase1_gap_closure.sql` L55+ |
| `redeem_master_code(TEXT)` | Resgate transacional; `FOR UPDATE` implícito via SELECT+INSERT | `011` L100+ |
| `get_active_licenses_count(UUID)` | Vagas usadas | companies migration |

### 2.4 TypeScript / UI

| Consumidor | Uso |
|------------|-----|
| `supabase/functions/cakto-webhook/index.ts` | INSERT `companies` pós-pagamento academia (~L385) |
| `services/companyService.ts` | CRUD, `addCompanyLicense`, `getCompanyLicenseStats`, revogação |
| `services/masterCodeService.ts` | `validate_master_code`, `redeem_master_code` |
| `pages/StudentManagementPage.tsx` | `getCompanyByUserId`, stats licenças |
| `services/academiaLimitsService.ts` | SELECT `companies` para limites IA |
| `services/subscriptionValidationMiddleware.ts` | Valida empresa ativa |
| `pages/ActivationSuccessPage.tsx` | SELECT `companies` |

### 2.5 Renovação / cancelamento / inadimplência

| Mecanismo | Evidência |
|-----------|-----------|
| Expiração empresa | `companies.expires_at`; `migration_revogar_acesso_automatico.sql` (legado) |
| Cancelamento licença | `companyService.revokeCompanyLicense` |
| Webhook Cakto | Atualiza pagamento na compra; **NÃO VERIFICADO** renovação recorrente automática no mesmo arquivo |
| `cancellationService.ts` | Providers `master_code`, `activation_code` |

---

## 3. Evidências — estrutura `academy_subscriptions`

### 3.1 Schema (012b baseline)

| Campo | Função |
|-------|--------|
| `id`, `academy_email`, `plan_slug`, `plan_group` | Assinatura por email |
| `max_licenses`, `licenses_used` | Contador **armazenado** (incremento no redeem) |
| `activation_code` | TEXT **UNIQUE** — código compartilhado |
| `status`, `cakto_*`, `amount_paid` | Comercial |

### 3.2 Vínculo — `student_academy_links`

| Regra | Evidência |
|-------|-----------|
| FK `academy_subscription_id` | `012b` |
| `UNIQUE (user_id, coupon_id)` em cupons — aqui `unique_user_coupon_link` em links legado cupom; links: **idx_student_academy_one_active** — **1 ativo global** por aluno |
| RLS: SELECT próprio; INSERT **removido** no cliente em 013/014 | |

### 3.3 RPCs 013 / 014

| RPC | Comportamento |
|-----|----------------|
| `preview_academy_activation_code` | Valida `status`, `licenses_used >= max_licenses` |
| `redeem_academy_activation_code` | `auth.uid()`, `FOR UPDATE`, INSERT link, `licenses_used++` |
| `get_student_academy_access` | JSON sem `activation_code` |

### 3.4 Consumo no app

| Camada | Evidência |
|--------|-----------|
| Edge Cakto/Stripe | **Nenhuma** referência a `academy_subscriptions` (`grep supabase/functions`) |
| TypeScript app | **Somente** `activationCodeService.ts` + testes `academyAccessConfidentiality` |
| UI | `ActivationScreen.tsx` → `validateAndActivateCode` |

### 3.5 Geração de `activation_code`

- Comentário legado: Edge Function (`migration_criar_sistema_ativacao_academias.sql` L28).
- **NÃO VERIFICADO** função de geração automática no webhook atual.

---

## 4. Matriz comparativa `companies` × `academy_subscriptions`

| Critério | `companies` + `company_licenses` | `academy_subscriptions` + `student_academy_links` |
|----------|-----------------------------------|-----------------------------------------------------|
| Criação pós-venda Cakto | **Sim** (webhook) | **Não** (repo) |
| Código compartilhado | `master_code` (único) | `activation_code` (único) |
| Contagem vagas | Dinâmica (`get_active_licenses_count`) | Armazenada (`licenses_used`) |
| Resgate server-side | **Sim** (`redeem_master_code`) | **Sim** (`redeem_academy_activation_code`) |
| Concorrência última vaga | `FOR UPDATE` em `companies` (011) | `FOR UPDATE` em subscription (013) |
| Multi-academia por aluno | **Possível** (várias `company_licenses`) | **Bloqueado** (1 active link global) |
| UI admin stats | **Sim** | **Não** |
| RLS maduro pós-014 | Parcial (companies via app) | **Forte** (014/015) |
| Uso real app hoje | Parcial (`invites` compete) | Mínimo (`ActivationScreen`) |
| Alinhamento produto 024 | **Alto** se unificar código aluno = `master_code` ou derivado | **Alto** conceitual, **baixo** operacional |

---

## 5. Recomendação fundamentada — fonte única da verdade

### 5.1 Decisão

**Adotar `companies` como FSOT da academia B2B** (identidade, plano, pagamento, teto de vagas, código de adesão).

**Adotar `company_licenses` como FSOT do vínculo aluno ↔ academia** que **consome vaga**.

**Tratar `academy_subscriptions` como legado-alvo de migração:** não criar novos dados lá; na implementação futura, **migrar** links existentes (se houver em prod) para `company_licenses` **ou** mapear 1:1 `academy_subscription` → `company` — **NÃO VERIFICADO** volume Hosted.

**Racional:** única cadeia **comprovada** checkout → entidade → vagas → RPC no webhook e na UI admin (`§2` vs `§3`).

### 5.2 Código compartilhado — decisão de produto técnica

| Opção | Prós | Contras |
|-------|------|---------|
| **A. Reutilizar `master_code`** para alunos | Já existe, UNIQUE, `redeem_master_code`, Cakto gera | Nome confunde com “código mestre admin”; doc legada |
| **B. Nova coluna `public_join_code`** em `companies` | Semântica clara; rotação independente | Migration futura; duplicar gerador |
| **C. Manter `activation_code` em `academy_subscriptions`** | RPC 013 pronta | FSOT comercial não populada |

**Recomendação:** **Opção B** (coluna dedicada) **ou** renomear conceitualmente **`master_code` → `join_code`** na implementação, mantendo **`redeem_master_code`** como base de lógica (renomear RPC depois). **Evitar** `invites` para adesão em massa.

### 5.3 Planos

- **Catálogo:** `app_plans` / `subscription_plans` (webhook mapeia `max_licenses`).
- **Instância contratada:** campos em `companies` (`plan_type`, `max_licenses`, datas).

---

## 6. Modelo de controle de vagas

### 6.1 Onde está o limite

| Armazenamento | Campo |
|---------------|-------|
| Contratado | `companies.max_licenses` |
| Usado (companies) | `get_active_licenses_count` → `company_licenses.status = 'active'` |
| Usado (012b) | `academy_subscriptions.licenses_used` |

### 6.2 Quem ocupa vaga

| Entidade | Ocupa vaga? | Evidência |
|----------|-------------|-----------|
| Aluno com `company_licenses.active` | **Sim** | COUNT em `get_active_licenses_count` |
| Aluno `revoked` / `expired` | **Não** | status filter |
| Personal via `invites` role personal | **NÃO VERIFICADO** na contagem; não passa por `company_licenses` no invite |
| Staff `gym_role` admin/trainer | **Não** contado em `get_active_licenses_count` (só `company_licenses`) |
| `student_academy_links.blocked` | **NÃO VERIFICADO** se decrementa `licenses_used` em 013 |

### 6.3 Liberação de vaga

- `revokeCompanyLicense` → `status = 'revoked'` (`companyService.ts`).
- **NÃO VERIFICADO** decremento automático de `licenses_used` em `academy_subscriptions` ao bloquear link.

### 6.4 Concorrência

| Caminho | Proteção |
|---------|----------|
| `redeem_master_code` | `SELECT ... FOR UPDATE` em `companies` (011 L123) |
| `redeem_academy_activation_code` | `FOR UPDATE` (013 L129) |
| `acceptInvite` | **Sem** lock de vagas |
| `addCompanyLicense` | Count then insert — **risco de corrida** se não usar RPC única |

### 6.5 Alteração de capacidade

- Upgrade: webhook / manual em `companies.max_licenses` — **NÃO VERIFICADO** fluxo único documentado.
- `upgradeDowngradeService.ts` — B2C; **investigar** uso academia.

---

## 7. Especificação do código compartilhado (comportamento alvo)

### 7.1 Estado atual (`activation_code` em `academy_subscriptions`)

| Tópico | Evidência |
|--------|-----------|
| Unicidade | `UNIQUE` (`012b` L33) |
| Geração | Legado Edge — **NÃO VERIFICADO** em prod |
| Alteração/revogação | **NÃO VERIFICADO** RPC; sem rotação no repo |
| Visualização | Cliente **sem** SELECT em `academy_subscriptions` (014) |
| Validação | **Servidor** (013) |
| Brute force | Sem rate limit documentado |

### 7.2 Estado atual (`master_code` em `companies`)

| Tópico | Evidência |
|--------|-----------|
| Geração | `generate_master_code()` no webhook Cakto |
| Unicidade | `master_code TEXT UNIQUE NOT NULL` |
| Compartilhado | Mesmo código para N alunos via `redeem_master_code` |
| Validação | `validate_master_code` / `redeem_master_code` |
| Preview sem consumo | `validate_master_code` |

### 7.3 Comportamento exigido (024) — especificação

1. **Um código público por academia** (`join_code`), derivado com entropia ≥ 10 chars (evoluir além de 3 chars MD5).
2. **Imutável por padrão**; **rotação** somente via RPC `service_role` ou admin autenticado → invalida código anterior, mantém vínculos existentes.
3. **Revogação de emergência** — `status = suspended` em `companies` bloqueia preview/redeem.
4. **Preview** (`preview_company_join_code`): retorna apenas `{ valid, academyDisplayName? }` — sem PII, sem ids internos.
5. **Redeem** (`redeem_company_join_code`): exige `auth.uid()`; **nunca** aceita `user_id` do body.
6. **Rate limit** — **NÃO VERIFICADO** infra; especificar tentativas por IP/user (futuro Edge ou pg).
7. Auditoria: tabela `join_code_attempts` ou extensão de `invite_usages` — **novo na implementação**.

---

## 8. Fluxo completo de adesão (especificação alvo)

```mermaid
sequenceDiagram
  participant A as Aluno (autenticado)
  participant UI as Frontend
  participant API as RPC preview/redeem
  participant DB as companies + company_licenses

  A->>UI: Informa join_code
  UI->>API: preview_company_join_code(code)
  API->>DB: Valida status, expires_at, vagas
  API-->>UI: valid / erro genérico
  A->>UI: Confirma adesão
  UI->>API: redeem_company_join_code(code)
  API->>DB: FOR UPDATE company, count active, UNIQUE (company,user)
  API->>DB: INSERT company_licenses active
  API-->>UI: ok + academyContext
```

**Regras obrigatórias (§5 briefing):**

| # | Regra | Implementação sugerida |
|---|-------|------------------------|
| 1 | Código exclusivo por academia | FSOT `companies.join_code` ou `master_code` |
| 2 | Mesmo código para todos alunos | Sem `status=accepted` por uso |
| 3 | Cadastro/login próprios | Supabase Auth antes do redeem |
| 4 | Assinatura validada no servidor | `companies.status`, `payment_status`, `expires_at` |
| 5 | Vagas no servidor | `get_active_licenses_count < max_licenses` |
| 6 | Transação | RPC única SECURITY DEFINER |
| 7 | Sem duplicata (mesmo par) | `UNIQUE (company_id, user_id)` — idempotente `already_linked` |
| 8 | Sem double-count vaga | Idempotência + lock |
| 9 | Bloqueio inadimplência | `status != active` OR `expires_at < now()` |
| 10 | Rotação/revogação | RPC admin + audit |
| 11 | Anti-abuse | rate limit (futuro) |
| 12 | Auditoria | log tentativas + resgates |
| 13 | Multi-vínculo | Remover restrição global 013; manter UNIQUE por par; **não** sobrescrever `users.academy_id` único — migrar para tabela de vínculos |

**Frontend:** apenas envia `code`; **não** envia `companyId`, vagas ou `userId`.

---

## 9. Arquitetura de múltiplos vínculos

### 9.1 Bloqueios atuais (não remover sem plano)

| Bloqueio | Onde | Impacto |
|----------|------|---------|
| 1 link `active` global | `idx_student_academy_one_active` (`012b/013`) | academy_subscriptions path |
| `already_linked` em 013 | Uma academia via 012b | |
| `inviteService` L158–166 | Segunda `academy_id` diferente | |
| `users.academy_id` singular | `redeem_master_code` SET | “Academia primária” apenas |
| `redeem_master_code` admin vs student | Mesmo código | OK para compartilhado |

### 9.2 Arquitetura alvo

| Entidade | Papel |
|----------|-------|
| `company_licenses` | N linhas por usuário (uma por academia) |
| `student_trainer_links` (futuro) ou `activation_codes` PT | Vínculo personal |
| `users` | Perfil global; **retirar** dependência de `academy_id` único para autorização |
| Autorização | RPC `get_user_tenants()` agregando vínculos ativos + RLS por `company_id` |

**Personal trainer:** `personalTrainerService` usa `activation_codes` + heurística `plan_type` — **TODO** no código (L50–53). Preservar domínio separado; não contar como vaga de academia salvo regra explícita.

---

## 10. Matriz de dependências de cupons (aposentadoria)

| Artefato | Classificação | Ação futura |
|----------|---------------|-------------|
| Tabelas `coupons`, `user_coupon_links` | Exclusivo cupom | Arquivar após migração |
| RPC `validate_and_apply_coupon`, triggers increment/decrement | Exclusivo | DROP pós-cutover |
| `preview_coupon_code`, 020a/b/021 | Não aplicar | Cancelar trilha 023 cupom |
| `check_coupon_payment_access` | Legado Cakto | Verificar logs Hosted |
| `couponService.ts`, `LoginPage`, `LandingPage` | App ativo | Remover UI/fluxo |
| `InviteCodeEntry` → `couponService` | Misto | Só B2B/join code |
| `authFlowService` / `supabaseService` signup | Misto | Só join RPC |
| `promotionService` IndexedDB | Nome cupom; não Postgres | Opcional manter |
| Webhook Cakto cupom B2C | Pagamento | **Manter** sem vínculo cupom tabela |

---

## 11. Riscos de segurança

| Risco | Evidência | Mitigação futura |
|-------|-----------|------------------|
| Validação convite no cliente | `inviteService.validateInvite` | Eliminar path |
| Cupons com CRUD anon/auth em prod | C4.2 Bloco 5 | Aposentar tabelas |
| `addCompanyLicense` sem lock | `companyService.ts` | Unificar em RPC |
| Código curto 6 chars invites | webhook | join_code mais longo |
| `master_code` 3 chars suffix | `generate_master_code` | Aumentar entropia |
| PII em logs convite | `invite_usages` | Retenção mínima |

---

## 12. Preservar / adaptar / aposentar

| Componente | Destino |
|------------|---------|
| `companies`, `company_licenses`, `generate_master_code` | **Preservar** + estender |
| `redeem_master_code`, `validate_master_code` | **Adaptar** → join code aluno |
| RPC 013/014 padrões transacionais | **Adaptar** (padrão, não FSOT) |
| `academy_subscriptions`, `student_academy_links` | **Aposentar** após migração Hosted |
| `invites`, `invite_usages` | **Aposentar** fluxo adesão |
| Cupons + 020a/b/021 | **Aposentar** |
| `subscriptionService` + Cakto/Stripe webhooks | **Preservar** |
| `get_student_academy_access` conceito | **Adaptar** para `company_licenses` |
| `academiaLimitsService` | **Preservar** |

---

## 13. NÃO VERIFICADO no Hosted

| ID | Item |
|----|------|
| H1 | Linhas em `companies` vs `academy_subscriptions` |
| H2 | Alunos reais em `company_licenses` vs `student_academy_links` vs `invites` |
| H3 | Proprietários usam `master_code` ou só invites |
| H4 | `expires_at` efetivo bloqueia redeem |
| H5 | Chamadas API legacy cupom |

---

## 14. Plano sugerido de implementação (pós-autorização — **não iniciar agora**)

| Fase | Entrega |
|------|---------|
| **024.3** | Confirmação Hosted (contagens agregadas); decisão migração 012b |
| **024.4** | Spec SQL: `join_code`, `preview/redeem` unificado, idempotência, rotação |
| **024.5** | Remover índice global `one_active`; multi-vínculo |
| **024.6** | Frontend: Login/Landing sem cupom; join code + RPC |
| **024.7** | Webhook: parar `invites`; expor join code admin UI |
| **024.8** | Desmonte cupons + dados |
| **024.9** | Hardening RLS + testes concorrência vagas |

---

## 15. Critério de conclusão 024.2 — checklist

| Pergunta | Resposta |
|----------|----------|
| FSOT B2B? | **`companies` + `company_licenses`** |
| Controle de vagas? | **`max_licenses` + count ativos**; RPC com lock |
| Código compartilhado? | Evoluir **`master_code` / `join_code`**; padrão **redeem_master_code** + 013 |
| Multi-vínculo? | **Permitido** em `company_licenses`; remover bloqueios 013/invite/users singular |
| Cupons a aposentar? | Matriz §10; **não** 020a/b/021 |
| Pendências Hosted? | §13 |

---

## Apêndice — referências rápidas

- `supabase/migration_criar_companies_licenses.sql`
- `supabase/migrations/011_phase1_gap_closure.sql` (`redeem_master_code`)
- `supabase/migrations/012b_academy_tables_baseline.sql`, `013`, `014`, `015`
- `supabase/functions/cakto-webhook/index.ts`
- `services/companyService.ts`, `masterCodeService.ts`, `activationCodeService.ts`, `inviteService.ts`
- `services/couponService.ts`, `pages/LoginPage.tsx`
- `docs/MIGRATIONS_BILLING_ORDER.md`