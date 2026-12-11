# FASE 023-C.4 — Diagnóstico SQL READ-ONLY no Supabase de produção

**Projeto:** FitCoach.IA  
**Project Ref autorizado:** `dbugchiwqwnrnnnsszel`  
**URL pública do projeto:** `https://dbugchiwqwnrnnnsszel.supabase.co`  
**Data:** 2025-11-24  
**Modo:** READ-ONLY planejado (sem apply, sem deploy, sem commit).  
**Resultado:** **INTERROMPIDO — CONDIÇÕES DE SEGURANÇA NÃO ATENDIDAS** (sem sessão SQL ao Hosted autorizado).

**Esta fase não autoriza implantação.**

---

## 1. Resumo executivo

Foi concedida autorização para consultas **somente leitura** em produção, com transação `BEGIN READ ONLY` / `ROLLBACK`. **Nenhuma consulta foi executada no Postgres do projeto autorizado** porque:

1. A variável de ambiente `DATABASE_URL` na máquina de diagnóstico **não contém** o Project Ref `dbugchiwqwnrnnnsszel` (verificação → `WRONG_PROJECT_REF`).
2. O **Supabase CLI** (`supabase projects list`) lista apenas outros projetos (organização local); **`dbugchiwqwnrnnnsszel` não aparece** — sem canal Management API / `supabase db query --linked` para este ref.
3. Não há arquivo de credencial Postgres do projeto FitCoach no repositório (apenas URL do pooler **sem senha** em `supabase/.temp/pooler-url`).
4. **`supabase link` não foi utilizado** (proibido na fase).
5. Conectar usando `DATABASE_URL` incorreto **violaria** a regra de confirmação inequívoca do destino → **interrupção obrigatória**.

**Concluído nesta fase:** confirmação documental do ref alvo (Seção 2); inventário local de consumidores Cakto/cupom (Seção 8); pacote SQL de diagnóstico pronto para DBA (Apêndice D). **Etapas A–E e G (Hosted):** **NÃO VERIFICADO**.

**Classificação final:** **INTERROMPIDO — CONDIÇÕES DE SEGURANÇA NÃO ATENDIDAS**.

---

## 2. Confirmação do projeto (destino)

| Evidência | Ref / host | Classificação |
|-----------|------------|---------------|
| Fases C1.3, C3, documentação ops | `dbugchiwqwnrnnnsszel` | **CONFIRMADO NO REPOSITÓRIO** (produção FitCoach.IA) |
| `.env.local.backup` → `VITE_SUPABASE_URL` | Host `dbugchiwqwnrnnnsszel.supabase.co` | **CONFIRMADO NO REPOSITÓRIO** |
| `supabase/.temp/project-ref` | `dbugchiwqwnrnnnsszel` | **CONFIRMADO NO REPOSITÓRIO** (metadado CLI; não prova link ativo) |
| Sessão `DATABASE_URL` (shell agente) | Ref **diferente** do autorizado | **BLOQUEADOR** — não usar para esta fase |
| Conexão Postgres estabelecida | — | **NÃO VERIFICADO** / não realizada |

**Credenciais:** nenhuma senha, token ou connection string completa foi registrada neste relatório.

---

## 3. Histórico de migrations (Etapa A)

**Estado:** **NÃO VERIFICADO** no Hosted (sem acesso SQL).

Tabela comparativa — preencher após executar Apêndice D.1:

| Migration (arquivo local) | Arquivo local | Registro `supabase_migrations.schema_migrations` | Classificação Hosted |
|---------------------------|---------------|--------------------------------------------------|----------------------|
| `001_create_billing_system.sql` | Sim | — | **NÃO VERIFICADO** |
| `002` … `009` | Sim | — | **NÃO VERIFICADO** |
| `009b_b2b_codes_baseline.sql` | Sim | — | **NÃO VERIFICADO** |
| `010_billing_security_phase1.sql` | Sim | — | **NÃO VERIFICADO** |
| `011_phase1_gap_closure.sql` | Sim | — | **NÃO VERIFICADO** |
| `012_audit_remediation.sql` | Sim | — | **NÃO VERIFICADO** |
| `012b_academy_tables_baseline.sql` | Sim | — | **NÃO VERIFICADO** |
| `013` … `019` | Sim | — | **NÃO VERIFICADO** |
| `020a_coupon_preview_additive.sql` | Sim | — | **NÃO VERIFICADO** |
| `020b_coupon_apply_transactional_consolidation.sql` | Sim | — | **NÃO VERIFICADO** |
| `021_coupon_rls_and_privilege_hardening.sql` | Sim | — | **NÃO VERIFICADO** |

**Nota:** ausência de registro em `schema_migrations` **não** implica ausência de objetos equivalentes aplicados manualmente (legado `supabase/*.sql`).

---

## 4. Estrutura de cupons (Etapa B)

**Estado:** **NÃO VERIFICADO** no Hosted.

Esperado pelo repo (baseline legado + 020a): tabelas `public.coupons`, `public.user_coupon_links`; possíveis colunas Cakto em legado (`migration_criar_sistema_cupons_cakto.sql`): `cakto_customer_id`, `linked_accounts_count`, `max_linked_accounts`.

Consultas previstas: Apêndice D.2.

---

## 5. Funções SQL (Etapa C)

**Estado:** **NÃO VERIFICADO** no Hosted (definições não inspecionadas; **nenhuma função executada**).

Alvo de inspeção (somente metadados `pg_proc` / `pg_get_functiondef` em sessão read-only):

| Função | Repo local | Hosted |
|--------|------------|--------|
| `preview_coupon_code(text)` | 020a (se aplicada) | **NÃO VERIFICADO** |
| `check_coupon_payment_access(text)` | 020a ou legado Cakto | **NÃO VERIFICADO** |
| `validate_and_apply_coupon(text, uuid)` | 012 e/ou 020b | **NÃO VERIFICADO** |
| `increment_coupon_usage` / `decrement_coupon_usage` | Legado; removidas em 020b | **NÃO VERIFICADO** |
| `protect_users_billing_columns` | 019 | **NÃO VERIFICADO** |

Consultas previstas: Apêndice D.3.

---

## 6. RLS e privilégios (Etapa D)

**Estado:** **NÃO VERIFICADO** no Hosted.

Consultas previstas: Apêndice D.4 (`pg_class.relrowsecurity`, `relforcerowsecurity`, `pg_policies`, `information_schema.role_table_grants`, `has_table_privilege`).

---

## 7. Integridade dos cupons (Etapa E)

**Estado:** **NÃO VERIFICADO** no Hosted (agregados não calculados).

Consultas previstas: Apêndice D.5 (somente `COUNT`, `GROUP BY`, `HAVING`; sem PII; UUIDs técnicos apenas se indispensável).

---

## 8. Dependências externas e Cakto (Etapa F)

### 8.1 No repositório (**CONFIRMADO NO REPOSITÓRIO**)

| Consumidor | `check_coupon_payment_access` | Evidência |
|------------|------------------------------|-----------|
| TypeScript / TSX app | **Não** | Grep: zero `.rpc('check_coupon_payment_access')` |
| Edge Functions (`supabase/functions/`) | **Não** | Grep cupom RPC ausente |
| Testes Jest | **Indireto** | `couponArchitecture.test.ts` valida SQL 020a contém nome da função |
| Migrations 020a / 021 | **Define/reforça** | Shim e grants |
| `preview_coupon_code` | **Sim (substituto app)** | `couponService.ts`, `supabaseService.ts` |
| `validate_and_apply_coupon` | **Sim** | `couponService.applyCouponToUser`, `authFlowService` |

### 8.2 Legado Cakto (definição SQL local)

Arquivo `supabase/migration_criar_sistema_cupons_cakto.sql` — **CONFIRMADO NO REPOSITÓRIO**:

- RPC `check_coupon_payment_access` com validações de pagamento/contas vinculadas.
- Campos de retorno típicos (legado): `cakto_customer_id`, `linked_accounts_count`, `max_linked_accounts`, `current_uses`, `max_uses`, `coupon_id`, erros granulares (`CUPOM_INEXISTENTE`, etc.).

Shim **020a** (arquivo local): delega a `preview_coupon_code`; retorno reduzido (`success`, `plan_linked`, `message` / `error: CUPOM_INVALIDO`) — **sem** campos Cakto internos.

### 8.3 Consumidores externos

| Categoria | Classificação |
|-----------|---------------|
| Scripts/automação fora do repo | **NÃO VERIFICADO** |
| Chamadas históricas PostgREST | **NÃO VERIFICADO** (exige Logs Dashboard ou Apêndice D.6 futuro) |
| Integrações Cakto diretas na RPC | **INCONSISTENTE** se prod ainda tiver legado e negócio assumir campos removidos no 020a |

**Regra:** não afirmar ausência de consumidores externos.

---

## 9. Backup e recuperação (Etapa G)

**Estado:** **NÃO VERIFICADO** (sem acesso Dashboard/ops nesta fase).

| Item | Classificação |
|------|---------------|
| Backup disponível | **NÃO VERIFICADO** — **pendência administrativa** |
| Data do último backup | **NÃO VERIFICADO** |
| Retenção / PITR | **NÃO VERIFICADO** |
| Procedimento e responsável restore | **NÃO VERIFICADO** |
| Impacto operacional de restore | Documentado em C3 §8.8 (repo); não validado em prod |

**Não se presume** backup recuperável.

---

## 10. Matriz de riscos (com base no escopo C4)

| ID | Achado C4 | Sev. | Classificação |
|----|-----------|------|---------------|
| B1 | Impossível confirmar estado Hosted sem credencial correta | **ALTO** | **BLOQUEADOR** |
| B2 | Migrations 010–021 aplicadas ou não — desconhecido | **CRÍTICO** | **NÃO VERIFICADO** |
| B3 | Duplicatas / contadores cupom — desconhecido | **ALTO** | **NÃO VERIFICADO** |
| B4 | Versão real `validate_and_apply_coupon` (012 vs 020b) | **CRÍTICO** | **NÃO VERIFICADO** |
| B5 | Consumidor externo `check_coupon` | **ALTO** | **NÃO VERIFICADO** |
| B6 | Backup testado antes de qualquer apply | **CRÍTICO** | **NÃO VERIFICADO** |
| R-repo | FE chama `preview_coupon_code` | **ALTO** se RPC ausente em prod | **INCONSISTENTE** até Etapa C no Hosted |

---

## 11. Diferenças Hosted × arquivos locais

| Tópico | Local (repo) | Hosted (C4) | Classificação |
|--------|--------------|-------------|---------------|
| Pacote 020a/020b/021 | Definido | — | **NÃO VERIFICADO** |
| `preview_coupon_code` | 020a | — | **NÃO VERIFICADO** |
| Apply transacional + idempotência | 020b | — | **NÃO VERIFICADO** |
| RLS cupons 021 | Arquivo | — | **NÃO VERIFICADO** |
| `check_coupon_payment_access` Cakto-rich | Legado SQL | — | **NÃO VERIFICADO** |

---

## 12. Recomendações

1. **Fornecer conexão read-only** ao Postgres do projeto **`dbugchiwqwnrnnnsszel` apenas** (usuário read-only ou URL com ref no host validável: `db.dbugchiwqwnrnnnsszel.supabase.co` ou pooler `postgres.dbugchiwqwnrnnnsszel@…`).
2. Executar **Apêndice D** em sessão explícita:
   ```sql
   BEGIN TRANSACTION READ ONLY;
   -- consultas
   ROLLBACK;
   ```
3. Alternativa ops: **SQL Editor** do Dashboard (mesmo ref) + exportar resultados agregados (sem PII) para atualização deste documento (**Fase C4.1**).
4. Revisar **Logs → API** (30–90d) para `check_coupon_payment_access` (não feito em C4).
5. Confirmar **backup/PITR** no painel Supabase antes de qualquer GO de implantação (C3).

---

## 13. Pendências para autorização de implantação

Todas as pendências de C3 permanecem; adicional C4:

| # | Pendência | Classificação |
|---|-----------|---------------|
| C4-1 | Completar diagnóstico Hosted (Etapas A–E) | **BLOQUEADOR** |
| C4-2 | Confirmar backup recuperável | **BLOQUEADOR** |
| C4-3 | Mapear consumidores `check_coupon` (logs) | **BLOQUEADOR** |
| C4-4 | Resolver integridade duplicatas/contadores | Condicional aos resultados D.5 |

---

## 14. Motivo da interrupção (critérios §12)

| Critério | Aplicado? |
|----------|-----------|
| Conexão não corresponde ao Ref autorizado | **Sim** — `DATABASE_URL` do ambiente ≠ `dbugchiwqwnrnnnsszel` |
| Impossível garantir READ ONLY | **Sim** — sem conexão válida ao destino |
| Risco de secrets | Evitado — não usamos URL incorreta nem expusemos credenciais |

**Ação:** interromper consultas SQL remotas; não aplicar migrations.

---

## Apêndice A — Comandos executados

| Comando | Resultado |
|---------|-----------|
| Verificação `DATABASE_URL` contém `dbugchiwqwnrnnnsszel` | **Falhou** (`WRONG_PROJECT_REF`, exit 3) |
| `supabase db query --help` | OK (requer `--db-url` ou `--linked`) |
| `supabase projects list` | OK — **não** inclui `dbugchiwqwnrnnnsszel` |
| Listagem nomes de env `DATABASE_*` / `POSTGRES*` | Apenas `DATABASE_URL`, `DB_PATH` |
| Grep repositório `check_coupon_payment_access` | OK (Etapa F) |

**Não executados:** `supabase link`, `db push`, `psql` contra produção, RPCs, funções de negócio.

---

## Apêndice B — Consultas SQL no Hosted

**Nenhuma** (interrupção antes da sessão).

---

## Apêndice C — Arquivos

| Arquivo | Ação |
|---------|------|
| `docs/FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md` | **Criado** |
| `.env.local.backup` (só host URL) | Leitura ref |
| `supabase/.temp/project-ref` | Leitura |
| `supabase/migration_criar_sistema_cupons_cakto.sql` | Leitura (Cakto) |
| `docs/FASE_023_C3_*`, B3.2, B3.3 | Referência |

---

## Apêndice D — Script de diagnóstico (executar quando houver conexão autorizada)

> **Atualizado em 023-C.4.1:** o pacote abaixo é a versão **original** (não revisada). Use o pacote corrigido, blocos e instruções em [`FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`](FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md).

Executar **inteiro** dentro de uma sessão:

```sql
BEGIN TRANSACTION READ ONLY;

-- D.1 Migrations
SELECT version, name
FROM supabase_migrations.schema_migrations
ORDER BY version;

-- D.2 Tabelas cupons
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name IN ('coupons', 'user_coupon_links')
ORDER BY table_name, ordinal_position;

SELECT conname, contype, pg_get_constraintdef(oid)
FROM pg_constraint
WHERE conrelid IN ('public.coupons'::regclass, 'public.user_coupon_links'::regclass);

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public' AND tablename IN ('coupons', 'user_coupon_links');

SELECT tgname, pg_get_triggerdef(oid)
FROM pg_trigger
WHERE tgrelid IN ('public.coupons'::regclass, 'public.user_coupon_links'::regclass)
  AND NOT tgisinternal;

-- D.3 Funções (assinaturas — não executar)
SELECT p.oid::regprocedure AS signature,
       p.prosecdef AS security_definer,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       l.lanname AS language
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public'
  AND p.proname IN (
    'preview_coupon_code',
    'check_coupon_payment_access',
    'validate_and_apply_coupon',
    'increment_coupon_usage',
    'decrement_coupon_usage',
    'protect_users_billing_columns'
  )
ORDER BY p.proname, identity_args;

-- D.4 RLS e privilégios
SELECT c.relname, c.relrowsecurity, c.relforcerowsecurity
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname IN ('coupons', 'user_coupon_links');

SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename IN ('coupons', 'user_coupon_links');

SELECT grantee, privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name IN ('coupons', 'user_coupon_links')
  AND grantee IN ('anon', 'authenticated', 'service_role', 'PUBLIC')
ORDER BY table_name, grantee, privilege_type;

-- D.5 Integridade (agregados)
SELECT upper(trim(code)) AS code_norm, COUNT(*) AS n
FROM public.coupons
GROUP BY upper(trim(code))
HAVING COUNT(*) > 1;

SELECT user_id, coupon_id, COUNT(*) AS n
FROM public.user_coupon_links
GROUP BY user_id, coupon_id
HAVING COUNT(*) > 1;

SELECT COUNT(*) AS orphan_links_no_user
FROM public.user_coupon_links ucl
LEFT JOIN public.users u ON u.id = ucl.user_id
WHERE u.id IS NULL;

SELECT COUNT(*) AS orphan_links_no_coupon
FROM public.user_coupon_links ucl
LEFT JOIN public.coupons c ON c.id = ucl.coupon_id
WHERE c.id IS NULL;

SELECT c.id AS coupon_id,
       c.current_uses,
       COUNT(ucl.id) AS link_count,
       (c.current_uses - COUNT(ucl.id)) AS delta
FROM public.coupons c
LEFT JOIN public.user_coupon_links ucl ON ucl.coupon_id = c.id
GROUP BY c.id, c.current_uses
HAVING c.current_uses IS DISTINCT FROM COUNT(ucl.id);

SELECT COUNT(*) AS over_max_uses
FROM public.coupons
WHERE current_uses > max_uses;

SELECT COUNT(*) AS inactive_or_expired
FROM public.coupons
WHERE NOT is_active
   OR (valid_until IS NOT NULL AND valid_until < NOW());

-- Divergência plano (agregado — sem expor users)
SELECT COUNT(*) AS plan_mismatch_links
FROM public.user_coupon_links ucl
JOIN public.coupons c ON c.id = ucl.coupon_id
JOIN public.users u ON u.id = ucl.user_id
WHERE u.plan_type IS DISTINCT FROM c.plan_linked;

ROLLBACK;
```

**D.6 (Dashboard, fora do SQL):** filtrar logs API `check_coupon_payment_access` / `preview_coupon_code` — somente contagem/horários, sem payloads com PII.