# FASE 043 — Auditoria READ-ONLY de preparação para eliminação promocional (Supabase Hosted)

**Data:** 2026-12-03  
**Pré-requisitos:** FASE 041 (planejamento), FASE 042 (frontend sem promoções)  
**Escopo:** somente leitura e documentação — **nenhuma** implementação, SQL Hosted, migration, deploy, commit ou push nesta fase.

---

## Resumo executivo

O **frontend** deixou de chamar qualquer RPC ou serviço promocional (FASE 042 comprovada). No **Hosted**, evidências anteriores (FASE 040.4/040.6, documentadas na FASE 041) indicam que **tabelas e RPCs de cupom ainda existem**, com **postura de segurança pior que o repo local** (RLS off, escrita ampla, apply legado, triggers ativos). **Não** se presume que `020a`/`020b`/`021`/`022+` foram aplicadas.

A remoção segura exige: (1) fechar lacunas de evidência READ-ONLY no Hosted; (2) congelar acesso promocional **antes** de DROP; (3) remover RPCs/triggers exclusivos; (4) só então retirar `coupon_apply` de `protect_users_billing_columns()`; (5) arquivar dados sem revogar benefícios comerciais ambíguos.

---

## 1. Situação pós-Fase 042

### 1.1 Runtime aplicativo (`*.ts` / `*.tsx`)

| Termo / artefato | Código executável app | Observação |
|------------------|----------------------|------------|
| `couponService` | **Ausente** | Arquivo removido; só citado em `promotionalRemoved.test.ts` e docs |
| `promotionService` | **Ausente** | Idem |
| `promotionalCodeService` | **Ausente** | Idem |
| `preview_coupon_code` | **Ausente** | Nenhum `.rpc()` ou string em TS app |
| `validate_and_apply_coupon` | **Ausente** | Idem |
| `check_coupon_payment_access` | **Ausente** | Idem |
| `increment_coupon_usage` / `decrement_coupon_usage` | **Ausente** | Idem |
| `promotional_codes` | **Ausente** | Nunca houve migration numerada no repo; só docs/`O_QUE_SUPABASE_ARMAZENA.md` |
| `promotion_coupons` | **Ausente** | Era IndexedDB-only; sem referência em `databaseService.ts` |
| `coupon_apply` | **Ausente** no TS | Permanece apenas em **migrations SQL** e trigger Postgres |

**Resíduos não promocionais no app:**

- `pages/LoginPage.tsx`: variável interna `isTrialWithoutCoupon` (trial legítimo, sem RPC).
- `pages/LandingPage.tsx`: comentário FASE 042.
- `services/__tests__/promotionalRemoved.test.ts`: testes de ausência.

**Órfãos / inicializações:** Não há imports quebrados de serviços removidos no bundle de produção (build FASE 042 OK). `components/LoginOrRegister.tsx` não é montado em `App.tsx` (comentário histórico).

### 1.2 Edge Functions

**CONFIRMADO NO REPOSITÓRIO:** nenhuma referência a cupom/RPC promocional em `supabase/functions/*.ts`.  
`cakto-webhook` usa `/#/activation-success` (fluxo **pagamento**, não promoção).

### 1.3 Testes e SQL de suporte local (não-runtime Hosted)

| Local | Papel |
|-------|--------|
| `supabase/tests/coupon_023b3_*.sql` | Integração cupom local |
| `supabase/migrations/020a–021` | Definições alvo pós-hardening |
| `docs/`, `supabase/migration_criar_sistema_cupons_cakto.sql`, `schema.sql` | Histórico / baseline legado |

---

## 2. Inventário local (migrations e scripts)

### 2.1 Origem das tabelas (baseline — **não** numerado como 010–016)

| Fonte | Objetos |
|-------|---------|
| `supabase/schema.sql` | `public.coupons` + índices |
| `supabase/migration_criar_sistema_cupons_cakto.sql` | Colunas Cakto em `coupons`; `user_coupon_links`; `check_coupon_payment_access`; triggers `increment`/`decrement`; funções `increment_coupon_usage` / `decrement_coupon_usage` |
| `supabase/migration_add_plan_voice_chat_controls.sql` | `CREATE TABLE IF NOT EXISTS coupons` (legado) |

**Dependência compartilhada:** `update_updated_at_column()` e triggers `updated_at` em `coupons` / `user_coupon_links` — **não** são exclusivos de promoção (usados por outras tabelas no ecossistema).

### 2.2 Migrations numeradas — cupom

| Ordem doc | Arquivo | Cria / altera | Remove / substitui |
|-----------|---------|---------------|-------------------|
| 11a | `020a_coupon_preview_additive.sql` | `preview_coupon_code`; shim `check_coupon_payment_access` → preview; `unique_user_coupon_link` se ausente | **Não** altera apply 012 nem triggers legados |
| 11b | `020b_coupon_apply_transactional_consolidation.sql` | `validate_and_apply_coupon` transacional + `user_coupon_links` + GUC `coupon_apply` | DROP triggers `trigger_*_coupon_usage`; DROP `increment_coupon_usage` / `decrement_coupon_usage` |
| 12 | `021_coupon_rls_and_privilege_hardening.sql` | RLS ON + REVOKE em `coupons` / `user_coupon_links`; REVOKE/GRANT RPCs cupom + reforço 6 RPCs billing | Nenhuma policy em tabelas cupom (acesso só via RPC owner) |
| 3 | `012_audit_remediation.sql` | `validate_and_apply_coupon` **legado**; introduz `coupon_apply` no trigger | — |
| 6–10 | `016`, `017`, `018`, `019` | Reaplica `protect_users_billing_columns` incluindo `coupon_apply` | — |
| 13 | `022_join_code_shared_adhesion.sql` | `redeem_join`; **versão atual** de `protect_users_billing_columns` (whitelist + `redeem_join`) | Não remove cupom |

**Migrations 022–025:** join code, multi-academia, consumo — **não** removem cupom; compartilham apenas `protect_users_billing_columns` e GUCs.

### 2.3 `promotional_codes`

- **Repo:** descrito em `O_QUE_SUPABASE_ARMAZENA.md` e consumido historicamente por `promotionalCodeService` (removido FASE 042).
- **Migrations numeradas `supabase/migrations/`:** **nenhum** `CREATE TABLE promotional_codes` encontrado.
- **Hosted:** existência **NÃO COMPROVADA** nas evidências citadas (apenas cupons/links).

### 2.4 Sequência de remoção **compatível com Hosted legado** (evidência 041)

Ordem lógica **sem** assumir 020b/021 aplicadas:

1. App em produção sem chamadas promo (FASE 042) — **feito**.
2. Congelamento Hosted: REVOKE escrita + EXECUTE apply/check/preview (preview pode já estar ausente).
3. Export READ-ONLY de `coupons`, `user_coupon_links`, amostra `users.plan_type` (sem DML).
4. DROP triggers `increment`/`decrement` (se existirem).
5. DROP funções `increment_coupon_usage`, `decrement_coupon_usage`, `check_coupon_payment_access`, `preview_coupon_code` (se existir), `validate_and_apply_coupon`.
6. Migration futura: `protect_users_billing_columns` **sem** `coupon_apply` (base 022+).
7. Arquivar ou DROP tabelas após retenção compliance.

Se **020b já estivesse** aplicada (não é o caso comprovado no Hosted): pular passo 4 e validar corpo da apply via `pg_get_functiondef` (presença de `user_coupon_links`).

---

## 3. Inventário Hosted comprovado

Fonte: **FASE 041 §5** e pacotes READ-ONLY proprietário (FASE 040.4/040.6, FASE 023 C4.2) — **não** reexecutados nesta fase.

| Objeto | Estado comprovado | Notas |
|--------|-------------------|--------|
| `public.coupons` | **Existe** | RLS **desligado**; `anon`/`authenticated` com escrita |
| `public.user_coupon_links` | **Existe** | RLS off; escrita cliente; **0 linhas** reportadas |
| `preview_coupon_code` | **Não existe** | Mig. 020a **não** refletida |
| `validate_and_apply_coupon(text, uuid)` | **Existe** | Corpo **legado** (~012): incrementa `current_uses`, UPDATE `users`, sem vínculo/FOR UPDATE |
| `check_coupon_payment_access` | **Existe** | Sem validação Cakto efetiva (legado) |
| `increment_coupon_usage` / `decrement_coupon_usage` | **Existem** | Triggers **ativos** em `user_coupon_links` |
| `unique_user_coupon_link` | **Existe** | |
| Contadores vs links | **Divergência** | Ex.: ~18 `current_uses` agregados vs 0 links (evidência 041) |
| Migrations `020b`, `021` | **Não refletidas** | INFERÊNCIA coerente com preview ausente + triggers ativos |
| `promotional_codes` | **NÃO VERIFICADO** | |
| `protect_users_billing_columns` | **Existe** (hosted) | Corpo exato e lista de kinds no Hosted: **lacuna** (requer consulta) |
| Join code `022+` no Hosted | **Parcialmente documentado** em fases 024 | **Não** presumir apply de `022`–`025` sem evidência por objeto |

**Não utilizado nesta auditoria:** `supabase_migrations.schema_migrations` como verdade de apply.

---

## 4. Lacunas de evidência

| ID | Lacuna | Risco se ignorada |
|----|--------|-------------------|
| L1 | Corpo atual de `protect_users_billing_columns()` no Hosted | Retirar `coupon_apply` sem saber whitelist real |
| L2 | `pg_depend` / FK de `coupons` → outros objetos | DROP quebra dependência oculta |
| L3 | GRANTs atuais (tabela + EXECUTE) por role | Congelamento incompleto |
| L4 | Existência e grants de `promotional_codes` | Objeto órfão ou parallel promo |
| L5 | Apply Hosted: assinatura overloads `validate_and_apply_coupon` | REVOKE/DROP incompleto |
| L6 | Apply de `022`–`025` (join, consumo) | Confundir estado cupom com join |
| L7 | Usuários `monthly`/`active` sem trilha financeira | Remoção acidental de benefício |
| L8 | Produtor de GUC `trial_server` no Hosted | Whitelist sem consumidor ativo |
| L9 | Jobs/cron ou integrações externas chamando RPC cupom | Bypass pós-congelamento |
| L10 | Contagem e amostra anonimizada de linhas `coupons` | Plano de arquivo incompleto |

---

## 5. Consultas SQL READ-ONLY pendentes (administrador)

Executar no SQL Editor; **sem** `CALL` de RPCs de negócio, **sem** DDL/DML. Blocos reutilizam padrões de `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql` e `docs/FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md`.

### 5.1 Existência e RLS

```sql
-- [043-H1]
SELECT c.relname,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('coupons', 'user_coupon_links', 'promotional_codes');
```

### 5.2 Grants tabela e função

```sql
-- [043-H2] — has_table_privilege
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name IN ('coupons', 'user_coupon_links', 'promotional_codes')
ORDER BY table_name, grantee, privilege_type;

-- [043-H3] — funções promo
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_exec,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS sr_exec
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'validate_and_apply_coupon',
    'check_coupon_payment_access',
    'increment_coupon_usage',
    'decrement_coupon_usage'
  )
ORDER BY p.proname, args;
```

### 5.3 Triggers e dependências

```sql
-- [043-H4]
SELECT tgrelid::regclass AS table_name,
       tgname,
       pg_get_triggerdef(t.oid) AS definition
FROM pg_trigger t
WHERE tgrelid IN (
    'public.coupons'::regclass,
    'public.user_coupon_links'::regclass
)
AND NOT t.tgisinternal
ORDER BY 1, 2;

-- [043-H5] — pg_depend (objetos que dependem de coupons)
SELECT dep.deptype,
       c2.relname AS dependent_object,
       p2.proname AS dependent_function
FROM pg_depend dep
JOIN pg_class c ON c.oid = dep.refobjid
LEFT JOIN pg_proc p2 ON p2.oid = dep.objid
LEFT JOIN pg_class c2 ON c2.oid = dep.objid
WHERE c.relname = 'coupons'
  AND c.relnamespace = 'public'::regnamespace
LIMIT 200;
```

### 5.4 Detecção de versão da apply (legado vs 020b)

```sql
-- [043-H6] — flags no corpo (não executa a função)
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       (pg_get_functiondef(p.oid) ILIKE '%user_coupon_links%') AS mentions_links,
       (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS mentions_for_update,
       (pg_get_functiondef(p.oid) ILIKE '%coupon_apply%') AS sets_coupon_apply_guc
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'validate_and_apply_coupon';
```

### 5.5 Trigger comercial compartilhado

```sql
-- [043-H7]
SELECT p.proname,
       (pg_get_functiondef(p.oid) ILIKE '%coupon_apply%') AS lists_coupon_apply,
       (pg_get_functiondef(p.oid) ILIKE '%redeem_join%') AS lists_redeem_join
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';

-- [043-H8] — quem SETA cada trusted kind (corpus public)
SELECT p.proname,
       regexp_matches(pg_get_functiondef(p.oid), 'trusted_billing_mutation'', ''([^'']+)', 'g') AS kinds_set
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND pg_get_functiondef(p.oid) ILIKE '%set_config(''app.trusted_billing_mutation''%'
ORDER BY p.proname;
```

### 5.6 Dados legados (somente contagens / agregados)

```sql
-- [043-H9]
SELECT COUNT(*) AS coupons_total FROM public.coupons;
SELECT COUNT(*) AS links_total FROM public.user_coupon_links;
SELECT code, current_uses, max_uses, is_active, plan_linked
FROM public.coupons
ORDER BY code;
-- Evitar exportar PII: não listar users.id em massa sem necessidade
```

### 5.7 `promotional_codes` (se H1 existir)

```sql
-- [043-H10]
SELECT COUNT(*) FROM public.promotional_codes;
```

---

## 6. `protect_users_billing_columns()` — auditoria local (corpus migrations)

**Definição de referência mais recente no repo:** `022_join_code_shared_adhesion.sql` (seção 10).

### 6.1 GUCs

| GUC | Função |
|-----|--------|
| `app.trusted_billing_mutation` | Whitelist de “kind” para UPDATE billing |
| `app.billing_trusted_uid` | Deve coincidir com `auth.uid()` em mutações confiáveis |

**`service_role`:** bypass total no trigger (`RETURN NEW`).

### 6.2 Valores `trusted_billing_mutation` e consumidores (repo)

| Kind | Quem define `set_config` (migration) | Finalidade |
|------|----------------------------------------|------------|
| `redeem_master` | `redeem_master_code` (011/012/023b) | Master code |
| `redeem_join` | `redeem_company_join_code` (022/023) | **Vínculo academia (join)** |
| `b2b_code` | `activate_b2b_code` (011/012) | B2B |
| `webhook` | RPCs billing + Edge (service_role) | Stripe/Cakto |
| `recharge_apply` | `apply_paid_recharge*`, `processar_recarga_paga` | Recargas |
| **`coupon_apply`** | **`validate_and_apply_coupon` (012/020b)** | **Exclusivo promo** |
| `trial_server` | **Nenhum `set_config` encontrado** no corpus `supabase/migrations` | Whitelist reservada — **lacuna L8** |
| `usage_consume` | `academy_consume_usage`, `consume_b2c_*` (016/025) | Consumo IA |
| `profile_update` | `update_own_profile` (017) | Perfil sem billing |
| `auth_profile_provision` | `handle_new_user` (018) | INSERT perfil |
| `trusted_user_provision` | INSERT provisionado | INSERT perfil |

**Preservar obrigatoriamente (decisão produto + código):** `redeem_master`, `redeem_join`, `b2b_code`, `webhook`, `recharge_apply`, `trial_server` (whitelist), `usage_consume`, `profile_update`, provisionamento INSERT, bypass `service_role`, GUC `billing_trusted_uid`.

### 6.3 `coupon_apply`

- **Único produtor comprovado no repo:** `validate_and_apply_coupon`.
- **Pré-condição para retirar da whitelist:** DROP ou REVOKE irrevogável da RPC + prova H8 sem outros setters no Hosted.
- **Não modificar** a função trigger nesta fase.

---

## 7. Proteção das integrações (separação evidência / inferência)

| Integração | Afetada pela remoção promo? | Evidência |
|------------|----------------------------|-----------|
| Stripe checkout / `stripe-webhook` | **Não** (compartilha só trigger billing) | Sem referência cupom em `supabase/functions` |
| Cakto / `cakto-webhook` | **Não** para cupom; URL `activation-success` permanece | Código Edge |
| `user_subscriptions` / `academy_subscriptions` | **Não** direto | Sem FK cupom→assinatura no inventário local |
| `joinCodeService` / RPC join | **Não** — **manter** | `redeem_join` distinto de `coupon_apply` (022) |
| Master / B2B | **Não** | RPCs separadas; 021 reforça grants sem cupom |
| Trial app (3d, demo IA) | **Não** via cupom | Signup `LoginPage` local + colunas trial |
| Super Admin / `platform_authorization` | **Não** | 017 independente |
| Consumo IA (016/025) | **Não** | `usage_consume` separado |

**Inferência (não comprovada no Hosted):** webhooks usam `service_role` e não chamam `validate_and_apply_coupon` — validar em revisão de código Edge (feito no repo).

**Risco residual:** EXECUTE amplo de `validate_and_apply_coupon` no Hosted permite alterar `users.plan_type` **sem** o app — motivo prioritário para Fase “congelamento” antes do DROP.

---

## 8. Estratégia de preservação de dados (Fase F)

1. **Não** fazer downgrade, revogação de plano nem DELETE em `users` por causa de cupom.
2. **Export READ-ONLY** antes de qualquer DROP: dump `coupons`, `user_coupon_links`; snapshot agregado `plan_type` / `subscription_status` (H9).
3. Tratar `current_uses` inflado (TESTE-*) como **métrica interna**, não como cardinalidade de usuários (evidência 041).
4. Usuários `monthly`/`active` sem origem financeira clara: **manter benefício** até decisão humana (EXIGE DECISÃO).
5. Retenção: modo **arquivo** (tabelas read-only + REVOKE) por janela compliance; DROP só após export + autorização.

---

## 9. Plano de migration futura (não executável nesta fase)

| # | Ação | Objeto | Pré-condições | Dependências | Risco | Rollback | Evidência |
|---|------|--------|---------------|--------------|-------|----------|-----------|
| 1 | Congelamento | `coupons`, `user_coupon_links`, RPCs promo | FASE 042 em produção | Nenhuma no app | Baixo UX | Script GRANT inverso (staging) | H2, H3 |
| 2 | REVOKE permissões | EXECUTE apply/check/preview; CRUD tabelas | #1 | Join/B2B intocados | Médio se script errado | GRANT backup | H2, H3 |
| 3 | DROP RPCs promo | `validate_and_apply_coupon`, `check_*`, `preview_*` | #2; export H9 | `coupon_apply` ainda na whitelist mas sem caller | Baixo | Restore `pg_get_functiondef` backup | H6 |
| 4 | DROP triggers/funções contador | `trigger_*`, `increment_*`, `decrement_*` | #3 | Só `user_coupon_links` | Baixo | Restore defs legado | H4 |
| 5 | Revisar trigger | `protect_users_billing_columns` | #3 comprovado | 022 join kinds preservados | **Alto** se apressado | Restore função anterior | H7, H8 |
| 6 | Retirar `coupon_apply` | whitelist trigger | #5 prova zero setters | Nenhum | Médio | Migração inversa corpo 022 | H8 |
| 7 | Arquivar/DROP tabelas | `user_coupon_links`, `coupons` | Export + decisão | FK `users` (ON DELETE CASCADE no link) | Médio dados | Restore tabelas dump | H5, H9 |
| 8 | Verificação final | `pg_proc`, `pg_policies`, grants | #7 | — | — | — | Re-run H1–H8 |

**Não gerar arquivo `.sql` de migration nesta fase.**

### 9.1 Caminhos Hosted (branching)

| Cenário | Critério H6 | Ordem |
|---------|-------------|-------|
| **A — Legado (comprovado)** | `mentions_links = false` | Congelar → DROP triggers → DROP RPCs → trigger sem `coupon_apply` → arquivo tabelas |
| **B — 020b aplicada** | `mentions_links = true`, triggers ausentes | Congelar → DROP RPCs → trigger sem `coupon_apply` → arquivo tabelas |
| **C — 021 aplicada** | RLS on, sem CRUD cliente | Congelar mais simples; ainda DROP RPCs para superfície |

---

## 10. Plano de rollback

| Etapa implementação futura | Rollback |
|----------------------------|----------|
| Congelamento (#1–2) | Script GRANT restaurando EXECUTE/CRUD documentado em staging |
| DROP RPCs/triggers (#3–4) | Restore de definições (`pg_dump` / migração inversa) |
| Trigger sem `coupon_apply` (#5–6) | Reaplicar corpo `022` ou backup pré-migration |
| DROP tabelas (#7) | Restore lógico do export H9 |

Sempre: backup lógico Hosted **antes** da primeira DDL destrutiva.

---

## 11. Critérios de conclusão (fase implementação Hosted — futura)

1. Consultas H1–H10 executadas e anexadas ao dossiê da próxima fase.
2. Zero EXECUTE para `anon`/`authenticated` em RPCs promo (ou funções inexistentes).
3. Zero CRUD cliente em `coupons` / `user_coupon_links` (ou tabelas removidas após arquivo).
4. Catálogo `pg_proc` sem funções listadas em §5.2 (exceto histórico em outro schema, se houver).
5. `protect_users_billing_columns` sem `coupon_apply` **e** regressão verde: join, B2B, master, webhooks, recargas, consumo, trial app.
6. Nenhum beneficiário `monthly`/`active` alterado sem decisão registrada.
7. App FASE 042 permanece sem referências runtime promo.

---

## 12. Confirmações FASE 043

| Regra | Status |
|-------|--------|
| READ-ONLY | **Sim** — apenas este arquivo novo |
| Modificar arquivos existentes | **Não** |
| Criar migrations | **Não** |
| SQL no Hosted | **Não executado** |
| DDL/DML/GRANT/RLS | **Não** |
| Deploy / commit / push | **Não** |
| Docker / Supabase Local | **Não** |
| Invocar RPCs promo | **Não** |

---

## Encerramento

Auditoria FASE 043 concluída. **Aguardar autorização expressa** para fase de implementação Hosted (congelamento + migrations de remoção), após o administrador executar as consultas §5 e anexar resultados.