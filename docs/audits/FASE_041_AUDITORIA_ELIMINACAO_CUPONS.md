# FASE 041 — Auditoria e planejamento para eliminação definitiva do sistema de cupons

**Projeto:** FitCoach.IA  
**Tipo:** Auditoria e planejamento READ-ONLY (sem implementação)  
**Data de referência:** alinhado às fases 040.4–040.6 (evidências Hosted Q0–Q10 + inventário repo)

**Decisão de produto:** o FitCoach.IA **não deve possuir** sistema de cupons promocionais, descontos, campanhas promocionais nem códigos promocionais no sentido comercial. O mecanismo oficial de vínculo do aluno é o **código de acesso/vínculo da academia** (join code), recurso distinto e **preservado**.

---

## 1. Resumo executivo

### Estado atual

| Camada | Situação | Evidência |
|--------|----------|-----------|
| **Frontend (repo)** | Cadastro/marketing ainda integra cupons Supabase via `couponService` (`preview_coupon_code`, `validate_and_apply_coupon`) em `LoginPage`, `LandingPage`, `authFlowService` | CONFIRMADO NO REPOSITÓRIO |
| **Frontend (repo)** | Segundo e terceiro mecanismos promocionais: `promotionService` (IndexedDB) e `promotionalCodeService` + `ActivationScreen` (`promotional_codes`) | CONFIRMADO NO REPOSITÓRIO |
| **Join code academia** | `AcademyJoinPage`, `joinCodeService`, rota `#/academy-join` — sem dependência de `coupons` | CONFIRMADO NO REPOSITÓRIO |
| **Hosted (Q0–Q10)** | Tabelas `coupons` / `user_coupon_links` existem; RLS **desligado**; `anon`/`authenticated` com **escrita**; apply **legado** (sem links, sem `preview_coupon_code`); triggers increment/decrement ativos | CONFIRMADO NO HOSTED |
| **Hosted dados** | 10 cupons, 0 links, 18 usos em contadores (TESTE-*); 5 com `cakto_customer_id`; assinaturas/pagamentos zerados em inventário citado | CONFIRMADO NO HOSTED |
| **Benefícios** | 1 usuário monthly/active sem assinatura/pagamento nos registros citados — **não prova** cupom | INFERÊNCIA / EXIGE DECISÃO HUMANA |

### Conclusão

A eliminação é **planejável** em três frentes paralelas: (1) **UI + RPC** cupom Supabase; (2) **promo** local/IndexedDB e `promotional_codes`; (3) **objetos DB** Hosted com hardening de GRANTs **antes** de DROP. O código de academia e as integrações Stripe/Cakto/B2B/master **não** devem ser tocados na mesma edição lógica que dropa cupons.

**Nada neste documento autoriza DDL/DML, deploy ou alteração de benefícios.**

---

## 2. Inventário completo de ocorrências

Legenda: **ATIVO** = rota ou fluxo referenciado no app; **ÓRFÃO** = código sem rota/mount; **LEGADO** = SQL/docs/testes fora do runtime; **P** produção.

### 2.1 Produção — cupons Supabase (P, ATIVO salvo `preview` no Hosted)

| Arquivo | Linhas (ref.) | Símbolo | Finalidade | Dependências | Remover? | Impacto |
|---------|---------------|---------|------------|--------------|----------|---------|
| `services/couponService.ts` | 1–157 | `validateCoupon`, `applyCouponToUser` | RPC preview/apply | Supabase RPCs | Sim | Quebra signup cupom |
| `pages/LoginPage.tsx` | 19, 54–772, 1938–2270 | estados/UI cupom | Cupom no cadastro | `couponService`, `isSharedJoinCode` | Sim | Manter ramos join |
| `pages/LandingPage.tsx` | 5, 17–422 | tela `coupon` | Marketing B2C | `validateCoupon` | Sim | Landing só home/register |
| `services/supabaseService.ts` | 707–777, 790–1112 | `couponService`, `registerWithInvite` | Signup + apply | preview, apply, GUC indireto | Adaptar | Remover ramo cupom |
| `types.ts` | 299–332 | `Coupon`, `UserCouponLink` | Tipos | schema cupons | Sim | TSC |
| `components/InviteCodeEntry.tsx` | 5–80 | `couponService.validateCoupon` | Validação entrada | `preview_coupon_code` | Sim | ÓRFÃO (`App.tsx` não monta) |
| `components/LoginOrRegister.tsx` | 14, 251–271 | `couponCode` | `registerWithInvite` | cupom | Sim | ÓRFÃO parcial |
| `utils/joinCodeUtils.ts` | — | `isSharedJoinCode` | **Não é cupom** | — | **Não** | Protege academia |

### 2.2 Produção — promoções adicionais (escopo FASE 041)

| Arquivo | Linhas | Símbolo | Finalidade | Tipo | Remover? |
|---------|--------|---------|------------|------|----------|
| `services/promotionService.ts` | 1–323 | cupons % IndexedDB | Promo loja local | ATIVO só auto-init | **Sim** (produto) |
| `services/promotionalCodeService.ts` | 1–115+ | `promotional_codes` | Trial/desconto Supabase | ATIVO se `/activation` | **Sim** (produto) |
| `pages/ActivationScreen.tsx` | 12, 21–133 | UI promo | Aplicar promo | Rota `#/activation` | **Sim** ou redesign |

**Não confundir** com: `b2bCodeService`, `masterCodeService`, `activationCodeService` (academia), `joinCodeService`.

### 2.3 Testes

| Arquivo | Classificação | Remover? |
|---------|---------------|----------|
| `services/__tests__/couponArchitecture.test.ts` | T cupom RPC | Sim |
| `supabase/tests/coupon_023b3_*` | T PG cupom | Sim/arquivar |
| `services/__tests__/joinCodeUtils.test.ts` | T join (menciona cupom negativo) | **Preservar** |

### 2.4 Migrations numeradas (M)

| Arquivo | Objetos cupom |
|---------|---------------|
| `012_audit_remediation.sql` | `validate_and_apply_coupon` legado; `coupon_apply` no trigger |
| `016`–`019`, `022_join_code_shared_adhesion.sql` | `coupon_apply` em `protect_users_billing_columns` |
| `020a_coupon_preview_additive.sql` | `preview_coupon_code`, shim `check_*`, UNIQUE link |
| `020b_coupon_apply_transactional_consolidation.sql` | apply novo; DROP triggers increment/decrement |
| `021_coupon_rls_and_privilege_hardening.sql` | RLS/REVOKE tabelas; grants RPC cupom (+ reforço 6 RPCs billing) |

**025/025b:** sem menção cupom — CONFIRMADO NO REPOSITÓRIO.

### 2.5 SQL legado / diagnóstico (LEGADO)

`supabase/schema.sql`, `migration_criar_sistema_cupons_cakto.sql`, `cupons_teste_completos.sql`, `docs/DIAGNOSTICO_*.sql`, `docs/sql/FASE_024_9_*`, etc. (>70 arquivos com termo "coupon" no grep). Impacto runtime: **nenhum**; limpeza documental pós-cutover.

### 2.6 Variáveis de ambiente / IndexedDB

| Local | Termo | Resultado |
|-------|-------|-----------|
| `.env*` no app | coupon | NÃO VERIFICADO além de openGym legado |
| IndexedDB | `promotion_coupons` via `databaseService` | CONFIRMADO NO REPOSITÓRIO (`promotionService`) |
| `promotional_codes` | tabela Supabase assumida | Pode não existir no Hosted — NÃO VERIFICADO |

### 2.7 Termos descartados (não são cupom)

| Termo / fluxo | Natureza |
|---------------|----------|
| `activation_code` academia | B2B assinatura academia |
| `redeem_master_code` | Master owner |
| `activate_b2b_code` / `issue_b2b_code` | B2B pago |
| `preview_company_join_code` | **Código vínculo academia** |
| `invite` query param | Convite individual legado (`invites`) |

---

## 3. Fluxos ativos e órfãos

### 3.1 Fluxos ATIVOS (cupom/promo)

```mermaid
flowchart TD
  LP[LoginPage signup] --> CS[couponService]
  CS --> P[preview_coupon_code]
  CS --> A[validate_and_apply_coupon]
  LP --> J[isSharedJoinCode -> academy-join msg]
  Land[LandingPage] --> CS
  AFS[authFlowService.registerWithInvite] --> CS
  ACT[ActivationScreen /activation] --> PCS[promotionalCodeService]
  PROM[promotionService init] --> IDB[promotion_coupons IndexedDB]
```

- **Cadastro depende de cupom?** **Não obrigatoriamente** — trial 3 dias sem cupom existe no `LoginPage` (CONFIRMADO NO REPOSITÓRIO). Cupom altera trial/plan_type quando preenchido.
- **Hosted:** `preview_coupon_code` **ausente** — fluxo cupom no app **provavelmente falha** no preview; apply legado ainda existe (**INFERÊNCIA**).

### 3.2 Fluxos ÓRFÃOS

- `InviteCodeEntry` — comentado/removido de `App.tsx`.
- `LoginOrRegister` — legado, cupom opcional.

### 3.3 Fluxo OFICIAL academia (preservar)

`#/academy-join` → `previewCompanyJoinCode` / `redeemCompanyJoinCode` — pós-login, vagas, `already_linked`, multi-empresa via contexto 025.

---

## 4. Dependências locais (repo)

Ver seção 2. Consumidores RPC:

| RPC | Chamadores TS |
|-----|----------------|
| `preview_coupon_code` | `couponService.ts`, `supabaseService.couponService` |
| `validate_and_apply_coupon` | `couponService.applyCouponToUser`, `authFlowService` |
| `check_coupon_payment_access` | Nenhum TS direto (legado SQL / shim 020a) |

Edge Functions: **nenhuma** referência cupom — CONFIRMADO NO REPOSITÓRIO.

---

## 5. Dependências Hosted comprovadas

(Evidências proprietário — FASE 040.4/040.6)

| Objeto | Hosted |
|--------|--------|
| `public.coupons` | Existe; RLS off; escrita anon/auth |
| `public.user_coupon_links` | Existe; RLS off; escrita anon/auth; 0 linhas |
| `preview_coupon_code` | **Não existe** |
| `validate_and_apply_coupon(text,uuid)` | Legado: +current_uses; update users; sem link; sem FOR UPDATE |
| `check_coupon_payment_access` | Existe; sem validação Cakto efetiva |
| `increment/decrement` + triggers | Existem e ativos |
| `unique_user_coupon_link` | Existe |
| Migrations 020b/021 | **Não refletidas** |

Cron jobs cupom: **NÃO VERIFICADO** (nenhuma referência no repo).

---

## 6. Incompatibilidades local × Hosted

| Aspecto | Repo local (app + mig. 020a/b/021) | Hosted |
|---------|--------------------------------------|--------|
| Preview antes do apply | Obrigatório no TS | RPC ausente |
| Apply transacional + links | 020b | Legado 012 |
| RLS + REVOKE tabelas | 021 | RLS off, grants amplos |
| Contadores vs links | 020b alinha em novos applies | 18 uses, 0 links |
| `promotional_codes` | `promotionalCodeService` | Existência **NÃO VERIFICADA** |

---

## 7. Riscos de segurança

| ID | Risco | Severidade |
|----|-------|------------|
| S1 | Escrita cliente em `coupons` no Hosted | **Crítico** |
| S2 | EXECUTE `validate_and_apply_coupon` muta `users` | Alto |
| S3 | App sem preview mas com UI cupom | Médio (UX/erro) |
| S4 | Confusão UX cupom vs código academia | Médio |
| S5 | Remoção `coupon_apply` antes de DROP RPC | Baixo se ordenado |

---

## 8. Dados e benefícios a preservar

**Regras (FASE 041):**

- Não alterar `plan_type`, `subscription_status` nem benefícios existentes na implementação futura sem decisão.
- Não concluir que 1 usuário monthly/active veio de cupom só pelas evidências citadas.
- 18 usos em contadores **não** mapeiam 18 usuários nem links.

**Estratégia:**

1. Snapshot READ-ONLY exportado (users relevantes, cupons, contadores).
2. Manter tabelas cupom em modo arquivo ou read-only após congelamento até decisão compliance.
3. Direitos comerciais ambíguos: tratar como **ativos** até esclarecimento (EXIGE DECISÃO HUMANA).
4. Não usar `current_uses` como base para revogação.

---

## 9. Arquivos e objetos removíveis (futuro)

### App

- `services/couponService.ts` (remover)
- Trechos cupom: `LoginPage`, `LandingPage`, `supabaseService` (coupon + ramo apply)
- `InviteCodeEntry`, ramo cupom `LoginOrRegister`
- `types.ts`: `Coupon`, `UserCouponLink`
- `promotionService.ts` + setting `promotion_coupons`
- `promotionalCodeService.ts` + UI `ActivationScreen` (ou substituir por fluxo não-promo)
- Testes cupom 023b3

### Hosted (após fases G)

- RPCs cupom; triggers increment/decrement; tabelas `coupons`, `user_coupon_links`
- Grants/policies exclusivos

### Manter

- `joinCodeUtils`, `joinCodeService`, `AcademyJoinPage`, billing, webhooks, master/B2B, academia 013–015

---

## 10. Objetos compartilhados que permanecem

| Objeto | Motivo |
|--------|--------|
| `protect_users_billing_columns()` + `trg_protect_users_billing_columns` | Stripe, Cakto, join, recarga, B2B, trial |
| GUCs `trusted_billing_mutation`, `billing_trusted_uid` | Todos os fluxos comerciais |
| `021` blocos não-cupom (6 RPCs billing) | Hardening geral |
| `redeem_company_join_code`, `company_licenses`, etc. | Vínculo academia |

**`coupon_apply`:** remover **somente** da whitelist do trigger após prova de zero consumidores (corpo `pg_get_functiondef` corpus `public`).

---

## 11. Sequência de implementação (10 fases — não executar)

### Fase 1 — Remoção interfaces cupom/promo

- **Arquivos:** `LoginPage`, `LandingPage`, `ActivationScreen` (promo), textos cupom/desconto
- **Hosted:** nenhum
- **Pré-requisito:** decisão produto sobre `ActivationScreen`
- **Conclusão:** zero UI cupom/promo
- **Rollback:** revert frontend

### Fase 2 — Remoção dependências frontend

- **Arquivos:** `couponService.ts`, imports, `promotionService`, `promotionalCodeService`
- **Conclusão:** build sem RPC cupom/promo
- **Rollback:** revert

### Fase 3 — Cadastro/onboarding sem cupom

- **Arquivos:** `authFlowService`, trial em `LoginPage`
- **Conclusão:** signup = trial/free ou assinatura paga; sem branch `plan_linked` cupom
- **Rollback:** revert

### Fase 4 — Validação código academia

- **Arquivos:** `AcademyJoinPage`, testes join
- **Hosted:** join RPCs intactas
- **Conclusão:** regressão join verde
- **Rollback:** N/A

### Fase 5 — Backend cupom: congelar

- **Hosted:** REVOKE escrita tabelas; REVOKE EXECUTE apply/check; opcional RLS 021-parcial
- **Pré-requisito:** Fase 2 em produção
- **Conclusão:** Q3 Hosted sem escrita cliente
- **Rollback:** GRANT restore documentado

### Fase 6 — DROP RPCs/triggers exclusivos cupom

- **Hosted:** increment/decrement, validate_and_apply, check, preview (se existir)
- **Conclusão:** catálogo sem funções cupom
- **Rollback:** restore SQL defs backup

### Fase 7 — Trigger: retirar `coupon_apply`

- **Migration:** novo corpo `protect_users_billing_columns` (base 022 sem cupom)
- **Pré-requisito:** Fase 6
- **Rollback:** restore trigger body

### Fase 8 — Tabelas, grants, índices, constraints

- **Hosted:** archive ou DROP `coupons` / `user_coupon_links` após export + decisão humana
- **Rollback:** restore backup

### Fase 9 — Integrações comerciais

- Smoke Stripe/Cakto/recargas/B2B/master/Super Admin
- **Conclusão:** checklist seção 13

### Fase 10 — Regressão + monitoramento

- Suítes + monitor RPC órfãs

**Não gerar SQL destrutivo nesta fase de auditoria.**

---

## 12. Plano de rollback

| Fase | Rollback |
|------|----------|
| 1–3 | Deploy frontend anterior |
| 5 | Script GRANT inverso (staging validado) |
| 6–8 | Restore backup PG ou migração inversa versionada |
| 7 | Restore função trigger anterior |

Dados: backup lógico antes Fase 8; não apagar sem export.

---

## 13. Testes obrigatórios futuros

| ID | Cenário |
|----|---------|
| T01 | Cadastro sem cupom/promo |
| T02 | Login |
| T03 | Aluno → código academia (preview + redeem) |
| T04 | Aluno existente + novo vínculo |
| T05 | Multi-organização (025) |
| T06 | Capacidade esgotada |
| T07 | Código inválido |
| T08 | Academia inativa/expirada |
| T09 | Código compartilhado N alunos (dentro da capacidade) |
| T10 | Staff/PT sem consumo vaga aluno |
| T11 | Stripe checkout + webhook |
| T12 | Cakto webhook + recarga |
| T13 | B2B + master |
| T14 | RLS/permissões críticas |
| T15 | Super Admin |
| T16 | Benefício legado monthly/active inalterado |
| T17 | Ausência chamadas RPC cupom (network) |
| T18 | IndexedDB sem `promotion_coupons` após limpeza |

Suítes repo: `joinCodeService.test.ts`, `activationCodeService.test.ts`, `academyAccessConfidentiality.test.ts`, `billingSecurity.test.ts`.

---

## 14. Critérios objetivos — eliminação concluída

1. **Produto:** nenhum fluxo de cupom, desconto promocional ou código promocional (incl. IndexedDB e `promotional_codes`).
2. **Código:** grep zero `preview_coupon_code`, `validate_and_apply_coupon`, `couponService` em `pages/` e `services/` (exceto docs históricos se arquivados).
3. **Hosted:** tabelas cupom arquivadas ou removidas; RPCs cupom ausentes; sem EXECUTE apply para clientes.
4. **Segurança:** sem escrita anon/auth em objetos cupom (ou objetos inexistentes).
5. **Academia:** join code 100% regressão verde.
6. **Billing:** Stripe, Cakto, recargas, B2B, master, trigger billing ativo sem `coupon_apply`.
7. **Dados:** decisão humana documentada; nenhum downgrade massivo de `plan_type`.
8. **Documentação:** `MIGRATIONS_BILLING_ORDER` atualizado na fase de implementação (futuro).

---

## ETAPA C — Confirmação código academia (checklist)

| # | Propriedade | Repo | Cupom? |
|---|-------------|------|--------|
| 1 | Não é cupom | join RPC em `companies.join_code` | **Não** |
| 2 | Não concede desconto | join não altera preço | **Não** |
| 3 | Não altera plano B2C global | redeem_join ≠ `coupon_apply` | **Não** (CONFIRMADO mig. 022 intenção) |
| 4 | Não substitui senha | exige login | **Sim** |
| 5 | Não cria segunda conta | mesmo `user_id` | **Sim** |
| 6 | Capacidade | `no_available_seats` | **Sim** |
| 7 | Vínculo indevido outra academia | validação código + licença | **Sim** |

**Incompatibilidades Hosted conhecidas:** join 022–025 podem não estar aplicadas no Hosted (FASE 040) — NÃO VERIFICADO neste doc; adesão pode cair em RPC 013 legado. **Não implementar correções aqui.**

---

## ETAPA F — Integrações comerciais (preservação)

| Integração | Depende cupom? |
|------------|----------------|
| Stripe | **Não** |
| Cakto webhook | **Não** (sem grep cupom) |
| Recargas | **Não** |
| `user_subscriptions` / planos | **Não** (cupom pode ter setado users paralelo) |
| B2B / master | **Não** |
| Join code / capacidade | **Não** |
| Super Admin | **Não** (sem acoplamento cupom no repo) |

---

## Declaração de conformidade READ-ONLY (FASE 041)

| Item | Status |
|------|--------|
| Código de aplicação alterado | **NÃO** (apenas este relatório em `docs/audits/`) |
| Migrations criadas | **NÃO** |
| SQL Hosted / DDL / DML | **NÃO** |
| Deploy / commit / push | **NÃO** |
| Benefícios/planos alterados | **NÃO** |

**Aguardando autorização expressa para implementação das fases 1–10.**

---

## Referências cruzadas

- FASE 040.3 — inventário dependências cupom  
- FASE 040.4 — SQL READ-ONLY Hosted cupons  
- FASE 040.5 / 040.6 — plano descontinuação e evidências Hosted  
- `docs/FASE_024_5_ESPECIFICACAO_CODIGO_CONVITE_SEM_CUPONS.md` — decisão arquitetural join vs cupom  

---

*Fim do relatório FASE 041.*