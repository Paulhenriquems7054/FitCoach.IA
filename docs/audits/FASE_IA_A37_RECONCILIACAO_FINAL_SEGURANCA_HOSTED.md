# FASE IA-A.3.7 — Reconciliação final de segurança Hosted × repositório

**Data:** 2025-12-09 (UTC-3)  
**Project Ref:** `dbugchiwqwnrnnnsszel` (produção única)  
**Modo:** READ-ONLY — consolidação IA-A.3.4, A.3.5, A.3.6, A.2.1, A.2.5, A.2.9  
**Artefatos desta fase:** este relatório + `docs/sql/FASE_IA_A37_CONSULTAS_COMPLEMENTARES_READONLY.sql`

**Arquivo solicitado inexistente:** `FASE_IA_A25_AUDITORIA_INDEPENDENTE_BYOK.md` → equivalente: `FASE_IA_A25_AUDITORIA_SEGURANCA_READONLY.md`.

---

## 1. Resumo executivo

| Dimensão | Situação |
|----------|----------|
| **Segurança geral Hosted** | **Inadequada** para implantar BYOK e **exige hardening** antes de qualquer janela de apply |
| **BYOK (030–052)** | **Ausente e confirmado** no Postgres (H4/H6); Edges/secret **não verificados** no Dashboard |
| **Exposição API** | **Comprovada ou altamente provável** em `companies_summary` e `create_auth_user`; **9 tabelas** sem RLS com **privilégios amplos** anon/authenticated (A2/A3/A4, consolidado na presente fase) |
| **Divergência repo** | Pacote **021** (cupons), **016/025** (consumo), **030–052** (IA) **à frente** do Hosted |

**Ação emergencial antes de BYOK:** corrigir **P0** (`companies_summary`, `create_auth_user`) — não executar nesta fase.

**Veredito:** **BLOQUEADO** para implantação BYOK; **APROVADO COM RESSALVAS** para autorizar **planejamento** das Etapas A–D abaixo com GO explícito por etapa.

---

## 2. Fontes de evidência

| Tipo | Referência |
|------|------------|
| Hosted SQL | H0–H19 (A34), frentes A/B/C (A35), A2/A3/A4/B1/B2/C1/C3 (fornecidos/consolidados A3.7) |
| Hosted narrativo | A36 (`companies_summary`, `create_auth_user`) |
| Histórico | A21 (030/031 ausentes em 2025-12-07) |
| Repositório | Migrations 017, 021, 030–052, 036; Edges; `companyService`, `aiMetricsService`, scripts SQL manuais |
| Não usado | `supabase_migrations.schema_migrations` |

---

## 3. Reconciliação — nove tabelas sem RLS

**Evidência Hosted consolidada:**

| Fonte | Achado |
|-------|--------|
| **H2/H3** (A34/A35) | RLS **desabilitado** nas 9 tabelas |
| **A3** (A35) | **0 policies** nas 9 (esperado com RLS off) |
| **A2/A4** (fornecidos IA-A.3.7) | Privilégios **amplos** para `anon` e `authenticated` (incl. SELECT/INSERT/UPDATE/DELETE/TRUNCATE típicos de schema Supabase legado — padrão análogo documentado em B-05 `invites`, FASE 024.10) |

**Nota:** exposição REST = **anon key** + **JWT** podem operar conforme GRANT, independente do frontend.

### 3.1 Tabela a tabela

| Tabela | Hosted | Repo esperado | Uso real (repo) | Dados sensíveis | Risco API | Correção recomendada |
|--------|--------|---------------|-----------------|-----------------|-----------|----------------------|
| **academies** | RLS off; grants amplos | Legado; sem 021 | `AdminDashboardPage` (dev: SELECT todas); `aiMetricsService` SELECT id/name | Cadastro academia | Leitura/amostração global | REVOKE cliente; RPC filtrada por papel; ou RLS por tenant |
| **ai_monthly_usage** | RLS off; grants amplos | Legado SQL | **Sem** `.from` TS | Agregado IA | Escrita/leitura global | REVOKE; descontinuar ou mover para RPC/service_role |
| **ai_usage** | RLS off; grants amplos | Legado | `aiMetricsService` INSERT + SELECT por `user_id` | Uso IA por usuário | **Cross-tenant** INSERT/SELECT | RLS `user_id = auth.uid()` ou só service_role |
| **ai_usage_logs** | RLS off; grants amplos | `migration_ai_usage_logs.sql` | **Sem** TS | Logs | Exfiltração | REVOKE; ingest só Edge |
| **cakto_webhooks** | RLS off; grants amplos | 010 índice idempotência | Edge `cakto-webhook` INSERT (service_role) | Pagamentos | Leitura/insert indevidos | REVOKE anon/auth; só service_role |
| **coupons** | RLS off; grants amplos | **021**: RLS on + REVOKE, sem policy | Cupom **removido** do login (testes) | Comercial | Vazamento códigos | Aplicar **021** ou equivalente |
| **students** | RLS off; grants amplos | Legado | **Sem** `.from('students')`; alunos via `users` | PII | Tabela órfã exposta | REVOKE; arquivar/migrar |
| **subscriptions** | RLS off; grants amplos | 010 restringe UPDATE cliente | `aiAccessService`, `billingTrackerService`, hooks SELECT | Comercial IA legado | Leitura alheia | RLS owner; migrar para `user_subscriptions` |
| **user_coupon_links** | RLS off; grants amplos | **021**: RLS on + REVOKE | RPC apply (se existir) | Vínculo cupom-user | Manipulação vínculos | Aplicar **021** |

**Critério de severidade:** grants amplos + RLS off + dados sensíveis = **P1**; com uso cliente comprovado (`ai_usage`, `subscriptions`, `academies`) = **P0** para exploração por `authenticated`.

---

## 4. `companies_summary`

### 4.1 Hosted (evidências)

- Colunas: `master_code`, email, plano, licenças, status, `payment_status`, `monthly_amount`, datas, owner username/nome.
- Owner view: `postgres`; `view_options = null` (sem `security_invoker`).
- SELECT: `anon`, `authenticated`, `service_role`.

### 4.2 Repositório

- Definição: `supabase/migration_criar_companies_licenses_SIMPLIFICADA.sql` (SELECT em `companies` + subqueries `users`).
- Consumo: `getAllCompanies()` → `.select('*')` mapeia **`masterCode`** — **sem importadores** ativos no app.
- Fluxo produção UI: **`listCompaniesForPlatformSuperAdmin`** → RPC **036** (`AdminDashboardPage`, `PlatformProvisionCompanyPage`).

### 4.3 RLS e view tradicional

View **sem** `security_invoker` + owner **superuser**: consulta subjacente tende a executar com privilégios do owner → **bypass de RLS** em `companies`/`users` **provável**.

### 4.4 Exposição vs exploração

| Conceito | Avaliação |
|----------|-----------|
| **Exposição potencial** | **Comprovada**: GRANT SELECT anon/auth + colunas sensíveis na definição |
| **Exploração efetiva** | **Alta probabilidade** via PostgREST com anon key (não depende de UI); **não** demonstrada com log de requisição nesta fase = não classificar como incidente consumado |

### 4.5 Correção recomendada (sem executar)

1. REVOKE SELECT anon/authenticated na view.  
2. Recriar com `security_invoker = true` + RLS forte em `companies`.  
3. Remover `master_code` da projeção pública; manter segredos só em RPC **036** / service_role.  
**Impacto:** nenhum no fluxo RPC atual; quebra `getAllCompanies()` legado.

---

## 5. `create_auth_user`

### 5.1 Hosted (evidências A36 / B1)

- SECURITY DEFINER; owner `postgres`; `search_path` NULL.  
- EXECUTE: PUBLIC, anon, authenticated.  
- INSERT `auth.users`; e-mail auto-confirmado; sem `auth.uid()` no corpo reportado.

### 5.2 Repositório

- Definição: `supabase/create_default_users_complete.sql` (script manual, **não** migration numerada).  
- **Zero** `.rpc('create_auth_user')` em TS/Edge.  
- Uso legítimo: **seed SQL** operacional pontual (desabilitando triggers billing nos mesmos scripts).

### 5.3 Risco

| Item | Classificação |
|------|----------------|
| Chamada PostgREST por anon | **P0** — criação de contas arbitrárias |
| Dependência app | **Nenhuma** |
| Validação outra camada | **Não** no SQL da função |

### 5.4 Opções de correção (impacto)

| Opção | Impacto |
|-------|---------|
| REVOKE EXECUTE de PUBLIC/anon/auth | **Nulo** no app; scripts manuais usam role postgres no Editor |
| DROP FUNCTION | Idem; documentar seed via Auth Admin API |
| Substituir por Edge com service_role + secret interno | Manutenção futura |

---

## 6. Funções SECURITY DEFINER (B1/B2 consolidado + repo)

**B3/C4:** preparadas em `FASE_IA_A37_CONSULTAS_COMPLEMENTARES_READONLY.sql` se diff byte-a-byte pendente.

| Função | Migration local | Repo grants (esperado) | Hosted (evidência) | Risco | Recomendação |
|--------|-----------------|------------------------|--------------------|-------|--------------|
| `current_user_has_platform_role` | **017** | REVOKE PUBLIC; GRANT authenticated; `auth.uid()` | Existência provável; **confirmar def** A37-01 | **P3** | Manter se igual 017 |
| `get_platform_authorization_context` | **017** / **025** | authenticated | Presente em histórico projeto | **P2** | Fix `search_path` se `public` only |
| `create_auth_user` | Script manual | Não deveria existir em prod | EXECUTE amplo | **P0** | REVOKE/DROP |
| `grant_*_service` / `revoke_*_service` | **017** | **service_role** only | Verificar B2 | **P0** se EXECUTE auth | REVOKE cliente |
| `provision_company_*` / `update_company_*` | **026–037** | Super Admin gate | Parcial (H17 redeem/list) | **P1** | Confirmar gates + grants |
| `redeem_company_join_code` | **022–023** | authenticated, não anon | Provável | **P2** | Manter com rate limit |
| `redeem_master_code` | várias | authenticated | **Presente** H17 | **P2** | OK se corpo endurecido |
| `update_own_profile` | **017** | authenticated; allowlist JSONB | Confirmar A37-02 | **P2** | Auditar JSONB permissions |
| `validate_and_apply_coupon` | **020b/021** | Restrito | **NÃO VERIFICADO** | **P2** | Alinhar 021 |

---

## 7. Triggers e view (C1/C3)

**Evidência:** C1 fornecido (lista de triggers); C3 — definição `companies_summary`.

**Avaliar (não alterar sem corpo completo — A37-07/08):**

| Trigger / função | Foco |
|------------------|------|
| `set_gym_id_from_user` / `sync_gym_id_from_user` | Cross-tenant `gym_id` |
| `protect_users_billing_columns` | Campos billing; GUC `redeem_join`, `coupon_apply` — **divergência histórica** `academias_id` (024.9.x) |
| `updated_at` | Baixo risco |
| Triggers cupom increment/decrement | Legado se **020b** removeu; risco duplicidade contador |

**Recomendação:** comparar `pg_get_functiondef(protect_users_billing_columns)` Hosted vs **032/046** local antes de Etapa C.

---

## 8. BYOK — estado real

| Componente | Classificação |
|------------|---------------|
| Tabelas 030/031/050 | **AUSENTE E CONFIRMADO** (H4) |
| RPCs consent/rate/BYOK | **AUSENTE E CONFIRMADO** (H6) |
| `platform_admin_roles` | **EXISTENTE E CONFIRMADO** (H15) |
| Edge `ai-proxy` | **NÃO VERIFICADO** |
| Edge `ai-byok-credential` | **NÃO VERIFICADO** |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | **NÃO VERIFICADO** |
| Código local A29 | **DIVERGENTE DO HOSTED** (Edges/gates não refletidos no DB) |

**Implantável em produção com evidências atuais?** **NÃO** — exige apply **030→031→050→051→052**, secret, deploy Edges, **após** Etapa A–B P0.

---

## 9. Matriz consolidada de riscos

| ID | Componente | Evidência Hosted | Evidência local | Risco | Sev. | Correção proposta | Dependências |
|----|------------|------------------|-----------------|-------|------|-------------------|--------------|
| R37-01 | `companies_summary` | SELECT anon/auth + master_code | View legado; RPC 036 substitui UI | Exposição comercial | **P0** | REVOKE / security_invoker | Nenhuma no fluxo RPC |
| R37-02 | `create_auth_user` | EXECUTE público | Script manual | Contas arbitrárias | **P0** | REVOKE/DROP | Scripts seed |
| R37-03 | 9 tabelas sem RLS + grants amplos | A2/A3/A4 | 021 não refletida | API data leak | **P1** | REVOKE + RLS/RPC por tabela | App `ai_usage`, `subscriptions` |
| R37-04 | BYOK ausente | H4/H6 | 030–052 presentes | Produto não entregue | **P0** | Janela apply D | 017 OK |
| R37-05 | `consume_b2c_*` ausente | H17 | 016 local | Billing drift | **P1** | Inventário consumo | Limites voz/texto |
| R37-06 | Cupons sem RLS | H2 | 021 | Cupom leak | **P1** | Apply 021 | Preview/apply RPC |
| R37-07 | Edges BYOK | NV Dashboard | A29 código | Gates não ativos | **P1** | Deploy pós-SQL | Secret |
| R37-08 | `protect_users_billing_columns` | C1 parcial | 032/046 | Billing bypass | **P2** | Diff A37-08 | Redeem join |
| R37-09 | `update_own_profile` JSONB | A37-02 pendente | 017 allowlist | Autorização UX | **P2** | Validar staff server-side | — |

---

## 10. Plano de correção futura (não executar)

### Etapa A — Proteção de dados

| Item | Pré-requisitos | Backup | Rollback | Testes |
|------|----------------|--------|----------|--------|
| REVOKE view + 9 tabelas | Inventário A37-05 | Snapshot/PITR | Restore snapshot | PostgREST negado anon |
| RLS/RPC por tabela | Mapa uso §3 | Idem | Script revoke RLS | Contas teste |

**Autorização:** GO DBA + produto.

### Etapa B — Funções privilegiadas

| Item | Risco alteração | Testes |
|------|-----------------|--------|
| `create_auth_user` | Baixo para app | RPC negada |
| Demais DEFINER grants | Médio | Matriz B2 |

### Etapa C — Integridade

| Item | Dependências |
|------|--------------|
| Trigger billing | A37-08 diff |
| gym_id triggers | C1 análise |

### Etapa D — BYOK

| Ordem | Ação |
|-------|------|
| 1 | Backup |
| 2 | **030 → 031 → 050 → 051 → 052** |
| 3 | Secret + Edges |
| 4 | Smoke contas controladas; mock Gemini |

**Rollback D:** restore snapshot; chave AES não reutilizável após rotate.

---

## 11. Veredito final (§12)

1. **Estado geral:** Hosted **defasado** vs repo em IA e hardening; **superfícies P0** em view e `create_auth_user`.  
2. **Graves comprovados:** BYOK ausente; exposição API view (grants + definição); `create_auth_user` EXECUTE amplo.  
3. **Potenciais:** exploração já ocorrida; detalhe linha-a-linha A2 (assumido padrão amplo conforme A3.7).  
4. **Divergências:** 021, 016/025, 030–052; consume RPC; company_monthly_usage.  
5. **BYOK:** **não implantável** agora.  
6. **Prioridades:** Etapa A P0 → B `create_auth_user` → A tabelas → D BYOK.  
7. **Manual pendente:** A37-01/02/08; Dashboard Edges/secret; B3 completo se não arquivado.  
8. **Emergência antes de BYOK:** **Sim** — mitigar **R37-01** e **R37-02** (não esperar BYOK).

---

## 12. Declaração de encerramento

| Afirmação | Sim |
|-----------|-----|
| Nenhuma alteração Hosted | ✓ |
| Nenhum código funcional alterado | ✓ |
| Somente relatório A37 + SQL A37 criados | ✓ |
| Sem valores sensíveis registrados | ✓ |
| Sem commit/push | ✓ |

---

*Fase IA-A.3.7 — base para decisão de quais correções autorizar em fases posteriores com GO por etapa.*