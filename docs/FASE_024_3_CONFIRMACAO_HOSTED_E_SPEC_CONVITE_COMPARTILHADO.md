# FASE 024.3 — Confirmação Hosted, auditoria B2B e especificação do convite compartilhado

**Projeto:** FitCoach.IA  
**Project Ref (produção):** `dbugchiwqwnrnnnsszel`  
**Data:** 2026-11-24  
**Pré-requisitos:** [`FASE_024_1_…`](./FASE_024_1_AUDITORIA_ARQUITETURA_ACESSO_CONVITES.md), [`FASE_024_2_…`](./FASE_024_2_DEFINICAO_FONTE_UNICA_B2B_E_CONVITE_COMPARTILHADO.md)  
**Implementação:** **NÃO AUTORIZADA** — migrations 020a/020b/021 **não aplicar**

---

## 1. Resumo executivo

| Item | Status |
|------|--------|
| **Classificação da fase** | **PARCIAL — REPOSITÓRIO AUDITADO, HOSTED NÃO CONFIRMADO PELO AGENTE** |
| **Conexão direta ao Hosted pelo agente** | **Não** (sem credenciais; sem execução SQL remota) |
| **Evidência Hosted parcial** | **HOSTED** — resultados manuais Fase 023-C4.2 (cupons/triggers); **faltam** blocos B2B §Apêndice A |
| **FSOT B2B (repo)** | `companies` + `company_licenses` — **REPOSITÓRIO**; **Hosted: NÃO VERIFICADO** para estas tabelas |
| **Convite compartilhado (spec)** | Evoluir padrão `validate_master_code` / `redeem_master_code` **ou** coluna `join_code` — §14 |
| **Cupons** | Aposentar após cutover — **HOSTED:** tabelas ativas, triggers legados; **não** 020a/b/021 |

**Próxima ação humana:** executar **Apêndice A** no SQL Editor (READ ONLY) e anexar resultados agregados para fechar Hosted.

---

## 2. Identificação do ambiente consultado

### 2.1 Etapa A — Conexão (agente)

| Verificação | Resultado | Origem |
|-------------|-----------|--------|
| Mecanismo de conexão disponível ao agente | **Nenhum** (sem Dashboard/credenciais) | INFERÊNCIA operacional |
| Project Ref confirmado por consulta SQL | **Não** | NÃO VERIFICADO |
| Modo READ ONLY por conexão agente | N/A | — |
| PostgreSQL versão via agente | **NÃO VERIFICADO** | — |

**Evidência indireta usuário (C4.2 Bloco 0):** `server_version_num` **170006**, `transaction_read_only` **on** — **HOSTED** (sessão manual).

### 2.2 Confirmação obrigatória antes de SQL manual

1. Dashboard → Settings → General → Project Ref **`dbugchiwqwnrnnnsszel`**.
2. Colar blocos do **Apêndice A** (somente entre `BEGIN` … `ROLLBACK`; **sem** ` ``` ` markdown).
3. Exportar resultados **sem** códigos (`master_code`, `activation_code`, linhas de convites).

---

## 3. Evidências do Hosted (parcial — C4.2 + diagnóstico cupom)

*Tudo abaixo veio de execução manual relatada na Fase 023-C4.2, não do agente.*

| Evidência | Descoberta | Origem |
|-----------|------------|--------|
| `supabase_migrations.schema_migrations` | Tabela **ausente** | HOSTED |
| `public.coupons`, `user_coupon_links`, `users` | **Presentes** | HOSTED |
| Triggers cupom | `trigger_increment/decrement_coupon_usage` em links | HOSTED |
| RPC cupom | `validate_and_apply_coupon` (SECURITY DEFINER); **sem** `preview_coupon_code` no trecho informado | HOSTED |
| Privilégios tabelas cupom | `anon`/`authenticated` CRUD efetivo **true** | HOSTED |
| Colunas gate cupom | `code`, `cakto_customer_id`, etc. | HOSTED |

**B2B (`companies`, `company_licenses`, `academy_subscriptions`, `invites`):** **NÃO VERIFICADO** no Hosted nesta fase.

---

## 4. Inventário de tabelas — repositório (expectativa de schema)

### 4.1 `companies`

| Atributo | Evidência |
|----------|-----------|
| PK | `id UUID` | `migration_criar_companies_licenses.sql` | REPOSITÓRIO |
| `master_code` | UNIQUE NOT NULL | idem | REPOSITÓRIO |
| `max_licenses` | NOT NULL | idem | REPOSITÓRIO |
| `status`, `payment_status`, `expires_at`, `plan_type` | CHECK / campos pagamento | idem | REPOSITÓRIO |
| Hosted existe? | **NÃO VERIFICADO** | — |

### 4.2 `company_licenses`

| Atributo | Evidência |
|----------|-----------|
| `UNIQUE (company_id, user_id)` | migration companies | REPOSITÓRIO |
| `status` active/revoked/expired | idem | REPOSITÓRIO |
| Hosted existe? | **NÃO VERIFICADO** | — |

### 4.3 `academy_subscriptions` / `student_academy_links`

| Atributo | Evidência |
|----------|-----------|
| Baseline | `012b_academy_tables_baseline.sql` | REPOSITÓRIO |
| `activation_code` UNIQUE | 012b/legado migration | REPOSITÓRIO |
| Índice **1 active** por `student_user_id` | 012b, 013 | REPOSITÓRIO |
| Webhook Cakto popula? | **Não** (grep functions) | REPOSITÓRIO |
| Hosted existe? | **NÃO VERIFICADO** | — |

### 4.4 `invites` / `invite_usages`

| Atributo | Evidência |
|----------|-----------|
| Convite uso único, 6 chars | `inviteService.ts`, webhook Cakto | REPOSITÓRIO |
| Hosted existe? | **NÃO VERIFICADO** | — |

### 4.5 `users`

| Atributo | Evidência |
|----------|-----------|
| `academy_id`, `academias_id`, `gym_id`, `tenant_role`, `plan_type` | Hosted C4.2 colunas | HOSTED + REPOSITÓRIO |

### 4.6 Cupons (aposentadoria)

| Tabela | Hosted (C4.2) | Repo |
|--------|---------------|------|
| `coupons`, `user_coupon_links` | **Presente** | migrations Cakto, 020* |

---

## 5. Contagens agregadas

### 5.1 Executadas no Hosted

**Nenhuma** agregação B2B executada pelo agente.

Cupom/estrutura: ver C4.2 (sem COUNT B2B).

### 5.2 A executar (Apêndice A.3)

Preencher após usuário colar resultados:

| Métrica | Valor Hosted | Status |
|---------|--------------|--------|
| `companies` total | _pendente_ | NÃO VERIFICADO |
| `company_licenses` por status | _pendente_ | NÃO VERIFICADO |
| `academy_subscriptions` total | _pendente_ | NÃO VERIFICADO |
| `invites` por status | _pendente_ | NÃO VERIFICADO |
| Empresas com `master_code` NOT NULL (count only) | _pendente_ | NÃO VERIFICADO |

---

## 6. Funções e RPCs

### 6.1 Análise estática — repositório

| Função | Repo | SEC DEF? | Vagas | auth.uid | Lock | Mutável |
|--------|------|----------|-------|----------|------|---------|
| `validate_master_code` | 011 | Sim | Sim (count) | N/A preview | Não | Não |
| `redeem_master_code` | 011 | Sim | Sim | Sim | FOR UPDATE company | Sim (licença + users) |
| `get_active_licenses_count` | companies migration | — | — | — | — | Não |
| `preview_academy_activation_code` | 013 | Sim | Sim | Não | Não | Não |
| `redeem_academy_activation_code` | 013 | Sim | Sim | Sim | FOR UPDATE | Sim |
| `validate_and_apply_coupon` | 012/legado | Sim | N/A | Sim | Variante 020b | Sim |
| `preview_coupon_code` | 020a arquivo | Sim | N/A | — | — | Não |
| `check_coupon_payment_access` | 020a/legado | — | — | — | — | **NÃO VERIFICADO** execução app |
| `increment/decrement_coupon_usage` | triggers | Invoker | — | — | — | Sim |

**Origem:** REPOSITÓRIO (migrations). **Hosted instalado:** parcial só cupom — **HOSTED**.

### 6.2 A executar no Hosted (Apêndice A.4)

Metadados via `pg_proc` + `pg_get_functiondef` (catálogo; **não chamar** RPC).

---

## 7. Triggers e políticas (cupons confirmados Hosted)

| Objeto | Estado Hosted | Origem |
|--------|---------------|--------|
| `trigger_increment_coupon_usage` | Presente | HOSTED |
| `trigger_decrement_coupon_usage` | Presente | HOSTED |
| RLS `coupons` / policies | Parcial (privilégios amplos) | HOSTED |
| RLS `companies` | **NÃO VERIFICADO** | — |

---

## 8. Análise do código compartilhado

### 8.1 Perguntas Etapa E (Hosting B2B pendente; repo completo)

| # | Pergunta | Repo | Hosted |
|---|----------|------|--------|
| 1 | Campo existe? | `companies.master_code`; `academy_subscriptions.activation_code` | master_code **NV**; activation_code **NV** |
| 2 | UNIQUE? | Sim (companies); Sim (activation_code) | **NV** |
| 3 | Geração? | `generate_master_code()` webhook; activation legado Edge | **NV** |
| 4 | Quem vê? | UI incompleta; RPC não expõe activation 014 | **NV** |
| 5 | Aluno resgata? | `redeem_master_code`, `redeem_academy_*` | **NV** |
| 6 | Validação servidor? | Sim RPCs; **não** `invites` SELECT cliente | invites **NV** |
| 7 | Verifica assinatura? | `status = active`; 013 subscription status | **NV** companies |
| 8 | Verifica vagas? | Sim 011/013 | **NV** |
| 9 | Transação? | Implícita função plpgsql | **NV** |
| 10 | Concorrência? | FOR UPDATE (011/013) | **NV** |
| 11 | Duplicata? | UNIQUE company_user; já_linked | **NV** |
| 12 | Anti-brute? | **Não** documentado | **NV** |
| 13 | Rotação/revogação? | **Não** no repo B2B | **NV** |

NV = NÃO VERIFICADO no Hosted.

### 8.2 master_code vs join_code (§12)

| Critério | Opção A — evoluir `master_code` | Opção B — `join_code` |
|----------|--------------------------------|------------------------|
| Compatibilidade Cakto/webhook | **Alta** — já grava `master_code` | **Média** — migration + backfill |
| Semântica produto | **Baixa** — nome “mestre” | **Alta** |
| Segurança rotação | **Média** — trocar invalida material antigo | **Alta** — rotação independente |
| Risco expor admin path | **Média** — mesma RPC trata admin | **Baixa** — RPCs só join |
| Esforço | **Menor** | **Maior** |

**Recomendação (REPOSITÓRIO + produto 024):** **Opção B** (`join_code` + RPC dedicadas) com **período de shim** lendo `master_code` se `join_code` NULL — **INFERÊNCIA** após Hosted confirmar volume.

**Não escolher só por facilidade:** se Hosted tiver **zero** `companies` e só `academy_subscriptions`, reavaliar — **pendente**.

---

## 9. Multi-vínculo (Etapa F)

| Camada | Permite multi-academia? | Origem |
|--------|-------------------------|--------|
| `company_licenses` UNIQUE(company_id, user_id) | **Sim** (várias empresas) | REPOSITÓRIO |
| `student_academy_links` one active | **Não** | REPOSITÓRIO |
| RPC 013 `already_linked` | **Não** (1 global) | REPOSITÓRIO |
| `inviteService` | **Não** segunda academy_id | REPOSITÓRIO |
| `users.academy_id` singular | **Não** múltiplos | REPOSITÓRIO |
| `redeem_master_code` | Sobrescreve `gym_id` | REPOSITÓRIO |
| Personal `activation_codes` | Domínio separado; heurística fraca | REPOSITÓRIO |

**Alvo 024:** autorização por **tabela de vínculos**; `users` sem academia única — especificação §13.

---

## 10. Modelo de vagas (Etapa G)

### 10.1 Definição proposta (contrato futuro)

| Ocupa vaga | Não ocupa |
|------------|-----------|
| `company_licenses.status = 'active'` (aluno) | `revoked`, `expired` |
| **Não** personal trainer link | PT vínculo separado |
| **Não** staff admin (`gym_role` admin sem licença aluno) | — |

**Contagem:** `get_active_licenses_count` = apenas `active` alunos — **REPOSITÓRIO**.

**Bloqueio / desligamento:** `revokeCompanyLicense` → não conta em `active` — **REPOSITÓRIO**.

**Reativação:** UPDATE status `active` se par já existe — **REPOSITÓRIO** (`addCompanyLicense`).

**Inadimplência:** `companies.status != active` ou `expires_at < now()` bloqueia preview/redeem — **especificação futura**; partial em `validate_master_code` (só `status active`).

**Última vaga:** `FOR UPDATE` + checagem count na mesma transação — **REPOSITÓRIO** 011/013.

**Duplicata mesma academia:** UNIQUE `(company_id, user_id)` + idempotência `already_linked` — **REPOSITÓRIO**.

### 10.2 Divergência academia_subscriptions

`licenses_used` contador armazenado vs count dinâmico — risco dessincronia — **REPOSITÓRIO**. FSOT proposto: **count dinâmico** em `company_licenses`.

---

## 11. Dependências dos cupons (Etapa I)

| Dependência | Uso | Classificação |
|-------------|-----|---------------|
| Tabelas + triggers Hosted | Ativos | **Ainda utilizada** — HOSTED |
| `LoginPage`, `LandingPage`, `couponService` | Signup | **Ainda utilizada** — REPOSITÓRIO |
| `authFlowService` signup | Cupom ou activation | **Compartilhada** |
| `InviteCodeEntry` | Valida cupom | **Compartilhada** |
| Cakto cupom B2C | Webhook legado | **Investigar** — DOCUMENTAÇÃO |
| 020a/b/021 | Endurecimento | **Não aplicar** — decisão 024 |
| Autenticação | Não depende de cupom para login | — |
| Histórico financeiro | `payments`/`cakto_webhooks` | **Preservar** |

### Ordem de aposentadoria segura (proposta)

1. Liberar fluxo join code B2B (024.4+).  
2. Remover UI cupom.  
3. Desligar signup apply cupom.  
4. Congelar novos `user_coupon_links`.  
5. DROP triggers/RPC cupom (staging → prod).  
6. Arquivar tabelas (opcional).

---

## 12. Especificação do fluxo de adesão (Etapa H)

### 12.1 Caminho feliz

1. Proprietário autenticado → painel → RPC `get_owner_join_code` (sem expor outros).  
2. Aluno **login/signup** (Auth).  
3. `preview_company_join_code(p_code)` — somente `valid`, mensagem genérica.  
4. `redeem_company_join_code(p_code)` — transação:
   - Resolve `company_id` por código (não do cliente).
   - `companies.status`, pagamento, `expires_at`.
   - `count(active licenses) < max_licenses`.
   - Se par existe: idempotente OK.
   - INSERT `company_licenses` **active**.
   - Audit log (sem PII).
5. Features via `subscriptionService` / limites academia.

### 12.2 Erros obrigatórios

| Código lógico | HTTP/RPC resposta |
|---------------|-------------------|
| Código inválido | `invalid_code` |
| Revogado/rotacionado | `code_revoked` |
| Assinatura vencida/bloqueada | `subscription_inactive` |
| Sem vagas | `no_seats` |
| Já vinculado | `already_linked` (sucesso idempotente) |
| Não autenticado | `not_authenticated` |
| Rate limit | `rate_limited` |
| Falha transacional | rollback, `error_internal` |

**Proibições:** código **não** cria conta Auth; **não** promove admin.

---

## 13. Especificação SQL conceitual (NÃO EXECUTÁVEL — Etapa J)

```sql
-- ILUSTRAÇÃO APENAS — NÃO EXECUTAR NESTA FASE

-- 1) Coluna opcional
-- ALTER TABLE public.companies ADD COLUMN join_code TEXT;
-- CREATE UNIQUE INDEX ... ON companies(upper(trim(join_code))) WHERE join_code IS NOT NULL;

-- 2) preview_company_join_code(p_code TEXT) RETURNS jsonb SECURITY DEFINER
--    SET search_path = pg_catalog, public;
--    Valida: exists, status, expires_at, seats left; NUNCA retorna join_code de outra empresa.

-- 3) redeem_company_join_code(p_code TEXT) RETURNS jsonb
--    uid := auth.uid(); RAISE se NULL;
--    SELECT * FROM companies WHERE join_code = norm FOR UPDATE;
--    checagens; INSERT company_licenses ON CONFLICT (company_id,user_id) DO UPDATE ...
--    INSERT join_audit (user_id, company_id, outcome, ts);

-- 4) rotate_company_join_code(company_id) — SOMENTE owner ou service_role

-- 5) REVOKE SELECT (join_code) FROM authenticated; GRANT EXECUTE preview/redeem TO authenticated
```

**RLS:** leitura de `companies` join_code **nunca** direta ao cliente.

---

## 14. Matriz de decisão (Etapa K)

| Estrutura | Estado Hosted | Decisão proposta | Justificativa | Risco |
|-----------|---------------|------------------|---------------|-------|
| `companies` | NV | **Preservar / FSOT** | Webhook + 011 | Médio se ausente em prod |
| `company_licenses` | NV | **Preservar / FSOT** | Vagas | Médio |
| `academy_subscriptions` | NV | **Fundir ou aposentar** | Sem webhook | Alto se dados em prod |
| `master_code` | NV | **Evoluir → join_code** | Semântica | Baixo |
| `invites` | NV | **Aposentar adesão** | Uso único | Médio URLs legadas |
| `student_academy_links` | NV | **Adaptar / migrar** | Conflito multi-vínculo | Alto |
| `coupons` | **Presente** | **Aposentar** | Produto 024 | Alto triggers |
| `user_coupon_links` | **Presente** | **Aposentar** | idem | Médio |

---

## 15. Riscos e pendências

| Risco | Severidade |
|-------|------------|
| B2B real em prod = só `invites` sem vagas | **Crítico** — NV |
| Cupons com CRUD anon | **Alto** — HOSTED |
| Duplo modelo assinatura | **Alto** |
| Implementar sem Apêndice A | **Crítico** |

**Pendências:** executar Apêndice A; preencher §5.2; confirmar `companies` row count.

---

## 16. Sequência recomendada de implementação (pós-autorização)

1. **024.4** — Resultados Apêndice A → decisão final FSOT Hosted.  
2. **024.5** — Migration `join_code` + RPC (staging).  
3. **024.6** — UI + deprecar invites/cupom signup.  
4. **024.7** — Multi-vínculo (índices).  
5. **024.8** — Desmonte cupons.

---

## 17. Resultado final da auditoria

| Critério conclusão §15 | Atendido? |
|------------------------|-----------|
| Projeto Hosted confirmado | **Parcial** (usuário visual; agente não) |
| Consultas READ ONLY | **Sim** (agente: nenhuma; pacote só SELECT) |
| FSOT B2B confirmada | **Não** — só repo |
| Vagas compreendidas | **Sim** repo; Hosted NV |
| Fluxo convite identificado | **Sim** repo + spec |
| Multi-vínculo documentado | **Sim** |
| Cupons mapeados | **Sim** |
| Spec implementação | **Sim** |

**Classificação:** **PARCIAL — REPOSITÓRIO AUDITADO, HOSTED NÃO CONFIRMADO (B2B).**

---

## Apêndice A — Pacote SQL READ ONLY (execução manual)

> Origem: padrão [`FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`](./FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md).  
> **Não** retornar códigos: use agregações; **não** `SELECT master_code`, `activation_code`, `invites.code`.

### A.0 — Sessão

```sql
BEGIN TRANSACTION READ ONLY;
SELECT current_setting('server_version_num')::int AS server_version_num,
       current_setting('transaction_read_only') AS tx_read_only;
ROLLBACK;
```

### A.1 — Existência tabelas B2B

```sql
BEGIN TRANSACTION READ ONLY;
SELECT c.relname,
       c.relkind,
       c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'companies', 'company_licenses', 'academy_subscriptions',
    'student_academy_links', 'invites', 'invite_usages',
    'coupons', 'user_coupon_links'
  )
  AND c.relkind IN ('r', 'p')
ORDER BY c.relname;
ROLLBACK;
```

### A.2 — Colunas (somente information_schema)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'companies', 'company_licenses', 'academy_subscriptions',
    'student_academy_links', 'invites', 'users'
  )
ORDER BY table_name, ordinal_position;
ROLLBACK;
```

### A.3 — Agregações B2B (sem PII, sem códigos)

```sql
BEGIN TRANSACTION READ ONLY;
-- companies
SELECT COUNT(*) AS companies_total,
       COUNT(*) FILTER (WHERE status IS NOT NULL) AS with_status,
       COUNT(*) FILTER (WHERE master_code IS NOT NULL) AS with_master_code,
       COUNT(*) FILTER (WHERE max_licenses IS NOT NULL) AS with_max_licenses,
       COUNT(*) FILTER (WHERE plan_type IS NOT NULL) AS with_plan_type
FROM public.companies;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT status, COUNT(*) AS cnt
FROM public.companies
GROUP BY status
ORDER BY status;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS licenses_total,
       COUNT(*) FILTER (WHERE status = 'active') AS active,
       COUNT(*) FILTER (WHERE status = 'revoked') AS revoked,
       COUNT(*) FILTER (WHERE status = 'expired') AS expired
FROM public.company_licenses;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(DISTINCT company_id) AS companies_with_any_license,
       COUNT(DISTINCT company_id) FILTER (
         WHERE company_id IN (
           SELECT company_id FROM public.company_licenses WHERE status = 'active'
         )
       ) AS companies_with_active_license
FROM public.company_licenses;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
-- duplicatas (company_id, user_id) se constraint falhou historicamente
SELECT COUNT(*) AS duplicate_pairs
FROM (
  SELECT company_id, user_id
  FROM public.company_licenses
  GROUP BY company_id, user_id
  HAVING COUNT(*) > 1
) d;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
-- por empresa: só estatísticas (sem expor company_id se política interna: usar bins)
SELECT CASE
         WHEN active_cnt = 0 THEN '0'
         WHEN active_cnt BETWEEN 1 AND 5 THEN '1-5'
         WHEN active_cnt BETWEEN 6 AND 20 THEN '6-20'
         ELSE '21+'
       END AS active_license_bucket,
       COUNT(*) AS companies_in_bucket
FROM (
  SELECT company_id, COUNT(*) FILTER (WHERE status = 'active') AS active_cnt
  FROM public.company_licenses
  GROUP BY company_id
) s
GROUP BY 1
ORDER BY 1;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS academy_subscriptions_total,
       COUNT(*) FILTER (WHERE status IS NOT NULL) AS with_status,
       COUNT(*) FILTER (WHERE activation_code IS NOT NULL) AS with_activation_code,
       COUNT(*) FILTER (WHERE max_licenses IS NOT NULL) AS with_max_licenses
FROM public.academy_subscriptions;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT status, COUNT(*) AS cnt
FROM public.student_academy_links
GROUP BY status;
ROLLBACK;
```

```sql
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS invites_total,
       COUNT(*) FILTER (WHERE status = 'pending') AS pending,
       COUNT(*) FILTER (WHERE status = 'accepted') AS accepted
FROM public.invites;
ROLLBACK;
```

*Se coluna `status` não existir em `invites`, registrar erro e usar A.2.*

### A.4 — Funções (catálogo; não EXECUTE mutável)

```sql
BEGIN TRANSACTION READ ONLY;
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       p.prosecdef AS security_definer,
       r.rolname AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.proname IN (
    'validate_master_code', 'redeem_master_code', 'get_active_licenses_count',
    'preview_academy_activation_code', 'redeem_academy_activation_code',
    'generate_master_code',
    'validate_and_apply_coupon', 'check_coupon_payment_access',
    'preview_coupon_code', 'increment_coupon_usage', 'decrement_coupon_usage'
  )
ORDER BY p.proname, args;
ROLLBACK;
```

### A.5 — Constraints UNIQUE relevantes

```sql
BEGIN TRANSACTION READ ONLY;
SELECT rel.relname AS table_name, con.conname, pg_get_constraintdef(con.oid, true) AS def
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname IN ('companies', 'company_licenses', 'academy_subscriptions', 'student_academy_links')
  AND con.contype IN ('u', 'p', 'f', 'c')
ORDER BY rel.relname, con.conname;
ROLLBACK;
```

---

## Apêndice B — Resposta final obrigatória (§16)

1. **Arquivo criado:** `docs/FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md`  
2. **Outros arquivos modificados:** **Nenhum**  
3. **Hosted consultado pelo agente:** **Não**  
4. **Projeto confirmado pelo agente:** **Não** — ref alvo documentado: `dbugchiwqwnrnnnsszel`  
5. **Consultas executadas pelo agente:** **Nenhuma**  
6. **Consultas bloqueadas:** Acesso remoto indisponível ao agente; pacote **Apêndice A** preparado para usuário  
7. **Decisões confirmadas (repo):** FSOT candidata `companies` + `company_licenses`; padrão RPC 011; aposentar cupons; não 020a/b/021  
8. **Pendentes:** Contagens B2B Hosted; existência `companies`; Opção A vs B após dados; estado `academy_subscriptions`  
9. **Riscos críticos:** cupons expostos; possível divergência modelo prod vs repo B2B  
10. **Próxima fase:** **024.4** após usuário executar Apêndice A e anexar resultados; **não implementar** sem autorização

---

**Fim do relatório 024.3.**