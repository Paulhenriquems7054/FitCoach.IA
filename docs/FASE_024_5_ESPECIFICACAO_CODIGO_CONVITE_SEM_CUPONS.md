# FASE 024.5 — Consolidação do acesso por código de convite e eliminação dos cupons

**Projeto:** FitCoach.IA  
**Project Ref (produção documentado):** `dbugchiwqwnrnnnsszel`  
**Data:** 2026-11-24  
**Modo:** **READ-ONLY — NÃO IMPLEMENTAR**  
**Pré-requisitos:** [FASE 024.1](./FASE_024_1_AUDITORIA_ARQUITETURA_ACESSO_CONVITES.md), [024.2](./FASE_024_2_DEFINICAO_FONTE_UNICA_B2B_E_CONVITE_COMPARTILHADO.md), [024.3](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md), [024.4](./FASE_024_4_AUDITORIA_DEPENDENCIAS_APLICATIVO_INTEGRACAO_COMERCIAL.md)

**Proibições desta fase (cumpridas):** sem alteração de código, migrations, SQL no Hosted, deploy, commit ou push; **não aplicar** 020a, 020b ou 021.

---

## A. Resumo executivo

| Item | Conclusão |
|------|-----------|
| **Objetivo produto** | Um único mecanismo: **código de convite compartilhado por academia**, resgatado no **backend**, com contagem de **vagas** em `company_licenses`. **Zero** funcionalidade de cupom (desconto, plano B2C via `coupons`, limites Cakto por cupom). |
| **Estado atual (repositório)** | **Quatro** mecanismos coexistem: (1) cupons B2C, (2) `master_code` + RPC 011, (3) convites `invites` uso único, (4) `academy_subscriptions` + RPC 013. O signup (`LoginPage`) mistura cupom, master e `?invite=` na mesma UI. |
| **Estado atual (Hosted — evidência usuário)** | Tabelas `coupons` / `user_coupon_links` **ativas**; triggers increment/decrement; privilégios CRUD amplos para `anon`/`authenticated`; RPC `validate_and_apply_coupon`. B2B (`companies`, etc.) **não verificado** pelo pacote completo Apêndice A da 024.3. |
| **Adequação de `master_code` atual** | **Insuficiente** como convite compartilhado de aluno: mesma RPC trata **admin** (owner/e-mail); preview **não** valida `payment_status` / `expires_at`; entropia depende de `generate_master_code` (não auditada aqui como anti-brute); sem rotação dedicada; UX expõe “código mestre” ao dono e convite 6 chars ao aluno (Cakto). |
| **Recomendação arquitetural** | **Opção B (024.3):** coluna `join_code` (ou equivalente) + RPC `preview_company_join_code` / `redeem_company_join_code` **somente aluno**; shim temporário `join_code IS NULL → master_code` só na migração de dados; aposentar cupons e fluxo `invites` para adesão. |
| **Preservar** | Cakto/Stripe webhooks, `companies` pós-pagamento, `b2b_codes` (contratação empresa), Super Admin, limites IA, triggers `protect_users_billing_columns`. |
| **Classificação** | **ESPECIFICAÇÃO COMPLETA (repo)** + **HOSTED PARCIAL (cupons confirmados; B2B pendente Apêndice A)** |

---

## B. Inventário completo das funcionalidades de cupons

### B.1 Tabelas e relacionamentos

| Objeto | Definição (origem) | Relacionamentos | Classificação |
|--------|--------------------|-----------------|---------------|
| `public.coupons` | `migration_criar_sistema_cupons_cakto.sql`, legado `schema.sql` | `code` UNIQUE; `plan_linked`; `cakto_customer_id`; contadores `current_uses`, `linked_accounts_count`, `max_linked_accounts` | **Remover** (pós-cutover) |
| `public.user_coupon_links` | idem | FK `user_id → users`, `coupon_id → coupons`; `unique_user_coupon_link` | **Remover** |
| Triggers em links | `trigger_increment_coupon_usage`, `trigger_decrement_coupon_usage` | AFTER INSERT/DELETE em `user_coupon_links` | **Remover** (Hosted: **presentes** — HOSTED usuário C4.2) |
| `users.plan_type` / billing | Atualizados via GUC `coupon_apply` na RPC apply | Efeito colateral do cupom, não tabela cupom | **Preservar** campo; **substituir** origem da mutação |

**Não confundir com:**

| Objeto | Motivo |
|--------|--------|
| `b2b_codes` / `b2b_code_activations` | Ativação **comercial** pós-pagamento empresa — **Preservar** |
| `companies.master_code` | Provisionamento Cakto + resgate 011 — **Substituir/evoluir** para `join_code` aluno |
| `invites` | Convite **individual** — **Substituir** para adesão aluno; **Investigar** outros usos admin |

### B.2 RPCs, triggers e funções SQL

| Função / trigger | Arquivo migration / legado | SEC DEF? | Uso | Classificação |
|------------------|----------------------------|----------|-----|---------------|
| `validate_and_apply_coupon(TEXT, UUID)` | `012_audit_remediation.sql`, `020b` (não aplicar) | Sim | Signup B2C | **Remover** |
| `preview_coupon_code(TEXT)` | `020a` (não aplicar) | Sim | Pré-validação signup | **Remover** |
| `check_coupon_payment_access` | `020a` shim / legado SQL | — | Legado Cakto; **sem** `.rpc()` no TS principal | **Investigar** (logs API Hosted) |
| `increment_coupon_usage` / `decrement_coupon_usage` | Triggers + migration Cakto | Invoker | Contador `coupons.current_uses` | **Remover** |
| Migrations `020a`, `020b`, `021` | Endurecimento cupom | — | Staging candidato | **Não aplicar** (decisão 024); referência futura apenas |

**Origem Hosted (usuário C4.2):** `validate_and_apply_coupon` presente com SECURITY DEFINER; `preview_coupon_code` **não confirmado** no trecho informado — **Investigar**.

### B.3 Aplicação — serviços

| Arquivo | Responsabilidade | RPC / tabela | Classificação |
|---------|------------------|--------------|---------------|
| `services/couponService.ts` | `validateCoupon`, `applyCouponToUser` | `preview_coupon_code`, `validate_and_apply_coupon` | **Remover** (substituir por join code service) |
| `services/supabaseService.ts` | `couponService` legado; fluxo `authFlowService` signup com cupom | idem + ramo `validateAndActivateCode` se código for academia 013 | **Modificar** (remover ramos cupom; unificar join) |
| `services/promotionService.ts` | Cupons **locais** (desconto % em compra, IndexedDB/settings) | Nenhuma tabela `coupons` Supabase | **Investigar** — domínio “promoção loja”, não B2B; alinhar produto se manter |
| `services/promotionalCodeService.ts` | Referências promocionais | Grep: paralelo marketing | **Investigar** |
| `types.ts` | `couponId` em tipos de cadastro | Legado | **Modificar** |

### B.4 UI — páginas e componentes

| Arquivo | Comportamento | Classificação |
|---------|---------------|---------------|
| `pages/LoginPage.tsx` | Campo “código de convite” valida **master**, **cupom** e aceita `?invite=`; `applyCouponToUser` pós-signup | **Modificar** (só join compartilhado + trial B2C sem cupom) |
| `pages/LandingPage.tsx` | Estado `coupon`; `validateCoupon` | **Modificar** |
| `components/InviteCodeEntry.tsx` | `couponService.validateCoupon` + fallback B2B | **Modificar** |
| `components/LoginOrRegister.tsx` | Prop `couponCode` no registro | **Modificar** |

**Preservar UI comercial:** `/premium`, `/plans`, `/billing`, Cakto checkout — **sem** campo cupom.

### B.5 Edge Functions e webhooks

| Arquivo | Cupom? | Convite individual? | Classificação |
|---------|--------|---------------------|---------------|
| `supabase/functions/cakto-webhook/index.ts` | **Não** cria linha em `coupons` no trecho analisado | **Sim** — gera `invites` 6 chars + e-mail com `?invite=`; também `generate_master_code` → `companies` | **Modificar** (parar `invites` padrão; expor só join compartilhado ao owner) |
| `supabase/functions/stripe-webhook` | Sem referência direta a cupons no escopo 024.4 | — | **Preservar** |

### B.6 Testes e SQL auxiliar

| Artefato | Classificação |
|----------|---------------|
| `services/__tests__/couponArchitecture.test.ts` | **Remover** ou reescrever para join code |
| `supabase/tests/coupon_023b3_*.sql`, `*.ps1` | **Arquivar** pós-cutover |
| Docs legados: `cupons_teste_completos.sql`, `migration_criar_sistema_cupons_cakto.sql` | **Preservar** histórico; não executar em prod |

### B.7 Documentação e variáveis de ambiente

| Item | Situação |
|------|----------|
| `.env.example` | **Sem** variáveis `COUPON_*` — nada a remover em env |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Documenta ordem 020a/b/021 | **Atualizar** na fase de implementação (não nesta) |
| Diversos `docs/*` com SQL de cupom | Legado | **Investigar** links quebrados após cutover |

### B.8 Matriz de classificação resumida (cupom)

| Dependência | Remover | Substituir | Preservar | Investigar |
|-------------|---------|------------|-----------|------------|
| Tabelas `coupons`, `user_coupon_links` | ✓ | | | |
| RPC preview/apply cupom | ✓ | | | |
| Triggers increment/decrement | ✓ | | | |
| `couponService`, UI signup cupom | | ✓ (join RPC) | | |
| `check_coupon_payment_access` | | | | ✓ |
| `promotionService` (desconto local) | | | | ✓ |
| Pagamentos Cakto/Stripe | | | ✓ | |
| Histórico `payments` / webhooks | | | ✓ | |

---

## C. Arquivos que deverão ser removidos ou modificados

### C.1 Remoção prevista (pós-cutover autorizado)

| Caminho | Motivo |
|---------|--------|
| `services/couponService.ts` | Domínio cupom |
| `services/__tests__/couponArchitecture.test.ts` | Testes cupom |
| `supabase/tests/coupon_023b3_*` | Integração cupom |
| (Opcional) migrations 020a/b/021 do **deploy** — não do repo histórico | Só se nunca aplicadas; **proibido aplicar agora** |

### C.2 Modificação obrigatória

| Caminho | Mudança esperada |
|---------|------------------|
| `pages/LoginPage.tsx` | Remover `validateCoupon`/`applyCouponToUser`; unificar campo “código da academia” → preview/redeem join; manter trial sem código |
| `pages/LandingPage.tsx` | Remover fluxo `coupon` |
| `components/InviteCodeEntry.tsx` | Trocar validação para join RPC; remover mensagens `CUPOM_*` |
| `components/LoginOrRegister.tsx` | Renomear semântica `couponCode` → `joinCode` opcional |
| `services/supabaseService.ts` | Remover `couponService` e ramos signup cupom |
| `supabase/functions/cakto-webhook/index.ts` | Deixar de criar `invites` automático; e-mail com instrução join (não `?invite=`) |
| `pages/ActivationSuccessPage.tsx` | **Não** SELECT `invites` + **não** expor `master_code` a anônimos; RPC owner para join |
| `pages/StudentManagementPage.tsx` | Remover `createInvite` para alunos; exibir/rotacionar join via RPC owner |
| `services/inviteService.ts` | Deprecar `acceptInvite`/`validateInvite` para adesão; manter só se houver convite admin legítimo |
| `services/masterCodeService.ts` | Renomear/evoluir para join; separar admin onboarding |
| `types.ts` | Remover `couponId` legado |

### C.3 Preservar sem alteração de domínio (revisar apenas integração)

| Caminho | Nota |
|---------|------|
| `services/b2bCodeService.ts` | Não é cupom |
| `services/activationCodeService.ts` | Modelo 013 — **aposentar em favor de companies** após migração dados |
| `services/subscriptionService.ts`, billing, limites IA | Intocados pela remoção de cupom |
| `supabase/functions/stripe-webhook/*` | B2C assinaturas |

---

## D. Fluxos de cadastro e vínculo atuais

### D.1 Diagrama (repositório — confirmado)

```mermaid
flowchart TD
  subgraph entrada [Entrada usuário]
    L[Landing / Login]
    U1["URL ?invite=CODE"]
    U2[Campo signup unificado]
  end
  L --> U1
  L --> U2
  U1 --> VI[validateInvite SELECT invites]
  U2 --> VM[validate_master_code RPC]
  U2 --> VC[preview_coupon_code RPC]
  VI --> AUTH[Supabase Auth signup]
  VM --> AUTH
  VC --> AUTH
  AUTH --> R1[redeem_master_code]
  AUTH --> R2[applyCouponToUser]
  AUTH --> R3[acceptInvite UPDATE users]
  R1 --> CL[company_licenses + users singulares]
  R2 --> UCL[user_coupon_links + plan_type]
  R3 --> US[users.academy_id SEM company_licenses]
```

### D.2 Fluxo cupom B2C (detalhe)

1. Usuário digita código no signup (`LoginPage` / `LandingPage`).
2. `preview_coupon_code` (repo: migration **020a não aplicada** em prod; Hosted pode ter só `validate_and_apply_coupon`).
3. Conta criada; `validate_and_apply_coupon` vincula plano; triggers incrementam uso (**Hosted**).
4. **Não** cria vínculo academia; **não** consome `max_licenses` de `companies`.

### D.3 Fluxo master_code (RPC 011)

1. Preview: `validate_master_code` — vagas via `get_active_licenses_count`; só `companies.status = 'active'`.
2. Resgate: `redeem_master_code` — `FOR UPDATE` company; admin se `owner_id` ou e-mail coincide; senão INSERT `company_licenses`.
3. **Gap:** não checa `payment_status`, `expires_at`; admin e aluno na **mesma** credencial.

### D.4 Fluxo invite individual

1. Cakto ou `StudentManagementPage.createInvite` insere `invites` (6 chars, `status=pending`).
2. Aluno abre `?invite=CODE`; `acceptInvite` faz UPDATE em `users` e marca convite accepted.
3. **Gap crítico:** **sem** `company_licenses`, **sem** lock de vagas, código **uso único** (contorna licenciamento).

### D.5 Fluxo academy_subscriptions (013)

1. `activationCodeService` → `preview_academy_activation_code` / `redeem_academy_activation_code`.
2. Índice `idx_student_academy_one_active` — **um** vínculo ativo global por aluno.
3. Paralelo a `companies`; webhook Cakto **não** popula este modelo (024.4).

### D.6 Cadastro sem código

- Trial 3–7 dias (`LoginPage`) — **Preservar** após remoção de cupom.

---

## E. Arquitetura-alvo do código compartilhado

### E.1 Princípios (produto)

O código compartilhado **é**:

- Exclusivo por academia (`company_id` resolvido no servidor).
- Reutilizável por **N** alunos até esgotar `max_licenses`.
- Validado **somente** por RPC SECURITY DEFINER com `auth.uid()` no resgate.
- Exibido apenas a **owner/admin** autenticado (não em listagens públicas, não em e-mail de aluno como único path).

O código **não é**:

- Cupom, senha de login, código de pagamento Cakto, autorização admin, convite `invites` de uso único.

### E.2 Reaproveitamento vs gap (`master_code`)

| Requisito | `validate_master_code` / `redeem_master_code` (011) | Atende? |
|-----------|-----------------------------------------------------|---------|
| Exclusivo por academia | Sim (`WHERE master_code = …`) | Parcial |
| Entropia anti-enumeração | Depende de `generate_master_code`; preview sem rate limit | **Não** comprovado |
| Só usuários autorizados veem código | `ActivationSuccessPage` SELECT cliente; e-mail Cakto | **Não** |
| Não concede admin no resgate aluno | Mesma RPC promove admin por e-mail | **Não** |
| Vários alunos, mesmo código | Teoricamente sim (não-admin path) | Parcial |
| Rotação/revogação | Sem RPC dedicada | **Não** |
| Preview sem dados comerciais excessivos | Retorna nome, plano, vagas | Aceitável com tuning |
| `payment_status` / `expires_at` | Não validados em 011 | **Não** |
| Concorrência última vaga | `FOR UPDATE` + count | Sim (repo) |

**Conclusão:** **não** presumir que `master_code` atual basta; evoluir para **`join_code`** + RPC dedicadas (024.3 §8.2 Opção B), com:

- `redeem_company_join_code` — **nunca** eleva `gym_role` a admin.
- `rotate_company_join_code(company_id)` — owner ou `service_role`.
- `preview_company_join_code` — mensagens genéricas se inválido; rate limit (tabela `join_code_attempts` ou Edge).
- Shim migração: `COALESCE(join_code, master_code)` com prazo de sunset.

### E.3 Separação admin vs aluno

| Credencial | Uso | Implementação alvo |
|------------|-----|---------------------|
| Provisioning pós-Cakto | Cria `companies`, define owner | Webhook (service_role) — **Preservar** |
| Onboarding dono | Primeiro login owner | Fluxo Auth + vínculo owner **sem** código aluno; opcional RPC `claim_company_ownership` |
| Código compartilhado aluno | Join | `preview_*` / `redeem_*` join apenas |

### E.4 Integração Cakto (preservação)

- Webhook continua criando `companies`, `max_licenses`, limites IA em `companies`.
- **Substituir:** criação automática de `invites` e e-mail com `?invite=`.
- **Adicionar:** após pagamento, gerar/definir `join_code` e enviar ao **comprador** (não link de uso único).
- Cupons Cakto para desconto em checkout: **fora de escopo** do app (gateway); app **não** persiste `coupons`.

---

## F. Modelo transacional de vínculo e licenciamento

### F.1 Pré-condições (`redeem_company_join_code`)

Ordem lógica na **mesma transação** (especificação; alinha 011/013 + gaps):

| # | Verificação | Fonte de verdade | Falha |
|---|-------------|------------------|-------|
| 1 | `auth.uid()` não nulo | JWT | `not_authenticated` |
| 2 | Normalizar código (`upper(trim)`) | RPC | `invalid_code` |
| 3 | Resolver `company_id` por `join_code` (ou shim) | `companies` `FOR UPDATE` | `invalid_code` / `code_revoked` |
| 4 | `companies.status = 'active'` | companies | `subscription_inactive` |
| 5 | `payment_status` in (`paid`, `active`, …) — contrato a fechar no Hosted | companies | `payment_inactive` |
| 6 | `expires_at IS NULL OR expires_at > now()` | companies | `subscription_inactive` |
| 7 | `get_active_licenses_count(company_id) < max_licenses` | `company_licenses` | `no_seats` |
| 8 | Duplicata: `EXISTS (company_licenses active)` para par | UNIQUE + lógica | `already_linked` (idempotente OK) |
| 9 | INSERT `company_licenses` (`active`, `activated_at`) | — | — |
| 10 | Atualizar vínculo usuário **auxiliar** (não autorização única) | `users` / membership | ver F.3 |
| 11 | Auditoria mínima (sem PII) | nova tabela ou `invite_usages` evoluída | — |
| 12 | RETORNAR jsonb seguro (`ok`, `companyId`, códigos erro estáveis) | — | — |

**Concorrência:** manter padrão 011 — lock na linha `companies` antes do count + insert.

### F.2 O que conta vaga

| Conta em `max_licenses` | Não conta |
|------------------------|-----------|
| `company_licenses.status = 'active'` (papel aluno) | `revoked`, `expired` |
| — | Personal trainer (vínculo sem licença aluno) |
| — | Staff admin sem linha em `company_licenses` como aluno |

Personal trainer: vínculo em tabela dedicada ou flag que **não** passa por INSERT em `company_licenses` — alinhar `personalTrainerService` / `tenant_role` sem consumir vaga.

### F.3 Multi-vínculo e campos singulares

| Regra alvo | Estado atual | Ação |
|------------|--------------|------|
| Aluno em **várias** academias | `inviteService` bloqueia; `users.academy_id` singular; 013 one-active global | **Substituir** autorização por **consulta** a `company_licenses` + RPC `get_platform_authorization_context` |
| `users.gym_id` / `academy_id` | Escritos por redeem/acceptInvite | **Degradar** a cache/display; **não** usar só eles em guards |
| Academia + personal | Domínios misturados em `LoginPage` | Limites PT **fora** do pool academia |

### F.4 Preview (`preview_company_join_code`)

- Pode ser chamado autenticado (recomendado) ou com rate limit se anônimo — **repo 011** só `authenticated`; **Hosted** reporta `validate_master_code` para `anon` → **fechar** no hardening.
- Resposta: `{ valid: boolean, error?: enum, seats_available?: boolean }` — **sem** revelar se código existe em outra empresa (mensagem unificada `invalid_code`).

---

## G. Eliminação dos convites individuais (`invites`)

### G.1 Estrutura e consumidores

| Consumidor | Operação | Legítimo pós-024? |
|------------|----------|-------------------|
| `cakto-webhook` | INSERT convite padrão | **Não** para adesão aluno |
| `StudentManagementPage` | `createInvite` | **Substituir** por “copiar código compartilhado” |
| `LoginPage` | `?invite=` + `acceptInvite` | **Substituir** por join code |
| `getInviteUsageHistory` | Auditoria | **Substituir** por auditoria join |
| Convite `personal` role | Vínculo PT | **Investigar** — pode virar convite admin interno ou outro fluxo |

### G.2 Riscos de caminho alternativo

Enquanto `acceptInvite` existir, aluno pode ingressar **sem** `company_licenses`. Cutover exige:

1. Feature flag desabilitando `?invite=` e `createInvite` student.
2. RLS: revogar INSERT/UPDATE cliente em `invites` (staging).
3. Monitorar `invites.status` pending após data corte.

### G.3 Convites administrativos

Se `invites` for usado para convidar **personal** ou staff (não aluno consumindo vaga):

- Documentar dependência em `StudentManagementPage` (role `personal`).
- **Proposta:** RPC `invite_staff` com aprovação owner, **sem** tabela `invites` pública — ou manter `invites` **apenas** staff com RLS restrita — **Investigar** uso real no Hosted (contagem Apêndice A.3).

---

## H. Preservação do sistema comercial

| Área | Impacto da remoção de cupom | Ação |
|------|----------------------------|------|
| Planos B2C (assinatura individual) | Hoje parte entra via cupom `plan_linked` | Trial + checkout Cakto/Stripe **sem** cupom app |
| Planos academia (B2B) | Independente de `coupons` | **Preservar** webhook |
| Recargas turbo/voz | Billing RPC 016 | **Preservar** |
| Inadimplência / `expires_at` | Join deve respeitar | **Implementar** na nova RPC |
| Super Admin | Sem cupom | **Preservar** |
| `b2b_codes` pós-pagamento master pack | Distinto de join aluno | **Preservar** |

**Cakto e convites individuais:** o webhook **gera** `invites` hoje — **não** usa tabela `coupons` para academia. Eliminar cupom **não** remove receita academia; eliminar `invites` de aluno **não** quebra webhook se ajustado conforme §E.4.

---

## I. Reconciliação Hosted × repositório

### I.1 Evidências **repositório** (agente)

- `validate_master_code`: `GRANT … TO authenticated` apenas (`011_phase1_gap_closure.sql` L97–98).
- `redeem_master_code`: idem authenticated (L168–169).
- Migrations 020a/b/021 versionadas; **proibidas** nesta fase.
- Índices: `idx_student_academy_one_active` (013), `idx_student_academy_links_one_active` (012b).

### I.2 Evidências **Hosted** fornecidas pelo usuário (não consultadas pelo agente)

| Item | Hosted | Repo | Divergência |
|------|--------|------|-------------|
| `coupons`, `user_coupon_links` | Presentes | Idem (legado) | Modelo pré-020b se triggers ativos |
| Triggers increment/decrement | Presentes | 020b removeria | **Alto** — apply não transacional único |
| Privilégios cupom anon/auth CRUD | true (C4.2) | 021 revoga | **Crítico** se 021 não deployada |
| `schema_migrations` | Ausente | Esperado em projetos CLI | Impossível saber versão exata |
| `validate_master_code` para `anon` | Reportado (024.4 brief usuário) | Só authenticated | **Alto** — enumeração preview |
| `companies`, `company_licenses` | **NÃO VERIFICADO** (Apêndice A pendente) | FSOT candidato | **Crítico** para cutover |
| `preview_coupon_code` | Não listado em trecho C4.2 | 020a | **Investigar** |
| RLS `companies` | NÃO VERIFICADO | Parcial em migrations | Lacuna |

### I.3 Consultas SQL READ-ONLY adicionais (não executar pelo agente)

Além do [Apêndice A da 024.3](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md#apêndice-a--pacote-sql-read-only-execução-manual):

```sql
-- I.3.1 — ACL exata validate_master_code / redeem / join futuro
BEGIN TRANSACTION READ ONLY;
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_exec
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'validate_master_code', 'redeem_master_code',
    'preview_academy_activation_code', 'redeem_academy_activation_code',
    'validate_and_apply_coupon', 'preview_coupon_code'
  );
ROLLBACK;
```

```sql
-- I.3.2 — Volume cupom ativo (sem expor códigos)
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS coupons_total,
       COUNT(*) FILTER (WHERE current_uses > 0) AS coupons_with_uses
FROM public.coupons;
SELECT COUNT(*) AS links_total FROM public.user_coupon_links;
ROLLBACK;
```

```sql
-- I.3.3 — Convites pendentes vs companies (agregado)
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) FILTER (WHERE status = 'pending') AS invites_pending,
       COUNT(*) FILTER (WHERE status = 'accepted') AS invites_accepted
FROM public.invites;
ROLLBACK;
```

```sql
-- I.3.4 — RLS habilitado (B2B + cupom)
BEGIN TRANSACTION READ ONLY;
SELECT c.relname, c.relrowsecurity
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('companies', 'company_licenses', 'invites', 'coupons', 'user_coupon_links');
ROLLBACK;
```

```sql
-- I.3.5 — Índices unique vínculo aluno
BEGIN TRANSACTION READ ONLY;
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname LIKE '%one_active%';
ROLLBACK;
```

---

## J. Testes obrigatórios a especificar (aceitação futura)

Cenários para suíte integração (RPC + concorrência) e E2E mínimo:

| # | Cenário | Resultado esperado |
|---|---------|-------------------|
| 1 | Código join válido, vagas disponíveis | `ok`, licença `active`, vaga decrementada logicamente |
| 2 | Código inexistente | `invalid_code`, sem side effect |
| 3 | Código revogado / empresa inactive | `code_revoked` / `subscription_inactive` |
| 4 | Código rotacionado (antigo) | Falha; novo código funciona |
| 5 | Academia inativa (`status`) | Bloqueio preview e redeem |
| 6 | Assinatura vencida (`expires_at`) | Bloqueio |
| 7 | Pagamento inadimplente (`payment_status`) | Bloqueio |
| 8 | Sem vagas | `no_seats` |
| 9 | Dois alunos, última vaga, concorrente | Um sucesso, um `no_seats`; sem overbooking |
| 10 | Mesmo aluno, segunda tentativa mesma academia | Idempotente `already_linked` |
| 11 | Mesmo aluno, **duas** academias (política produto) | Conforme decisão multi-vínculo |
| 12 | Aluno academia + vínculo personal | Personal **não** consome vaga |
| 13 | Resgate sem autenticação | Falha |
| 14 | Enumeração massiva de códigos | Rate limit / throttling |
| 15 | Frontend tenta INSERT `company_licenses` | RLS nega; só RPC |
| 16 | Fluxo signup **sem** cupom | Trial/checkout normal |
| 17 | Cakto pós-pagamento | `companies` + join para owner, **sem** `invites` aluno |
| 18 | Regressão billing 016 | Consumo IA inalterado |

Implementação sugerida: estender padrão `supabase/tests/coupon_023b3_concurrent_last_slot.ps1` para **join_code** (novo arquivo na fase autorizada).

---

## K. Plano de aposentadoria dos cupons (ordem segura)

1. **Backend staging:** deploy join RPC + dados shim; **não** DROP cupom ainda.
2. **Frontend:** UI só join; remover imports cupom; feature flag.
3. **Desligar** `validate_and_apply_coupon` no signup (fail closed se chamado).
4. **Congelar** novos `user_coupon_links` (trigger ou revogação INSERT).
5. **Migrar** usuários ativos com plano só-cupom para assinatura explícita (script offline — especificação separada).
6. **Staging:** aplicar lógica 020b/021 **ou** DROP triggers/RPC cupom após métricas zeradas.
7. **Produção:** repetir; arquivar tabelas (opcional rename `_archive_coupons`).

**Proibido nesta fase:** passos 1–7 de execução.

---

## L. Riscos e decisões pendentes

| Risco | Severidade | Mitigação |
|-------|------------|-----------|
| Produção depende de cupom para plano pago B2C | Alta | Inventário Hosted I.3.2; plano migração assinatura |
| Alunos só conhecem `?invite=` | Alta | Comunicação + redirect join |
| `validate_master_code` anônimo no Hosted | Alta | REVOKE + exigir auth no preview |
| FSOT B2B ausente no Hosted | Crítica | Apêndice A.1 antes de implementar |
| Duplo modelo 013 vs companies | Alta | Decisão 024.4 — migrar links para `company_licenses` |
| `ActivationSuccessPage` expõe `master_code` via SELECT | Alta | RPC owner-only |

---

## M. Sequência recomendada pós-autorização (referência)

1. Resultados Apêndice A + I.3 → decisão final `join_code` vs shim `master_code`.
2. Migration join + RPC (staging) — **não** 020a/b/021 cupom.
3. App: unificar signup + gestão academia.
4. Webhook Cakto: remover `invites` aluno.
5. Multi-vínculo + relaxar `one_active` conforme produto.
6. Desmonte cupons + convites adesão.

---

## N. Resultado desta fase (checklist)

| Critério | Atendido |
|----------|----------|
| Auditoria cupons completa (repo) | Sim |
| Arquitetura convite compartilhado | Sim (§E–F) |
| Fluxos atuais documentados | Sim (§D) |
| Eliminação convites individuais | Sim (§G) |
| Preservação comercial | Sim (§H) |
| Hosted consultado pelo agente | **Não** |
| Lacunas SQL listadas | Sim (§I.3 + 024.3 Apêndice A) |
| Testes especificados | Sim (§J) |
| Código/migrations alterados | **Nenhum** |

---

## Apêndice — Resposta formal da fase

1. **Arquivo criado:** `docs/FASE_024_5_ESPECIFICACAO_CODIGO_CONVITE_SEM_CUPONS.md`
2. **Outros arquivos modificados:** **Nenhum**
3. **Hosted consultado pelo Cursor/agente:** **Não**
4. **Consultas SQL executadas pelo agente:** **Nenhuma**
5. **Migrations 020a/020b/021 aplicadas:** **Não** (proibido)
6. **Implementação autorizada:** **Não**

---

**Fim do relatório FASE 024.5.**