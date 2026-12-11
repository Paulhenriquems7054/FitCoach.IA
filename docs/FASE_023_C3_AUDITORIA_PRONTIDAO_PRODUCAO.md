# FASE 023-C.3 — Auditoria de prontidão para implantação em produção

**Projeto:** FitCoach.IA  
**Destino planejado:** Produção — Supabase Project Ref `dbugchiwqwnrnnnsszel`  
**URL (pública):** `https://dbugchiwqwnrnnnsszel.supabase.co`  
**Data:** 2025-11-24  
**Modo:** READ-ONLY (sem Hosted, sem SQL remoto, sem apply, sem deploy, sem commit).  
**Diretriz da fase:** preparar **planejamento** de implantação em produção; **não** implementar Docker, Supabase Local, novo projeto Supabase ou homologação alternativa nesta fase. Produção **protegida** (nenhuma mutação).

---

## 1. Resumo executivo

| Tópico | Conclusão |
|--------|-----------|
| Pacote SQL cupom (020a / 020b / 021) | **Maduro no repositório** — revisado em 023-B.3; testes PG isolados **PASSOU** (relatório B3); `search_path` endurecido em 020a/020b |
| Frontend no repo | **Alinhado** a preview + apply RPC; **sem** SELECT direto em `coupons` / `user_coupon_links` |
| Estado do banco **produção** | **Remoto desconhecido** para 010–021 (sem evidência de apply no repo); baseline cupons presumida no Hosted legado, **não confirmada** |
| Consumidores externos `check_coupon_payment_access` | **Não mapeados** (fora do TS); risco **ALTO** até logs Dashboard |
| Sequência FE × DB | **Crítica:** aplicar **só 020a** + frontend novo = janela de **duplo consumo** (apply 012 legado); política **020a+020b no mesmo ciclo** antes do FE (B3.2 R2) |
| Gates / GO humano | **Não concedido** (B3.3); C1.3 documentou bloqueio operacional histórico — C3 planeja prod **com pré-requisitos**, não substitui GO |
| **Classificação C3** | **BLOQUEADA POR PENDÊNCIAS** |

**Interpretação:** O repositório **suporta o planejamento** detalhado de implantação em produção. **Não** há prontidão operacional para executar apply **agora** sem: backup verificado, inventário SQL read-only em produção, deduplicação pré-020a, decisão sobre `check_coupon_payment_access`, confirmação de 010–019 (ou equivalente Hosted), janela 020a+020b+FE, smoke pós-021 (B2B/recargas) e **autorização humana explícita**.

**Esta classificação não autoriza implantação.**

---

## 2. Inventário das migrations (001–021)

Arquivos em `supabase/migrations/` (24 SQL). Numeração legada `001–009` (planos/billing inicial) + pacote Fase 1 `010–019` + cupons `020a/020b/021`.

| # | Arquivo | Função resumida | Cupom / billing crítico |
|---|---------|-----------------|-------------------------|
| 001 | `001_create_billing_system.sql` | Planos, subscriptions, usage, spending | Base billing legada |
| 002 | `002_fix_plans_table_structure.sql` | Estrutura `plans` | — |
| 003 | `003_novo_modelo_planos_academia.sql` | Modelo academia | — |
| 004 | `004_adicionar_planos_manuais_sem_ia.sql` | Planos manuais | — |
| 005 | `005_adicionar_campo_teste_sem_ia.sql` | Campo teste sem IA | — |
| 006 | `006_corrigir_rls_insert_users.sql` | RLS insert users | Auth |
| 007 | `007_criar_trigger_perfil_automatico.sql` | Trigger perfil | Auth |
| 008 | `008_trigger_perfil_simples.sql` | Trigger perfil simples | Auth |
| 009 | `009_criar_tabela_preconfigured_workouts.sql` | Treinos pré-config | — |
| 0b | `009b_b2b_codes_baseline.sql` | Tabela `b2b_codes` se ausente | Pré-010 |
| 010 | `010_billing_security_phase1.sql` | RLS assinaturas, trigger base, trial/cancel | Fundação billing |
| 011 | `011_phase1_gap_closure.sql` | Master/B2B/recarga RPCs | B2B, recargas |
| 012 | `012_audit_remediation.sql` | Trigger ampliado, **`validate_and_apply_coupon` legado**, recarga atômica | **Apply cupom atual típico** |
| 12b | `012b_academy_tables_baseline.sql` | Baseline academia | Academia |
| 013 | `013_academy_activation_security.sql` | RPC ativação academia | Academia |
| 014 | `014_academy_activation_code_protection.sql` | Proteção activation_code | Academia |
| 015 | `015_academy_links_select_privilege_hardening.sql` | REVOKE SELECT links | Academia |
| 016 | `016_usage_consumption_security.sql` | Consumo IA voz/texto | Uso |
| 017 | `017_platform_authorization_foundation.sql` | Platform admin | Admin |
| 018 | `018_user_insert_privilege_hardening.sql` | INSERT users trusted | Auth |
| 019 | `019_insert_trusted_kinds_restriction.sql` | **`protect_users_billing_columns`** + kind `coupon_apply` | **Obrigatório para apply 020b** |
| 20a | `020a_coupon_preview_additive.sql` | Preview + shim `check_coupon_payment_access` | Cupom aditivo |
| 20b | `020b_coupon_apply_transactional_consolidation.sql` | Apply transacional, drop triggers contador | Cupom consolidação |
| 21 | `021_coupon_rls_and_privilege_hardening.sql` | RLS tabelas cupom + grants RPCs | Hardening |

**Fora de `migrations/` mas relevante:** `supabase/migration_criar_sistema_cupons_cakto.sql` — baseline histórica cupons/Cakto, triggers `increment/decrement`, RPC Cakto rica em campos.

**Ordem autoritativa billing + cupom:** `docs/MIGRATIONS_BILLING_ORDER.md` (009b/012b condicionais; 020a → 020b → 021; FE após 020b para apply — **B3.2 prevalece** sobre passos conflitantes em B3 §I).

---

## 3. Dependências (cronológicas e lógicas)

### 3.1 Pré-requisitos de schema (produção)

| Migration | Depende de |
|-----------|------------|
| **020a** | `public.coupons`, `public.user_coupon_links` (senão `RAISE`); opcionalmente apply/triggers legados ainda ativos |
| **020b** | **020a**; `unique_user_coupon_link`; trigger **019** em `users`; frontend que chama `validate_and_apply_coupon` |
| **021** | **020a + 020b**; RPCs de 011/012 existentes (blocos `IF EXISTS`); cliente **sem** acesso direto às tabelas |

### 3.2 Objetos criados / alterados / removidos (cupom)

| Migration | Criar / alterar | Remover |
|-----------|-----------------|---------|
| **020a** | `preview_coupon_code`, `check_coupon_payment_access` (shim); constraint `unique_user_coupon_link` | — |
| **020b** | Nova `validate_and_apply_coupon`; linhas em `user_coupon_links`; updates em `coupons`, `users` | Triggers/funções `increment_coupon_usage`, `decrement_coupon_usage` |
| **021** | RLS ON; REVOKE tabelas; reforço EXECUTE (cupom + 5 RPCs billing condicionais) | Grants amplos anteriores em tabelas |

### 3.3 SECURITY DEFINER e `search_path`

| Função | Migration | `search_path` |
|--------|-----------|---------------|
| `preview_coupon_code` | 020a | `pg_catalog, public` |
| `check_coupon_payment_access` | 020a | `pg_catalog, public` |
| `validate_and_apply_coupon` | 020b (substitui 012) | `pg_catalog, public` |
| Legado `validate_and_apply_coupon` | 012 | `public` apenas |

**021:** não cria funções; altera privilégios e RLS. RPCs billing mantêm padrão legado `search_path = public` onde definidas em 011/012.

### 3.4 Auth e roles

| Item | Detalhe |
|------|---------|
| `auth.uid()` | **020b** only — caller deve ser `authenticated` |
| `preview_coupon_code` | `anon`, `authenticated` |
| `validate_and_apply_coupon` | **somente** `authenticated` (revoga `anon`, `service_role`) |
| **021** | REVOKE SELECT/INSERT/… em tabelas para `anon`/`authenticated`; DEFINER do owner executa mutações |

### 3.5 Idempotência e concorrência

| Mecanismo | Onde |
|-----------|------|
| `unique_user_coupon_link` | 020a |
| `ON CONFLICT ON CONSTRAINT unique_user_coupon_link DO NOTHING` | 020b |
| `SELECT … FOR UPDATE` em `coupons` | 020b |
| Contador `current_uses` | Só na RPC 020b após insert de vínculo novo |
| Teste concorrência `LASTSLOT` | `coupon_023b3_concurrent_last_slot.ps1` (PG local) |

### 3.6 Compatibilidade PostgreSQL / Supabase

- Sintaxe `RAISE EXCEPTION USING ERRCODE` ajustada para PG 18 (020b).
- Funções usam API `auth` schema — **Supabase Hosted e Local**; harness simula com `request.jwt.claim.sub`.
- **021** sem FORCE RLS — owner/BYPASSRLS diferente de política máxima.

---

## 4. Estado local × remoto

### 4.1 Legenda

| Estado | Significado nesta auditoria |
|--------|----------------------------|
| **LOCAL CONHECIDO** | Arquivo no repo e/ou teste local documentado |
| **REMOTO COM EVIDÊNCIA** | Documentação no repo afirma apply ou estado observado no Dashboard (com fonte) |
| **REMOTO DESCONHECIDO** | Produção não consultada; sem prova de versão aplicada |

### 4.2 Tabela por migration / pacote

| Item | LOCAL CONHECIDO | REMOTO COM EVIDÊNCIA | REMOTO DESCONHECIDO |
|------|-----------------|----------------------|---------------------|
| `001–009` | Arquivos presentes | **Nenhuma** evidência forte no repo | **Produção** — schema evoluiu por SQL manual + Hosted |
| `009b`, `012b` | Arquivos presentes | Comentários “rodar se 42P01/P0001” | Se já aplicados em prod |
| `010–012` | Arquivos; `012` contém apply legado | `MIGRATIONS_BILLING_ORDER.md`: **“Não há evidência no repositório de que 010/011/012 já foram aplicadas no Supabase Hosted”** | Estado real em `dbug…` |
| `013–019` | Arquivos | Nenhuma evidência de apply em prod no repo | **Produção** |
| `020a`, `020b`, `021` | Arquivos; harness B3 **PASSOU** local | B3 relatório: **“não aplicado no Hosted”** (intenção da fase B3) | Se alguém aplicou fora do repo |
| Baseline `migration_criar_sistema_cupons_cakto.sql` | Arquivo em `supabase/` | Docs indicam uso histórico Hosted | Versão exata em prod |
| Função `preview_coupon_code` | Definida em 020a local | — | **Existência em prod** (FE novo chama RPC) |
| Triggers increment/decrement | Documentados legado | — | **Presentes em prod?** (crítico pré-020b) |

**Afirmação proibida sem evidência:** “020a/020b/021 já estão aplicadas em produção” — **não** documentado.

**Observação:** O frontend atual **chama** `preview_coupon_code`. Se produção ainda não tiver 020a, **preview falha** em runtime — isso seria **REMOTO COM EVIDÊNCIA** apenas após erro de API ou consulta futura; **não verificado em C3**.

---

## 5. Impacto funcional

### 5.1 Fluxos de cupom

| Fluxo | Componentes | RPC / dados |
|-------|-------------|-------------|
| Validar código (pré-cadastro) | `couponService.validateCoupon`, `supabaseService` (wrapper), `LoginPage`, `authFlowService` (registro) | `preview_coupon_code` |
| Aplicar cupom pós-auth | `couponService.applyCouponToUser`, `authFlowService.registerWithInvite` | `validate_and_apply_coupon` |
| Shim legado pagamento | **Sem** chamada TS; possível consumidor **externo** / SQL / integração Cakto antiga | `check_coupon_payment_access` (020a substitui semântica) |
| Contadores | DB triggers legados **até 020b**; depois só RPC | `current_uses`, `user_coupon_links` |

### 5.2 Cadastro, login, planos

- `LoginPage` — validação cupom + signup; integração B2B via `inviteService` paralela.
- `authFlowService` — fluxo unificado convite: preview cupom; se inválido, tentativa B2B/activation; apply após sessão.
- `plan_divergence` — retornado em reaplicação (020b); UI **só loga warning** (sem correção automática).

### 5.3 Cakto / Stripe / recargas / B2B

| Área | Relação com 020–021 |
|------|---------------------|
| **Cakto** | Edge `cakto-webhook` — **sem** RPC cupom no grep; risco em **`check_coupon_payment_access`** se automação externa usar RPC antiga com campos Cakto |
| **Stripe** | Edge `stripe-webhook`, checkout — billing separado; **021** reforça grants `apply_paid_recharge` / `service_role` |
| **Recargas** | `processar_recarga_paga`, `apply_paid_recharge` — smoke obrigatório pós-021 |
| **B2B** | `activate_b2b_code`, `redeem_master_code`, `b2b_codes` — não alterados logicamente em 020; **grants** em 021 |
| **Billing columns** | Trigger **019** — apply cupom 020b usa `coupon_apply` trusted |

### 5.4 Edge Functions

Nenhuma Edge Function no repo referencia `preview_coupon_code` / `validate_and_apply_coupon` / `check_coupon_payment_access` (inspeção estática C3).

### 5.5 IndexedDB / legado UI

- `promotionService` — promoções locais; **não** é RPC cupom Supabase.
- `InviteCodeEntry` / `LoginOrRegister` — rotas legado; fluxo principal concentrado em `LoginPage`.

---

## 6. Matriz de riscos (produção)

| ID | Risco | Sev. | Mitigação planejada |
|----|-------|------|---------------------|
| R1 | Duplicatas em `user_coupon_links` bloqueiam 020a (UNIQUE) | **ALTO** | Consultas B3.2 §2.1 **antes** apply |
| R2 | `current_uses` ≠ contagem vínculos / triggers legados ativos | **ALTO** | Reconciliação §2.3 B3.2; 020b drop triggers |
| R3 | Janela **020a + FE novo sem 020b** → duplo consumo apply 012 | **CRÍTICO** | **020a+020b mesmo ciclo**; FE só após smoke 020b |
| R4 | Consumidor externo `check_coupon_payment_access` quebra (campos Cakto) | **ALTO** | Logs API 30–90d; decisão Produto antes 020a |
| R5 | Reaplicação cupom / idempotência | **MÉDIO** | Coberto 020b; validar em prod com JWT |
| R6 | `plan_divergence` sem política de suporte | **MÉDIO** | Query B3.2 §5; SLA manual |
| R7 | Concorrência último slot | **ALTO** | Teste concorrência; 020b `FOR UPDATE` |
| R8 | **021** REVOKE tabelas — cliente legado com SELECT direto | **CRÍTICO** | Grep confirma **zero** `from('coupons')` no TS; validar outros clientes |
| R9 | **021** impacto recargas/B2B (grants condicionais) | **MÉDIO** | Smoke RPCs privilegiadas pós-021 |
| R10 | 010–019 ausentes ou parciais em prod | **CRÍTICO** | Inventário SQL pré-voo; não aplicar 020 sem 019 mínimo |
| R11 | Rollback parcial após 020b (vínculos + planos aplicados) | **ALTO** | Backup **com teste de restore**; preferir restore a rollback manual |
| R12 | `preview_coupon_code` inexistente em prod com FE novo deployado | **ALTO** | Ordenar apply 020a antes de FE ou feature-flag |

---

## 7. Pendências (bloqueios à execução)

| # | Pendência | Responsável |
|---|-----------|-------------|
| P1 | Backup produção + teste de recuperação | Ops / DBA |
| P2 | Inventário read-only produção: migrations 010–019, triggers cupom, duplicatas, contadores | DBA |
| P3 | Logs `check_coupon_payment_access` + decisão Cakto/campos legados | Produto + Ops |
| P4 | GO humano explícito (Release) — fora do escopo C3 | Produto / Ops / DBA |
| P5 | Janela manutenção + comunicação usuários | Ops |
| P6 | Política `plan_divergence` e suporte | Produto |
| P7 | Plano FE: build atual no ar **até** smoke 020b ou freeze signup cupom | Release |
| P8 | Confirmação `protect_users_billing_columns` inclui `coupon_apply` (019) em prod | DBA |

---

## 8. Plano de implantação proposto (não executar em C3)

**Destino:** `dbugchiwqwnrnnnsszel` (produção). **Pré-condição:** P1–P8 resolvidas + GO assinado.

### 8.1 Pré-requisitos

1. Inventário SQL read-only completo (seção 8.3).
2. Baselines 009b/012b aplicadas **somente se** erros conhecidos (42P01/P0001) — **com evidência**.
3. Cadeia **010→019** confirmada equivalente ao repo (funções, trigger billing).
4. Tabelas `coupons`, `user_coupon_links` existentes.
5. Equipe de prontidão (rollback, FE, webhooks Cakto).

### 8.2 Backup e recuperação

- Snapshot lógico ou PITR Supabase **imediatamente antes** da janela.
- Teste de restore em projeto **isolado** (quando houver cota) ou validação de backup documentada.
- RTO/RPO definidos por Ops.

### 8.3 Consultas SQL de diagnóstico prévio (read-only)

Reutilizar `FASE_023_B3_2_STAGING_OPERACIONAL.md` §2 (duplicatas, órfãos, contadores §2.3), §5 (`plan_divergence`), §3.3 (consumidores funções em `pg_stat_user_functions` se disponível).

**Adicional produção:**

```sql
-- Existência funções cupom (não prova versão)
SELECT proname, pg_get_function_identity_arguments(p.oid)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage'
  );

-- Triggers em user_coupon_links
SELECT tgname FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
WHERE c.relname = 'user_coupon_links' AND NOT t.tgisinternal;
```

### 8.4 Ordem de aplicação (produção)

| Passo | Ação | Paralelo FE |
|-------|------|-------------|
| 0 | Freeze comunicado; backup verificado | Manter FE **atual** ou bloquear apply cupom |
| 1 | Corrigir dados (se duplicatas) — **com GO** | — |
| 2 | `020a_coupon_preview_additive.sql` | Ainda **não** publicar FE que depende de apply novo |
| 3 | Smoke preview + `check_coupon_payment_access` | — |
| 4 | `020b_coupon_apply_transactional_consolidation.sql` | — |
| 5 | Smoke apply / reapply / contador / concorrência (JWT real) | — |
| 6 | **GO** publicar artefato frontend (preview + apply RPC) | Deploy FE |
| 7 | Smoke E2E cadastro com cupom | Monitorar |
| 8 | `021_coupon_rls_and_privilege_hardening.sql` | — |
| 9 | Smoke B2B, recarga, master; privilégios tabela | Monitorar 24–48h |

**Proibido por política:** passos 2→6 com FE novo que chama `applyCouponToUser` **sem** passo 4 concluído.

### 8.5 Verificações pós cada migration

| Após | Verificação |
|------|-------------|
| 020a | `preview_coupon_code`; constraint UNIQUE; shim sem PII |
| 020b | 1 vínculo; `already_applied`; `current_uses`; triggers removidos |
| 021 | `has_table_privilege(authenticated, …)` false; RPCs B2B/recarga OK |

### 8.6 Testes funcionais

- Cadastro com cupom válido / inválido / esgotado.
- Reabrir cadastro com mesmo cupom (idempotência).
- Fluxo B2B com cupom inválido (fallback activation).
- Recarga e master code (não regressão).
- Edge Cakto webhook (amostra evento sandbox se existir).

### 8.7 Critérios STOP

- Falha smoke qualquer etapa §8.5.
- Duplicatas não resolvidas pré-020a.
- Consumidor `check_coupon` ativo sem aceite de quebra.
- B2B/recarga falha pós-021.
- Erros de API cupom > limiar acordado pós-deploy FE.

### 8.8 Contingência

1. **Preferencial:** restore backup pré-janela.
2. **Parcial 020a:** redeploy funções legadas documentadas (se backup de definições salvo).
3. **Parcial 020b:** **não** recriar triggers sem reconciliação — risco contagem dupla (B3.3 §4.2).
4. **FE:** reverter para build anterior; desligar flag cupom.

### 8.9 Limitações de rollback

| Após | Reversível? |
|------|-------------|
| 020a | Funções sim; constraint permanece se criada |
| 020b | **Parcial/irreversível** — vínculos, usos consumidos, planos alterados |
| 021 | Grants/RLS manualmente; dados já migrados não revertem sozinhos |

---

## 9. Decisões dependentes de autorização humana

| Decisão | Opções |
|---------|--------|
| Aceitar perda de campos Cakto em `check_coupon_payment_access` | Aceitar / RPC paralela / adiar 020a |
| Implantação direta em prod vs. ambiente isolado futuro | C3 segue diretriz **prod**; Ops confirma janela |
| Política `plan_divergence` | Manual / corrigir RPC / bloquear reaplicação |
| FORCE RLS futuro | Fora 021; revisão segurança |
| Publicar FE antes de 020b | **Negado** por política R2 salvo exceção escrita |
| GO de execução SQL em `dbugchiwqwnrnnnsszel` | Release + DBA + Produto |

---

## 10. Tensão documental (C1.3 × C3)

- **C1.3** registrou produção **não** como staging e bloqueou apply até staging distinto.
- **C3** orienta **planejamento de implantação em produção** sem criar staging — coerente se interpretado como: **único ambiente disponível** exige **prontidão máxima** (backup, read-only prévio, GO), não “apply sem diagnóstico”.
- **C3 não revoga** a necessidade de evidência remota e GO; **não autoriza** apply nesta fase.

---

## 11. Diferença de modos de teste

| Modo | O que valida |
|------|----------------|
| Harness PG (`coupon_023b3_*`) | SQL, transações, concorrência, `auth.uid()` **simulado** |
| Produção pós-apply | JWT real, PostgREST, RLS efetiva, dados reais |
| Documentação local | Lógica e ordem; **não** substitui §8.3 em prod |

---

## 12. Classificação final (C3)

### **BLOQUEADA POR PENDÊNCIAS**

**Motivo:** Estado remoto das migrations e dados cupom **desconhecido**; consumidores externos **não fechados**; gates operacionais e GO **ausentes**; risco **CRÍTICO** na janela FE×DB.

**Artefato local:** **APTO** a fundamentar o plano §8 quando pendências forem resolvidas (equivalente a “aprovado para planejamento”, **sem** autorização de execução).

---

## Apêndice A — Arquivos consultados

| Arquivo |
|---------|
| `docs/MIGRATIONS_BILLING_ORDER.md` |
| `docs/FASE_023_B3_RELATORIO.md` |
| `docs/FASE_023_B3_2_STAGING_OPERACIONAL.md` |
| `docs/FASE_023_B3_3_GATE_APROVACAO_STAGING.md` |
| `docs/FASE_023_C1_3_BLOQUEIO_PRODUCAO.md` |
| `docs/FASE_023_C1_PRONTIDAO_STAGING.md` |
| `docs/FASE_023_C2_0_AUDITORIA_AMBIENTE_LOCAL.md` |
| `docs/FASE_023_STAGING_IDENTIFICATION.md` |
| `supabase/migrations/001`–`021` (inspeção; 020a/b/021 integral) |
| `supabase/migrations/012_audit_remediation.sql` (trecho apply legado) |
| `supabase/migrations/019_insert_trusted_kinds_restriction.sql` (trecho) |
| `supabase/migration_criar_sistema_cupons_cakto.sql` (referência) |
| `services/couponService.ts` |
| `services/supabaseService.ts` (trechos auth/cupom) |
| `services/__tests__/couponArchitecture.test.ts` |
| `pages/LoginPage.tsx` (trecho imports/fluxo) |
| `supabase/tests/coupon_023b3_integration.sql` (referência) |

## Apêndice B — Arquivos criados

| Arquivo |
|---------|
| `docs/FASE_023_C3_AUDITORIA_PRONTIDAO_PRODUCAO.md` |

## Apêndice C — Comandos executados

**Nenhum comando de shell** nesta fase C3. Inspeção via leitura de arquivos e busca estática no repositório (equivalente a `rg` / glob). **Não** foi usado `supabase`, `psql`, `git`, Docker ou conexão de rede ao Hosted.