# FASE IA-A.3.6 — Auditoria de exposição de dados, views e SECURITY DEFINER

**Data:** 2025-12-08 (UTC-3)  
**Project Ref:** `dbugchiwqwnrnnnsszel` (confirmado pelo responsável em fases anteriores)  
**Modo:** READ-ONLY (repositório + evidências Hosted já fornecidas)  
**Único artefato criado:** este relatório.

---

## 1. Resumo executivo

A auditoria cruza **código local** com **evidências SQL Hosted** (fases IA-A.3.4/3.5) sobre `companies_summary`, `create_auth_user`, funções de plataforma e **nove tabelas sem RLS**.

**Achados de maior severidade (Hosted + desenho):**

| ID | Achado | Classificação |
|----|--------|---------------|
| A36-P0-01 | View `companies_summary`: `anon` e `authenticated` com SELECT; definição inclui `master_code` e dados comerciais; proprietário `postgres`; `view_options` nulo (sem `security_invoker`) | **P0** se invocação PostgREST confirmada |
| A36-P0-02 | `create_auth_user`: SECURITY DEFINER, `search_path` não fixado, EXECUTE a PUBLIC/anon/authenticated, insert em `auth.users` com e-mail auto-confirmado | **P0** se função existir e grants forem os reportados |
| A36-P1-01 | Tabelas legado (`subscriptions`, `ai_usage`, `academies`) com RLS OFF e uso **direto** no cliente (filtro só no app) | **P1** condicionado a GRANTs API |
| A36-P2-01 | `update_own_profile` permite alterar `data_permissions` / `security_settings` pelo titular | **P2** (preferências, não RBAC de academia) |
| A36-P2-02 | `getAllCompanies()` → `companies_summary` com `master_code` no mapeamento; **sem chamadores** ativos no app — exposição API permanece | **P2** código legado / superfície morta |

**BYOK:** fora do escopo direto desta fase; pacote 030–052 continua **ausente** no Hosted (IA-A.3.5).

**Conclusão técnica:** o Hosted apresenta **superfícies de exposição comprovadas ou altamente prováveis** independentemente do frontend. Restringir privilégios na view e na função `create_auth_user` é **pré-requisito** antes de homologar BYOK em produção — **recomendações apenas, sem implementação nesta fase**.

---

## 2. Evidências locais (repositório)

| Fonte | Uso nesta auditoria |
|-------|---------------------|
| `services/companyService.ts` | `companies_summary`, RPC Super Admin |
| `supabase/migration_criar_companies_licenses*.sql` | Definição da view |
| `supabase/create_default_users_complete.sql` | `create_auth_user` (script manual) |
| `supabase/migrations/017_platform_authorization_foundation.sql` | `current_user_has_platform_role`, `update_own_profile` |
| Serviços/páginas | Tabelas sem RLS |
| `docs/audits/FASE_IA_A35_*` | Contexto Hosted H2/H14 |

**Não lido:** `.env`, valores reais de dados.

---

## 3. Evidências Hosted fornecidas (nesta linha de auditoria)

### 3.1 `companies_summary`

- Proprietário: `postgres`.
- `anon_can_select = true`.
- `authenticated_can_select = true`.
- `view_options = null` (sem `security_invoker`).
- Definição contém `master_code`, `email`, `monthly_amount`, `payment_status`, datas comerciais, contagem de licenças, dados de owner (`username`/`nome` via subselect em `users`).

### 3.2 `create_auth_user`

- SECURITY DEFINER; owner `postgres`.
- `search_path` não fixado (conforme evidência reportada).
- EXECUTE: PUBLIC, `anon`, `authenticated`.
- Comportamento descrito: INSERT em `auth.users`, confirmação automática de e-mail.

### 3.3 Tabelas sem RLS (subconjunto de 9)

Confirmado em H2 (IA-A.3.5): `academies`, `ai_monthly_usage`, `ai_usage`, `ai_usage_logs`, `cakto_webhooks`, `coupons`, `students`, `subscriptions`, `user_coupon_links`.

### 3.4 `platform_admin_roles`

Presente (H15) — suporta implementação **017** de `current_user_has_platform_role` **se** a função no Hosted coincidir com a migration.

---

## 4. `companies_summary`

### 4.1 Referências no repositório

| Local | Uso |
|-------|-----|
| `services/companyService.ts` | `getAllCompanies()` → `.from('companies_summary').select('*')` |
| `supabase/migration_criar_companies_licenses_SIMPLIFICADA.sql` | `CREATE VIEW … SELECT c.master_code, … FROM companies c` |
| Docs B2B / FASE_040 | Documentação histórica |
| **Chamadores TS/TSX** | **Nenhum** import de `getAllCompanies()` fora de `companyService.ts` e documentação |

**Fluxo preferido no app atual:** `listCompaniesForPlatformSuperAdmin()` → RPC `list_companies_for_platform_super_admin` (migration **036**), usada em `PlatformProvisionCompanyPage.tsx` e `AdminDashboardPage.tsx` (Super Admin). Esse caminho **não** usa a view.

### 4.2 Campos consumidos localmente (quando `getAllCompanies` seria usada)

`mapCompanySummaryFromDb` utiliza: `id`, `name`, `email`, **`master_code` → masterCode**, `plan_type`, `plan_name`, `max_licenses`, `status`, `payment_status`, **`monthly_amount`**, `started_at`, `next_billing_date`, licenças, `owner_username`, `owner_name`.

**Necessidade de `master_code` no frontend:** o tipo `CompanySummary` exige `masterCode`, mas o **painel ativo** lista via RPC com `joinCode`/`masterCode` controlados pelo backend Super Admin. Para listagem global, **`master_code` na view é desnecessário** para o fluxo RPC moderno; na view expõe **segredo comercial** a qualquer cliente API autorizado.

### 4.3 Comportamento de view sem `security_invoker`

Em PostgreSQL, view **sem** `security_invoker` (opção PG15+) executa a consulta subjacente tipicamente com **privilégios do owner da view** (`postgres`). Isso tende a **contornar RLS** de `public.companies` e pode alcançar linhas em `users` via subconsultas, mesmo quando o invocador seria restrito pelas policies da tabela base.

Combinado com **GRANT SELECT** para `anon` e `authenticated` na **própria view**, o PostgREST pode devolver **todas as linhas** da view (incl. `master_code`) a qualquer requisição com anon key ou JWT — **sem depender do frontend**.

### 4.4 Classificação

| Aspecto | Risco |
|---------|-------|
| Exposição `master_code` / financeiro via API | **P0** (evidência grants + definição Hosted) |
| App atual usa RPC em vez da view para Super Admin | **Informativo** — mitiga uso legítimo, **não** mitiga API |
| Código morto `getAllCompanies` | **P3** — remover/redirecionar em fase futura |

---

## 5. `create_auth_user`

### 5.1 Referências locais

| Local | Tipo |
|-------|------|
| `supabase/create_default_users_complete.sql` | Definição + uso interno do script (dev/admin seed) |
| `create_default_users*.sql` (variantes) | Idem |
| **TypeScript / Edge** | **Nenhuma** chamada `.rpc('create_auth_user')` encontrada |
| `authService` / `LoginPage` | Fluxo padrão Supabase Auth, não esta RPC |

### 5.2 Parâmetros e validação (script local)

Assinatura: `(p_email TEXT, p_password TEXT, p_meta_data JSONB)`. **Sem** checagem de `auth.uid()`, papel ou service_role no corpo do script — confiança total no chamador.

### 5.3 Evidência Hosted vs uso

Se os grants Hosted forem **PUBLIC + anon + authenticated**, qualquer cliente com anon key pode **tentar** invocar via PostgREST: criação de contas Auth arbitrárias = **P0**.

**Controles adicionais possíveis (não verificados aqui):** remoção da função em produção; revoke EXECUTE; network restrictions; função ausente (improvável se usuário auditou H18/B1).

### 5.4 Classificação

| Item | Risco |
|------|-------|
| Função existente com grants amplos | **P0** |
| App não chama a função | **Informativo** — não elimina superfície API |
| Origem script manual (não migration numerada) | **P1** drift operacional |

---

## 6. `current_user_has_platform_role`

### 6.1 Implementação local (migration **017**)

```sql
-- Resumo: SECURITY DEFINER; search_path = public
-- SELECT EXISTS (... platform_admin_roles WHERE user_id = auth.uid() AND role = p_role AND status = 'active' AND revoked_at IS NULL)
```

| Critério | Repo **017** |
|----------|----------------|
| Identidade | **`auth.uid()`** — não aceita user_id do cliente |
| Parâmetro `p_role` | Nome do papel (`platform_super_admin`, etc.) — **não** é impersonation |
| Não autenticado | `auth.uid()` NULL → EXISTS false |
| Grants | REVOKE PUBLIC; **GRANT authenticated** apenas |
| Uso | Policies e RPCs **026–037** (provision, list companies, master claim Super Admin) |

### 6.2 Hosted

**Não presumir** identidade com **017**: confirmar definição via SQL (ver §9). Se coincidir, risco principal é **vazamento de boolean** (“usuário é super admin?”) para authenticated — **P3**, não escalação por si só.

Se Hosted for versão legada **sem** `revoked_at` / `status`, classificar após comparar `pg_get_functiondef`.

---

## 7. `update_own_profile`

### 7.1 Uso local

| Caminho | Detalhe |
|---------|---------|
| `platformAuthorizationService.updateOwnProfileAllowlisted` | RPC `update_own_profile({ p_fields })` |
| `supabaseService.ts` | Atualização de perfil via RPC documentada |
| `PrivacyPage.tsx` | Atualiza `securitySettings` no perfil do usuário |
| `permissionsService.ts` | Lê `dataPermissions` para preferências de compartilhamento (peso, treino, chat) — **UX**, não autorização de staff no Postgres |

### 7.2 Campos `data_permissions` / `security_settings`

Definição em `schema.sql` / **017**: JSONB de preferências (histórico de peso, planos, chat; biometria, notificações). **Não** são flags de `gym_role`, `platform_admin_roles` ou billing.

A RPC restringe `UPDATE` a `WHERE id = uid` com `uid := auth.uid()`. **Não** permite alterar outro usuário.

### 7.3 Risco

| Cenário | Classificação |
|---------|---------------|
| Titular altera próprias preferências de privacidade | **Esperado** |
| Titular altera JSONB que **staff interpreta** como política de acesso sem validação server-side em outras RPCs | **P2** |
| Escalada a admin / billing via estes campos | **Não evidenciado** no repo (campos fora do trigger billing) |

**Hosted:** validar allowlist idêntica à **017** (SQL §9).

---

## 8. Matriz — nove tabelas sem RLS

**Premissa:** RLS desligado **não** implica vulnerabilidade; risco = **GRANT PostgREST** + caminhos de acesso. Filtros no app **não** contam como controle de segurança.

| Tabela | Serviços / páginas (repo) | Operações | Perfil típico | Filtro tenant no cliente | RPC/Edge | Risco preliminar |
|--------|---------------------------|-----------|---------------|---------------------------|----------|------------------|
| `academies` | `AdminDashboardPage` (developer: `select id,name` todas); `aiMetricsService` (`select id,name`) | SELECT | Developer / métricas | **Parcial** (loop academias) | Não | **P1** se SELECT amplo para auth |
| `ai_usage` | `aiMetricsService` INSERT + SELECT por `user_id`; leitura métricas aluno | INSERT, SELECT | Autenticado | `.eq('user_id', studentId)` | Não | **P1** INSERT/SELECT cross-user se sem GRANT restrito |
| `ai_monthly_usage` | **Nenhum** `.from` em TS | — | — | — | — | **P2** legado / confirmar A2 |
| `ai_usage_logs` | **Nenhum** `.from` em TS | — | — | — | Legado SQL | **P2** |
| `cakto_webhooks` | `cakto-webhook` Edge INSERT | INSERT | service_role na Edge | N/A | Edge | **P1** se auth/anon INSERT/SELECT na tabela |
| `coupons` | Cupom removido do login (`promotionalRemoved.test`); fluxo esperado RPC **020** | — | — | — | RPC preview/apply (se existir) | **P1** se SELECT cupons; **021** não refletida (RLS off) |
| `students` | **Nenhum** `.from('students')`; alunos via `users` / `getAllStudents` | — | — | — | — | **P2** tabela órfã; risco = API direta |
| `subscriptions` | `aiAccessService`, `billingTrackerService`, `useSpendingTracker` SELECT `*` filtro `owner_id` | SELECT | User autenticado | `.eq('owner_id', userId)` | Não | **P1** leitura paralela legado vs `user_subscriptions` |
| `user_coupon_links` | Sem acesso direto TS atual | — | — | — | RPC apply | **P1** se **021** não aplicada (RLS off + grants) |

### 8.1 Matriz de dependências (resumo)

```
PostgREST (anon/authenticated)
  ├── companies_summary ──► master_code (view)     [P0 Hosted]
  ├── create_auth_user ──► auth.users              [P0 Hosted]
  ├── academies / ai_usage / subscriptions ──► app TS direto
  └── coupons / user_coupon_links ──► RPC esperado (021), RLS off no Hosted

App (controle UI apenas)
  ├── listCompaniesForPlatformSuperAdmin ──► RPC 036 (não view)
  ├── AdminDashboard developer ──► academies SELECT *
  └── aiAccessService ──► subscriptions SELECT (owner_id)
```

---

## 9. Riscos confirmados vs potenciais

### 9.1 Confirmados (evidência Hosted reportada + repo)

1. **`companies_summary` acessível a anon/authenticated** com colunas sensíveis na definição.  
2. **`create_auth_user` com superfície SECURITY DEFINER e grants amplos** (se função existir como descrito).  
3. **BYOK 030–052 ausente** (H4/H6, IA-A.3.5).  
4. **Divergência hardening cupons:** repo **021** exige RLS em `coupons`/`user_coupon_links`; Hosted H2 = RLS **off**.

### 9.2 Potenciais (exigem GRANT por tabela — SQL A35 A2)

- Leitura/escrita em `subscriptions`, `ai_usage`, `students` por qualquer `authenticated`.  
- Leitura de `cakto_webhooks` (metadados de pagamento).  
- EXECUTE de outras funções SECURITY DEFINER com grants legados.

### 9.3 Não verificável nesta fase

- Definição exata Hosted de `current_user_has_platform_role` / `update_own_profile` vs **017**.  
- Lista completa de triggers (H13 não colada).  
- Presença/versão Edges BYOK e secret.

---

## 10. Impacto de futura restrição de privilégios

| Mudança | Impacto provável |
|---------|------------------|
| REVOKE SELECT em `companies_summary` para anon/auth | **Nenhum** no fluxo RPC Super Admin atual; quebra `getAllCompanies()` se reativado |
| DROP ou REVOKE `create_auth_user` | **Nenhum** no app TS; scripts manuais de seed precisam Auth Admin API |
| RLS + REVOKE em `subscriptions` / `ai_usage` | `aiAccessService` / `aiMetricsService` podem falhar até migrar para RPC ou `user_subscriptions` / tracking server-side |
| Aplicar **021** em cupons | Sem impacto se app já só usa RPC (testes indicam remoção cupom no login) |
| REVOKE direto em `academies` | Dashboard developer precisa RPC filtrada por papel |

---

## 11. Recomendações (sem implementação)

| Prioridade | Ação sugerida |
|------------|----------------|
| P0 | REVOKE SELECT `companies_summary` de `anon`/`authenticated`; ou recriar view com `security_invoker = true` + RLS em `companies`; remover `master_code` da projeção pública |
| P0 | REVOKE ALL EXECUTE `create_auth_user` de PUBLIC/anon/authenticated; ou DROP em produção; usar Auth Admin / signup oficial |
| P1 | Executar inventário de privilégios (§12); alinhar `coupons`/`user_coupon_links` à **021** |
| P1 | Redirecionar `ai_usage` / `subscriptions` para RPCs ou tabelas com RLS (`user_subscriptions`, consumo **016**) |
| P2 | Deprecar `getAllCompanies` / view no cliente; documentar só RPC **036** |
| P2 | Auditar JSONB `data_permissions` em fluxos de staff — validar no servidor onde afeta acesso real |
| P3 | Harmonizar `search_path` em SECURITY DEFINER legado (`pg_catalog, public`) em janela separada |

---

## 12. Verificações adicionais no SQL Editor (READ-ONLY)

Usar blocos de `docs/sql/FASE_IA_A35_SUPABASE_READONLY.sql`:

| Bloco | Objetivo |
|-------|----------|
| **A2, A4** | Privilégios das 9 tabelas |
| **B1, B2, B3** | `create_auth_user`, `current_user_has_platform_role`, `update_own_profile` |
| **C3, C4** | Definição e grants `companies_summary` |

Complementar manualmente (somente SELECT):

```sql
-- Comparar definição Hosted create_auth_user (se existir)
SELECT pg_get_functiondef(p.oid)
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'create_auth_user'
LIMIT 1;

-- Verificar security_invoker / options da view (PG15+)
SELECT c.relname, c.reloptions
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'companies_summary';
```

*(Copiar no Editor; não executado pelo Cursor nesta fase.)*

---

## 13. Classificação P0–P3 consolidada

| ID | Item | Nível |
|----|------|-------|
| A36-P0-01 | `companies_summary` + SELECT anon/auth + `master_code` | P0 |
| A36-P0-02 | `create_auth_user` EXECUTE amplo + INSERT auth | P0 |
| A36-P1-01 | Tabelas sem RLS com acesso TS direto (`ai_usage`, `subscriptions`, `academies`) | P1* |
| A36-P1-02 | Cupons sem RLS vs **021** local | P1 |
| A36-P1-03 | `cakto_webhooks` sem RLS | P1* |
| A36-P2-01 | `update_own_profile` JSONB permissões | P2 |
| A36-P2-02 | Código `getAllCompanies` / view | P2 |
| A36-P3-01 | `current_user_has_platform_role` leak boolean | P3 |

\* Sobe a **P0** se A2 mostrar SELECT/INSERT irrestrito para `authenticated`.

---

## 14. Declaração de encerramento (IA-A.3.6)

| Afirmação | Cumprida |
|-----------|----------|
| Nenhum arquivo funcional alterado | Sim |
| Nenhuma migration criada/editada/aplicada | Sim |
| Nenhum SQL de escrita no Hosted | Sim |
| Nenhum deploy / secret / Gemini real | Sim |
| Nenhum commit ou push | Sim |
| Nenhum valor sensível registrado | Sim |
| Somente este relatório criado | Sim |

---

## 15. Entrega ao responsável

**Arquivos criados:** `docs/audits/FASE_IA_A36_AUDITORIA_EXPOSICAO_DADOS.md`  
**Arquivos modificados:** nenhum.

**Verificações realizadas:** varredura repo (`companies_summary`, `create_auth_user`, RPCs **017**, nove tabelas, fluxo BYOK indireto); confronto com evidências Hosted fornecidas.

**Limitações:** grants por tabela não colados; definições Hosted de funções não diffadas byte a byte; triggers/views além de `companies_summary` não detalhados.

**Conclusão:** tratar **P0 view + P0 create_auth_user** como bloqueadores de hardening antes de BYOK; confirmar privilégios com SQL A35; planejar janela de correção **sem** assumir que o frontend protege o PostgREST.