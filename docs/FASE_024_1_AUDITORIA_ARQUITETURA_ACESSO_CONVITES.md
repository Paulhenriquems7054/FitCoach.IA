# FASE 024.1 — Auditoria READ-ONLY da arquitetura de acesso, convites, assinaturas e controle de vagas

**Projeto:** FitCoach.IA  
**Data:** 2026-11-24  
**Ambiente Supabase alvo (produção):** `dbugchiwqwnrnnnsszel` — **não conectado nesta fase**  
**Escopo:** somente leitura do repositório + consolidação de evidências C4.2 já informadas pelo usuário  
**Arquivos modificados:** apenas este relatório  

---

## 1. Resumo executivo

O FitCoach.IA implementa **vários mecanismos paralelos** de acesso e vínculo, evoluídos em camadas:

| Mecanismo | Papel típico | Código fixo compartilhado? | Controle de vagas no backend? |
|-----------|--------------|----------------------------|------------------------------|
| **`academy_subscriptions.activation_code`** + RPC 013 | Aluno resgata código pós-login | **Sim** (um por assinatura) | **Sim** (`max_licenses` / `licenses_used`, `FOR UPDATE`) |
| **`companies` + `company_licenses`** | B2B legado (Cakto webhook) | **`master_code`** (identificador admin; doc diz que aluno não usa) | **Parcial** (`companyService.addCompanyLicense` conta ativas) |
| **`invites`** | Convite por URL/código no cadastro | **Não** — códigos **de uso único** (status `pending` → `accepted`) | **Não** em `acceptInvite` |
| **`coupons` / `user_coupon_links`** | B2C / Cakto / plano no cadastro | N/A | `max_uses` / triggers (legado) |

O modelo desejado na Fase 024 (**código de convite fixo por academia + vagas por plano + validação server-side**) **não corresponde integralmente** ao que o código faz hoje:

- A parte **mais próxima** é `preview_academy_activation_code` + `redeem_academy_activation_code` (`013`, `activationCodeService.ts`).
- O fluxo **mais usado na UI de cadastro** (`LoginPage` + `inviteService`) usa **`invites`** com validação **no cliente** e **sem checagem de vagas** no accept.
- O webhook Cakto de academia cria **`companies`** + **um** `invites` de 6 caracteres (1 ano), **não** popula `academy_subscriptions` (grep no `cakto-webhook/index.ts`).

**Cupons:** ainda existem tabelas, RPCs, triggers, serviços e telas de cadastro; a decisão de produto de **aposentar cupons** implica substituir `couponService` / trechos de `authFlowService` / `LoginPage` e **não aplicar** 020a–021 no Hosted se o produto abandona cupons (ver §10).

**Multi-academia / multi-vínculo:** o repositório **restringe** explicitamente um aluno a **um** vínculo ativo em `student_academy_links` e bloqueia segundo vínculo em `inviteService` e `redeem_academy_activation_code` — **conflito** com o requisito de preservar vínculos múltiplos (§7).

**Classificação:** **auditoria concluída no repositório**; estado **produção Hosted parcial** (evidência C4.2 manual: schema cupom/RLS; sem auditoria completa de `invites`/`companies` em prod).

---

## 2. Arquitetura atual (visão lógica)

```mermaid
flowchart TB
  subgraph checkout [Checkout]
    Cakto[Cakto webhook]
    Stripe[Stripe webhook]
  end
  subgraph b2b_co [Modelo companies]
    Co[companies master_code max_licenses]
    CL[company_licenses]
    Inv[invites uso único]
  end
  subgraph b2b_as [Modelo academy_subscriptions]
    AS[academy_subscriptions activation_code]
    SAL[student_academy_links]
    RPC13[preview/redeem RPC 013]
  end
  subgraph b2c [Cupons B2C]
    CP[coupons]
    UCL[user_coupon_links]
    RPCc[validate_and_apply_coupon]
  end
  subgraph app [Frontend]
    LP[LoginPage]
    SM[StudentManagementPage]
    Act[ActivationScreen]
  end
  Cakto --> Co
  Cakto --> Inv
  LP --> Inv
  LP --> RPCc
  LP --> RPC13
  Act --> RPC13
  SM --> Inv
  RPC13 --> AS
  RPC13 --> SAL
  RPCc --> CP
  RPCc --> UCL
```

---

## 3. Investigação do sistema de convites — respostas A–H

### 3.1 Objetos e evidências

| Objeto | Evidência |
|--------|-----------|
| Tabela `invites` | `services/inviteService.ts` (INSERT/SELECT/UPDATE); `docs/CODIGOS_CONVITE_ACADEMIA.md`; webhook `cakto-webhook/index.ts` ~L441 |
| Tabela `invite_usages` | `supabase/migration_criar_tabela_invite_usages.sql` |
| Código mestre `companies.master_code` | `cakto-webhook/index.ts` (RPC `generate_master_code`); `companyService.ts` |
| Código assinatura `academy_subscriptions.activation_code` | `012b_academy_tables_baseline.sql`, `013_academy_activation_security.sql` |
| Geração invite | `inviteService.createInvite`: `Math.random().toString(36).substring(2, 8).toUpperCase()`, expiração padrão 7 dias |
| Geração pós-compra | Webhook: 6 chars, expira 365 dias, role `student`, `status: pending` |
| Validação invite | `validateInvite`: SELECT direto em `invites` pelo **cliente** Supabase |
| Aceite | `acceptInvite`: UPDATE `users` (`academy_id`, `academias_id`, `tenant_role`); marca invite `accepted`; `logInviteUsage` |
| Validação academia (vagas) | `preview_academy_activation_code`, `redeem_academy_activation_code` — **SECURITY DEFINER**, `auth.uid()` |
| UI admin | `StudentManagementPage.tsx`: `createInvite`; estado `activationCode` declarado mas **sem** `setActivationCode` no repo (UI de “código fixo” não carregada) |
| UI aluno | `LoginPage.tsx` (`?invite=` / hash); `ActivationScreen.tsx` (`activationCodeService`); `ActivationSuccessPage.tsx` (SELECT `invites`) |
| Documentação | `docs/CODIGOS_CONVITE_ACADEMIA.md`, `docs/IMPLEMENTACAO_CONVITE_AUTOMATICO.md` |

### 3.2 Perguntas A–H

| ID | Pergunta | Resposta (com evidência) |
|----|----------|---------------------------|
| **A** | Já existe código **fixo** por academia? | **Parcial / dois mundos.** (1) **`academy_subscriptions.activation_code`**: um código por linha de assinatura, compartilhável — `012b`, `013`. (2) **`invites`**: não é fixo; cada linha é um código novo. (3) **`master_code`**: fixo por `companies`, documentado como **não** para aluno (`CODIGOS_CONVITE_ACADEMIA.md`). **NÃO VERIFICADO** se prod usa `academy_subscriptions` em prod vs só `companies`. |
| **B** | Código individual ou compartilhado? | **`activation_code`**: compartilhado. **`invites`**: teoricamente compartilhável até **uma** aceitação; depois `status != pending` invalida o mesmo código para outros (`validateInvite` L113–115). |
| **C** | Limite de utilizações? | **`invites`**: **1 uso por código** (não é contador N alunos no mesmo código). **`academy_subscriptions`**: `licenses_used` / `max_licenses` no redeem. **`companies`**: `max_licenses` vs count em `company_licenses`. **Cupons**: `max_uses` / `current_uses` (outro domínio). |
| **D** | Controle de vagas por assinatura? | **Sim** no caminho RPC 013. **Não** em `acceptInvite` (não chama `max_licenses`). **Parcial** em `companyService.addCompanyLicense`. |
| **E** | Impede duplo vínculo mesma academia? | **RPC redeem**: `already_activated` se já existe linha `(user, subscription)` (`013` L143–148). **Invite**: permite “mesma academia” no UPDATE (`inviteService` L169–173). **`company_licenses`**: reativa licença existente. |
| **F** | Proprietário vê/compartilha código? | Pode **gerar** invites em `StudentManagementPage` (`createInvite`). Trecho UI `activationCode` + copiar clipboard **nunca recebe valor** (só `useState` inicial). **NÃO VERIFICADO** se admin vê `master_code` noutra tela (`companyService` expõe `masterCode` no tipo `Company`). |
| **G** | Aluno usa no cadastro ou depois? | **Cadastro:** `LoginPage` + `invite` param → `validateInvite` → pós-auth `acceptInvite`. **Depois:** `ActivationScreen` → `validateAndActivateCode` (academia 013). **Misto:** `authFlowService` tenta cupom **ou** activation (`supabaseService.ts` ~L1102). |
| **H** | Validação servidor vs frontend? | **`invites`**: validação via **PostgREST no cliente** (SELECT em `invites`) — não RPC dedicada. **Academia 013**: **servidor** (RPC). **Cupons**: RPC (`preview_coupon_code`, `validate_and_apply_coupon`). |

---

## 4. Inventário de tabelas (relevantes)

| Tabela | Função | Fonte |
|--------|--------|-------|
| `users` | Perfil, `plan_type`, `academy_id`, `academias_id`, `tenant_role`, limites uso | Hosted C4.2 colunas; `schema.sql` |
| `companies` | Academia B2B, `master_code`, `max_licenses`, status pagamento | `cakto-webhook`, `companyService` |
| `company_licenses` | Vínculo usuário ↔ empresa + assinatura | `companyService.ts` |
| `gyms` | Espelho operacional (id texto) | Webhook Cakto |
| `academy_subscriptions` | Assinatura B2B alternativa, `activation_code`, contadores licença | `012b` |
| `student_academy_links` | Aluno ↔ assinatura academia, status active/blocked | `012b`, `013`, `014` |
| `app_plans` | Catálogo slug / limites voz | `012b`, `subscriptionService` |
| `invites` | Convites efêmeros, role student/personal | `inviteService`, webhook |
| `invite_usages` | Auditoria de uso de invite | migration dedicada |
| `coupons` | Cupons B2C/Cakto | `migration_criar_sistema_cupons_cakto.sql`, Hosted |
| `user_coupon_links` | Vínculo usuário-cupom | idem |
| `user_subscriptions` | B2C direto | `subscriptionService.checkUserAccess` |
| `subscription_plans` | Catálogo legado | migrations 010+ |
| `b2b_codes` | Códigos B2B pós-pagamento | `011`, `InviteCodeEntry` |
| `activation_codes` | Personal trainer (legado) | `personalTrainerService.ts` |
| `payments`, `invoices`, `cakto_webhooks` | Billing | Edge `cakto-webhook` |

**Hosted (evidência usuário C4.2):** `coupons`, `user_coupon_links`, `users` confirmados; triggers `increment_coupon_usage` / `decrement_coupon_usage` ativos — modelo **pré-020b**.

---

## 5. Inventário de serviços, RPCs e Edge Functions

| Componente | Arquivo / migration | Papel |
|------------|---------------------|-------|
| `inviteService` | `services/inviteService.ts` | CRUD convites, accept no cliente |
| `activationCodeService` | `services/activationCodeService.ts` | Preview/redeem academia 013 |
| `academyAccessService` | `services/academyAccessService.ts` | `get_student_academy_access` (014) |
| `companyService` | `services/companyService.ts` | Empresa, licenças, master code |
| `couponService` | `services/couponService.ts` | Preview/apply cupom (020a/020b repo) |
| `couponService` legado | `services/supabaseService.ts` | Shim + `authFlowService` signup |
| `subscriptionService` | `services/subscriptionService.ts` | B2C + academia via RPC |
| `authFlowService` (em supabaseService) | signup com cupom **ou** activation | |
| `personalTrainerService` | `activation_codes` | Personal |
| `cakto-webhook` | `supabase/functions/cakto-webhook/index.ts` | Companies, invite padrão, B2C |
| `stripe-webhook` | `supabase/functions/stripe-webhook/` | B2C (não detalhado nesta fase) |
| RPC `preview_academy_activation_code` | `013` | Vagas + status |
| RPC `redeem_academy_activation_code` | `013` | Vínculo transacional |
| RPC `get_student_academy_access` | `014` | Acesso aluno sem vazar código |
| RPC cupom | `012`, `020a`, `020b`, legado Cakto | Apply B2C |
| `preview_coupon_code` | `020a` (repo) | **NÃO VERIFICADO** em prod (C4.2 parcial) |
| `check_coupon_payment_access` | `020a` shim / legado | Grep app: **sem** `.rpc()` no TS |

---

## 6. Fluxo atual de convites

1. **Compra academia (Cakto):** cria `companies` + `master_code` + opcional `invites` (6 chars, 1 ano) — webhook.
2. **Admin:** pode gerar novos `invites` (7 dias) — `StudentManagementPage`.
3. **Aluno:** link `?invite=CODE` → `LoginPage` valida no cliente → registro → `acceptInvite` atualiza `users` + auditoria.
4. **Alternativo:** `ActivationScreen` com código tipo academia → RPC 013 (requer login).
5. **Documentação** afirma convites **manuais**; webhook contradiz parcialmente (auto 1 invite).

**Lacunas vs modelo 024:** código **não fixo** no fluxo `invites`; **sem** bloqueio de vagas no accept; **dois** modelos B2B (`companies` vs `academy_subscriptions`) sem unificação clara no webhook.

---

## 7. Fluxo atual de cupons

1. Usuário informa código no cadastro (`LoginPage`, `InviteCodeEntry` via `couponService`).
2. `preview_coupon_code` (quando existe) → plano vinculado.
3. Pós-auth: `validate_and_apply_coupon` + triggers em `user_coupon_links` (Hosted atual).
4. Integração Cakto: `cakto_customer_id`, `linked_accounts_count`, `check_coupon_payment_access` (legado SQL — **sem consumidor TS** principal).
5. Migrations **020a/b/021** no repo preparam aposentar triggers e endurecer RLS — **não alinhadas** à decisão de abandono de cupons.

---

## 8. Fluxo de planos e assinaturas

| Trilha | Planos | Contratação | Status / expiração |
|--------|--------|-------------|-------------------|
| B2C | `user_subscriptions` + `app_plans` / `subscription_plans` | Cakto/Stripe checkout | `subscriptionService`, webhooks |
| Academia `companies` | `plan_type`, `max_licenses`, `expires_at` | Cakto webhook academia | `companyService`, `cancellationService` |
| Academia `academy_subscriptions` | `plan_slug`, `max_licenses`, `status` | **NÃO VERIFICADO** criação no webhook | RPC 013 consumo licenças |
| Aluno via academia | Acesso features | `get_student_academy_access` | Não altera `plan_type` no redeem 013 (comentário migration) |

**Ampliação de capacidade:** conceitualmente `max_licenses` em `companies` / `academy_subscriptions`; upgrade via `upgradeDowngradeService` / novos pagamentos — **NÃO VERIFICADO** fluxo único.

---

## 9. Controle atual de alunos / vagas

| Conceito | Onde | Como |
|----------|------|------|
| **Vínculo academia-aluno (modelo 012b)** | `student_academy_links` | Insert só via RPC; `licenses_used++` |
| **Vínculo empresa** | `company_licenses` | Count `status=active` vs `companies.max_licenses` |
| **Vínculo “soft”** | `users.academy_id`, `academias_id` | `acceptInvite` |
| **Um ativo global** | `idx_student_academy_one_active` | **Um** link `active` por `student_user_id` |
| **Staff na contagem** | — | **NÃO VERIFICADO**; invites têm role `personal` sem contagem em 013 |
| **Frontend** | `StudentManagementPage` | `getCompanyLicenseStats` |
| **Concorrência** | RPC 013 | `SELECT FOR UPDATE` em `academy_subscriptions` |
| **Concorrência** | `invites` / `companyService` | Sem prova de serialização forte no accept invite |

**Diferença pedida vs código:** “alunos cadastrados” ≠ “com licença ativa” ≠ “com invite aceito” — o sistema mistura `users`, `company_licenses` e `student_academy_links`.

---

## 10. Arquitetura multi-tenant e personal trainer

| Requisito desejado | Situação no repo |
|--------------------|------------------|
| Vários alunos por academia | **Sim** (companies / links) |
| Aluno em **várias** academias | **Não** — `already_linked` 013; invite bloqueia segunda `academy_id` |
| Personal próprio ambiente | `personalTrainerService` + `activation_codes` |
| Personal na academia | `invite` role `personal` |
| Vínculos simultâneos academia + personal | **Parcial** — campos coexistem; regras não unificadas |
| Permissões por vínculo | `tenant_role`, `gym_role`, RLS parcial em `companies` (migrations 011+) |
| Isolamento dados | `gym_id` em históricos; **NÃO VERIFICADO** cobertura total |

**Impacto 024:** unificar convite fixo **sem** reintroduzir “um vínculo global” se multi-academia for requisito firme.

---

## 11. Auditoria de segurança (evidência estática)

| Tema | Achado | Evidência |
|------|--------|-----------|
| Validação convite | SELECT cliente em `invites` | `inviteService.validateInvite` |
| Adivinhação código | Invites 6 chars alfanuméricos | `createInvite`, webhook |
| Código academia | RPC com mínimo 4 chars | `013` |
| Vazamento `activation_code` | Mitigado 014/015 | REVOKE SELECT, RPC agregada |
| Cupons em prod | RLS + privilégios amplos **pré-021** | C4.2 Bloco 5 (anon/auth CRUD em tabelas cupom) |
| Rate limiting | — | **NÃO VERIFICADO** em RPC convite |
| `acceptInvite` UPDATE `users` | Cliente pode tentar se RLS permitir UPDATE | Depende RLS `users` (016/018) |
| Concorrência vagas | Forte em 013; fraca em invites | §9 |
| Billing self-service | Trigger `protect_users_billing_columns` | migrations 012/016 |

---

## 12. Dependências de cupons — classificação

Legenda: **(1)** exclusivo cupom / remoção; **(2)** compartilhado; **(3)** pagamentos; **(4)** auth; **(5)** investigar.

| Artefato | Classificação | Notas |
|----------|---------------|-------|
| `coupons`, `user_coupon_links` | (1) | Domínio cupom |
| `preview_coupon_code`, `validate_and_apply_coupon` | (1)/(2) | Auth signup se mantido fluxo código único |
| `increment/decrement_coupon_usage` + triggers | (1) | Hosted ativo |
| `check_coupon_payment_access` | (3)/(5) | Legado Cakto; sem TS consumer |
| `coupon_apply` GUC | (2) | `protect_users_billing_columns` |
| `couponService.ts`, testes `couponArchitecture.test.ts` | (1) | |
| `LoginPage` validate/apply coupon | (2) | Trial sem cupom existe |
| `InviteCodeEntry` → `couponService` | (2) | Mistura cupom + B2B |
| `authFlowService` signup | (2) | Cupom **ou** activation |
| `020a/020b/021` migrations | (1) | **Não aplicar** se cupom aposentado |
| `promotionService.ts` (IndexedDB) | (5) | Nome “Coupon” mas **não** Postgres |
| `promotionalCodeService` | (5) | `ActivationScreen` — investigar tabela |

---

## 13. Proposta conceitual alinhada ao modelo 024 (sem implementar)

**Recomendação de reaproveitamento:**

1. **Base de vagas e resgate transacional:** evoluir **`academy_subscriptions` + RPC redeem/preview** (ou fundir com `companies` + contador único) em vez de `invites` de uso único.
2. **Código fixo:** persistir **um** `invite_code` ou renomear `activation_code` por academia/assinatura; expor ao dono via RPC/admin **sem** SELECT cliente na tabela de segredos (padrão 014).
3. **Signup aluno:** substituir `validateInvite` cliente por **`preview_gym_invite_code`** + **`redeem_gym_invite_code`** (nomes exemplares) com: assinatura ativa, `licenses_used < max_licenses`, idempotência `(user_id, academy_id)`, suporte futuro multi-vínculo se remover índice global único.
4. **Desativar cupom:** rotear `LoginPage` / `authFlowService` para convite academia; manter Cakto apenas para **contratação do plano**, não para cupom B2C.
5. **Pagamentos:** manter webhooks; na compra academia atualizar `max_licenses` e gerar/rotacionar código fixo (opcional) — **não** gerar `invites` de 6 chars uso único.

Fluxo 1–10 do briefing: **parcialmente implementado** nos passos 6–8 apenas no RPC 013; faltam unificação produto, UI proprietário, cadastro sem cupom, multi-vínculo.

---

## 14. Matriz de impacto e substituição

| Componente atual | Situação encontrada | Destino recomendado | Risco |
|------------------|---------------------|---------------------|-------|
| **Cupons** | Ativos em prod; app depende signup | **Aposentar**; manter leitura até migração dados | Alto se remover antes do fluxo convite |
| **Convites `invites`** | Uso único; validação cliente | **Substituir** por código fixo + RPC | Médio (URLs antigas) |
| **`activation_code` (013)** | Compartilhado + vagas | **Reutilizar** como convite B2B | Baixo se alinhar webhook |
| **`companies` licenças** | Ativo no Cakto | **Unificar** com assinatura ou manter como fonte verdade | Alto (dados duplicados) |
| **Planos** | `app_plans` + `subscription_plans` | **Consolidar** catálogo | Médio |
| **Assinaturas** | Múltiplas tabelas | Uma linha por academia contratante | Médio |
| **Controle alunos** | 3 mecanismos | Um contador + vínculos normalizados | Alto |
| **Vínculos** | Índice 1 ativo global | **Redesenhar** para multi-academia | Alto |
| **Pagamentos** | Cakto/Stripe | **Manter**; tirar cupom do pós-pagamento aluno | Baixo |
| **RLS** | Academia 014 forte; cupons fracos em prod | Endurecer convites; **não** aplicar 021 cupom se aposentar | Médio |

### Migrations 020a / 020b / 021 (não apagar arquivos)

| Migration | Finalidade | Se produto abandona cupons |
|-----------|------------|----------------------------|
| **020a** | `preview_coupon_code`, shim `check_coupon_payment_access` | **Não aplicar** em prod; opcional em staging legado |
| **020b** | Apply transacional, remove triggers contador | **Não aplicar** se tabelas cupom forem descontinuadas |
| **021** | RLS/privilégios cupom | **Substituída** por fase de desmonte RLS ou DROP controlado |

**Dependência externa:** `check_coupon_payment_access` pode ainda ser chamada por integração legada — **NÃO VERIFICADO** (logs API sugeridos em C4.1).

---

## 15. Riscos e pontos NÃO VERIFICADO

| ID | Item |
|----|------|
| NV1 | Qual modelo B2B está populado em **produção** (`companies` vs `academy_subscriptions`) |
| NV2 | Políticas RLS atuais de `invites` no Hosted |
| NV3 | Volume e dependência de cupons ativos em `user_coupon_links` |
| NV4 | Stripe vs Cakto split por tipo de cliente |
| NV5 | `activationCode` UI em `StudentManagementPage` (estado morto) |
| NV6 | Chamadas API `check_coupon_payment_access` em produção |

**Riscos críticos:**

1. **Dupla arquitetura B2B** → contagem de vagas inconsistente.  
2. **Convite sem RPC** → bypass e corrida de vagas.  
3. **Índice um vínculo ativo** → impede multi-academia exigido.  
4. **Abandono de cupom** com Hosted ainda em triggers legados.  

---

## 16. Plano sugerido de implementação por fases (pós-revisão humana)

| Fase | Conteúdo |
|------|----------|
| **024.2** | Decisão fonte verdade (companies vs academy_subscriptions); diagrama dados alvo |
| **024.3** | RPC convite fixo + preview/redeem; remover SELECT cliente `invites` |
| **024.4** | UI proprietário (ver/copiar código); webhook gera código fixo |
| **024.5** | Cadastro aluno: apenas convite + login; remover cupom UI |
| **024.6** | Migração dados / desativar cupons; DROP ou arquivar triggers |
| **024.7** | Multi-vínculo (se confirmado produto): índices e RPC |
| **024.8** | Hardening RLS + testes concorrência vagas |

---

## 17. Classificação final

| Item | Status |
|------|--------|
| Auditoria repositório | **Concluída** |
| Auditoria produção | **Parcial** (C4.2 cupom/schema; sem `invites`/RLS completo) |
| Arquivo criado | `docs/FASE_024_1_AUDITORIA_ARQUITETURA_ACESSO_CONVITES.md` |
| Arquivos modificados | **Somente** este relatório |
| Testes executados | Nenhum (READ-ONLY) |
| Hosted / SQL / migrations alterados | **Não** |
| Estrutura aproveitável para convite fixo | **Sim — parcial:** RPC 013 + `max_licenses`; **não** fluxo `invites` atual |
| Próxima fase recomendada | **024.2** — decisão de unificação B2B + especificação RPC “convite fixo” |

---

## Apêndice — referências de arquivo (amostra)

- Migrations academia: `supabase/migrations/012b_*`, `013_*`, `014_*`, `015_*`
- Cupom: `supabase/migration_criar_sistema_cupons_cakto.sql`, `020a`, `020b`, `021`
- Serviços: `services/inviteService.ts`, `activationCodeService.ts`, `companyService.ts`, `couponService.ts`
- UI: `pages/LoginPage.tsx`, `pages/StudentManagementPage.tsx`, `pages/ActivationScreen.tsx`, `components/InviteCodeEntry.tsx`
- Webhook: `supabase/functions/cakto-webhook/index.ts`
- Diagnóstico Hosted parcial: `docs/FASE_023_C4_2_ACOMPANHAMENTO_DIAGNOSTICO.md`