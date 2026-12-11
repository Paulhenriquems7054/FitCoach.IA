# FASE IA-A.3.5 — Auditoria complementar de segurança e compatibilidade (Hosted)

**Data:** 2025-12-08 (UTC-3)  
**Project Ref:** `dbugchiwqwnrnnnsszel` (confirmado visualmente pelo responsável)  
**Modo:** READ-ONLY — análise de evidências H0–H19 + código local  
**Base:** IA-A.3.4, IA-A.2.9, migrations **030–052**, Edges BYOK.

---

## B. Arquivos modificados

**Nenhum** arquivo funcional, migration ou configuração foi alterado.

## A. Arquivos criados

| Arquivo |
|---------|
| `docs/audits/FASE_IA_A35_AUDITORIA_COMPLEMENTAR_HOSTED.md` |
| `docs/sql/FASE_IA_A35_SUPABASE_READONLY.sql` |

## C. Confirmação de escrita

Nenhuma operação de escrita no Hosted, deploy, secret ou código funcional foi realizada pelo Cursor nesta fase.

---

## D. Resultado por frente

### Frente A — RLS e privilégios (18 tabelas sem RLS)

**Evidência Hosted (H2/H3):** 49 tabelas `public`; **31** com RLS; **18** sem RLS (lista §3.2 do prompt).

**Método:** análise qualitativa + uso do app no repositório; **privilégios por tabela** (anon/auth) **não foram colados** pelo responsável — complemento obrigatório: SQL **FRENTE A2–A4** (`FASE_IA_A35_SUPABASE_READONLY.sql`).

| Tabela | Dados sensíveis (tipo) | Uso no app (repo) | RLS Hosted | Risco preliminar | Notas |
|--------|------------------------|-------------------|------------|------------------|-------|
| `students` | PII aluno | **Sem** `.from('students')` em `services/`/`pages/` | OFF | **P2** → **P1** se GRANT SELECT/UPDATE auth | Legado; confirmar A2 |
| `academies` | Academia | `AdminDashboardPage`, `aiMetricsService` SELECT | OFF | **P2** | Multi-tenant se SELECT amplo |
| `subscriptions` | Comercial | `aiAccessService`, `billingTrackerService`, `useSpendingTracker` | OFF | **P1** se SELECT/UPDATE auth | Legado paralelo a `user_subscriptions` (010) |
| `ai_usage` | Métricas uso IA | `aiMetricsService` **INSERT** cliente | OFF | **P1** se INSERT auth | BYOK futuro não usa esta tabela |
| `ai_monthly_usage` | Agregado IA | Não encontrado SELECT direto focal | OFF | **P2** | Confirmar A2 |
| `ai_usage_logs` | Logs IA | Tracking legado | OFF | **P2** | |
| `cakto_webhooks` | Pagamentos / idempotência | Somente Edge `cakto-webhook` INSERT (service_role) | OFF | **P1** se INSERT/SELECT auth | 010 espera proteção operacional |
| `user_coupon_links` | Cupom/usuário | Fluxo RPC após **021** | OFF | **P1** | Repo **021** exige RLS+REVOKE — **divergência** apply |
| `coupons` | Comercial | RPC preview/apply | OFF | **P1** | Idem **021** |
| `app_plans` | Catálogo | Possível leitura catálogo | OFF | **P3** | Muitas apps expõem planos |
| `plans` | Legado planos | Legado | OFF | **P3** | |
| `invites` | Convites | Potencial PII | OFF | **P2** | Confirmar A2 |
| `email_queue` / `email_templates` | E-mail | Servidor | OFF | **P1** se auth | |
| `spending_*` | Financeiro | Tracker | OFF | **P2** | |
| `usage_alerts` / `usage_tracking` | Uso | Legado | OFF | **P2** | |

**Conclusão Frente A:** RLS desligado **não prova** vulnerabilidade; **risco real = GRANT + PostgREST**. Sem A2, achados permanecem **potenciais** exceto onde o app **comprova** intenção de acesso cliente (`ai_usage` INSERT, `subscriptions` SELECT).

**Proteção recomendada (não implementada):** alinhar Hosted ao pacote **010–021** (RLS+REVOKE+RPC), ou executar **FRENTE A2** e endurecer tabelas com privilégio anon/authenticated indevido.

---

### Frente B — SECURITY DEFINER (H18)

**Evidência Hosted:** H18 listou diversas funções `SECURITY DEFINER` (detalhe não colado linha a linha).

**Repo (amostra):** `get_platform_authorization_context` (**017**) usa `auth.uid()`, mas `search_path = public` (não `pg_catalog, public`) — **débito** conhecido vs BYOK **030+**.

**Prioridades:** inventário **B1–B4** no SQL A35 para assinatura, owner, `proconfig`, EXECUTE grants, heurística `auth.uid()`.

| Verificação | Estado |
|-------------|--------|
| Grants EXECUTE para `anon` em funções privilegiadas | **NÃO VERIFICÁVEL** até B2 |
| `grant_*_service` expostas ao cliente | **NÃO VERIFICÁVEL** |
| Funções de provisionamento platform | Parcialmente presentes (H17 `redeem_master_code`, `preview_academy_activation_code`) |

**Conclusão Frente B:** continuar READ-ONLY com **B1–B4**; comparar com grants documentados em **022b/023/021**.

---

### Frente C — Triggers e views

**Evidência Hosted:** H13 — triggers em várias tabelas (lista não anexada); H14 — view `companies_summary` **existe**.

**Repo — `companies_summary`:** definida em scripts legados (`migration_criar_companies_licenses*.sql`); agrega `companies`, `company_licenses`, `users` (owner); comentário explícito: **RLS não se aplica à VIEW** — segurança depende de **privilégios na view** e RLS nas tabelas base (`companies` **tem** RLS segundo H2 — não está na lista sem RLS).

**Cliente:** `companyService.ts` `.from('companies_summary')`.

**Risco view:** **P2** se `authenticated` tem SELECT na view e políticas em `companies` não restringem linhas visíveis ao invoker — **confirmar C3/C4 + políticas `companies`**.

**Triggers:** SQL **C1/C2** mapeia função × tabela; procurar duplicidade `updated_at`, sync `gym_id`, cupons — **NÃO VERIFICÁVEL** sem colar C1.

---

### Frente D — Compatibilidade BYOK local × Hosted

**Evidência Hosted comprovada (fornecida pelo usuário):**

| Componente | Esperado local (030–052) | Hosted H4/H6 | Situação |
|------------|-------------------------|--------------|----------|
| `user_ai_credentials` | Tabela + RLS deny cliente | **Ausente** | **DIVERGENTE** |
| `ai_proxy_rate_buckets` | 031 | **Ausente** | **DIVERGENTE** |
| `ai_proxy_inflight` | 031 | **Ausente** | **DIVERGENTE** |
| `student_ai_individual_consent` | 050 | **Ausente** | **DIVERGENTE** |
| `student_ai_individual_consent_events` | 050 | **Ausente** | **DIVERGENTE** |
| `get_ai_credential_status` | 030 | **Ausente** | **DIVERGENTE** |
| `ai_proxy_rate_limit_*` | 031/051 | **Ausente** | **DIVERGENTE** |
| `assert_student_ai_individual_*` | 050/051 | **Ausente** | **DIVERGENTE** |
| `set/get_student_ai_individual_consent_*` | 050/052 | **Ausente** | **DIVERGENTE** |
| `_student_ai_individual_profile_gate` | 050/051 | **Ausente** | **DIVERGENTE** |
| `_ai_proxy_rate_limit_for_operation` | 031/050 | **Ausente** | **DIVERGENTE** |
| H5 colunas BYOK | Metadados | Sem linhas | **AUSENTE** (tabelas não existem) |
| H7–H12 heurísticas 051/052 | Definições | Sem linhas | **N/A** |
| `platform_admin_roles` | 017 (pré-050) | H15 **presente** | **PARCIAL** — pré-requisito OK |
| `consume_b2c_*` / `academy_consume_usage` | 016/025 | H17 **ausentes** | **DIVERGENTE** pacote billing |
| `company_monthly_usage` | 025 | H16 **ausente** | **DIVERGENTE** |

**Ordem `030 → 031 → 050 → 051 → 052`:** **válida no repositório**; **não iniciada** no Hosted.

**Dependências bloqueantes para apply isolado:**

| Migration | Não aplicar sem |
|-----------|-----------------|
| 050 | 030, 017 (`platform_admin_roles` — **OK** no Hosted) |
| 051 | 031 + 050 |
| 052 | 051 |

**BYOK operacional no Hosted:** **NÃO** — confirmado.

---

### Frente E — Edge Functions e secret

| Item | Estado | Evidência |
|------|--------|-----------|
| `ai-proxy` | **NÃO VERIFICADO** | Dashboard não informado nesta entrega |
| `ai-byok-credential` | **NÃO VERIFICADO** | Idem |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | **NÃO VERIFICADO** | Idem |

**Compatibilidade código local × Edges implantadas (hipótese):** se Edges antigas existirem sem migrations **050–052**, proxy pode **não** chamar `assert_student_ai_individual_access` ou rate BYOK — **DIVERGENTE** do repo atual (A29). **Confirmar versão no Dashboard** antes de qualquer teste.

**Checklist manual (responsável):**

- [ ] Edge `ai-proxy` — Presente / Ausente + data deploy  
- [ ] Edge `ai-byok-credential` — idem  
- [ ] Secret `AI_CREDENTIALS_ENCRYPTION_KEY` — PRESENTE / AUSENTE (sem valor)

---

### Frente F — Matriz de risco consolidada

| ID | Achado | Evidência | Risco | Impacto | Recomendação |
|----|--------|-----------|-------|---------|--------------|
| A35-01 | Pacote BYOK **030–052** ausente no Hosted | H4, H6 | **P0** | IA individual não implementada; app/Edges podem falhar ou comportamento legado | Janela controlada apply + deploy |
| A35-02 | `consume_b2c_*` / `academy_consume_usage` ausentes | H17 | **P1** | Consumo 016/025 não alinhado ao repo | Inventário billing antes de BYOK |
| A35-03 | `company_monthly_usage` ausente | H16 | **P2** | Multi-tenant usage incompleto | Não bloquear só BYOK; planejar ordem global |
| A35-04 | 18 tabelas sem RLS | H2 | **P2*** | Exposição **se** grants API | Executar A35 A2–A4 |
| A35-05 | `coupons` / `user_coupon_links` sem RLS vs repo **021** | H2 + migration local | **P1** | Cupons possivelmente legados | Confirmar grants; planejar 021 |
| A35-06 | `ai_usage` INSERT no cliente sem stack BYOK | Repo `aiMetricsService` | **P2*** | Métricas legado / vazamento agregado | A2; migrar tracking ou RLS |
| A35-07 | Edges BYOK / secret | Não informado | **P1** | Deploy impossível sem secret | Checklist E |
| A35-08 | View `companies_summary` | H14 | **P2** | Exposição B2B se grants amplos | C3/C4 |

\* Risco sobe para **P1** se A2 mostrar SELECT/INSERT/UPDATE para `authenticated` sem necessidade.

---

## E. Vulnerabilidades comprovadas

| # | Descrição | Evidência |
|---|-----------|-----------|
| 1 | **Não há** estrutura BYOK/consent/rate no Postgres do Hosted | H4, H6 (ausência explícita) |
| 2 | Estado **heterogêneo** billing: RPC antigas presentes (`apply_paid_recharge`, `redeem_master_code`), RPC **016/025** ausentes | H17, H16 |

**Não** classificadas como vulnerabilidade comprovada **sem A2:** leitura/escrita indevida nas 18 tabelas sem RLS.

---

## F. Riscos potenciais (exigem confirmação)

1. PostgREST permite leitura/escrita em `subscriptions`, `students`, `academies` para qualquer `authenticated`.  
2. INSERT cliente em `ai_usage` aceito pelo Postgres.  
3. `cakto_webhooks` legível por clientes.  
4. EXECUTE `anon` em SECURITY DEFINER sensível.  
5. Edge `ai-proxy` legada sem gates A24+.

---

## G. Pontos não verificáveis

- Privilégios TABLE por tabela (H19 só agregado).  
- Definições completas SECURITY DEFINER (H18 sem colar).  
- Lista de triggers (H13 sem colar).  
- Deploy e versão Edges; presença secret BYOK.  
- Comportamento runtime com usuários reais.

---

## H. Matriz BYOK (resumo)

Ver **Frente D** — **100% componentes 030–052 ausentes** no Hosted; **017** (`platform_admin_roles`) **presente**.

---

## I. Ordem recomendada para implantação futura (sem executar nesta fase)

1. **Backup** Dashboard / PITR confirmado (GO DBA).  
2. **Inventário complementar** SQL A35 **A2–B4**, **C1–C4**.  
3. **Decisão pacote:** mínimo BYOK: **030 → 031 → 050 → 051 → 052** (após confirmar **017** e trigger `users` compatível com **032** se necessário).  
4. **Secret** `AI_CREDENTIALS_ENCRYPTION_KEY` (novo valor, backup offline).  
5. **Deploy** `ai-byok-credential` + `ai-proxy` (versão repo A28+).  
6. **Smoke** com contas **controladas**; mocks Gemini; **sem** alunos reais.  
7. **Opcional em outra janela:** 016/025/021 para alinhar billing e RLS cupons.  
8. Auditoria READ-ONLY pós-apply (H4/H6/H7–B9).

**Não** aplicar **052** sem **051**; **não** aplicar **050** sem **030**.

---

## J. Plano de correção sugerido (não implementado)

| Prioridade | Ação |
|------------|------|
| P0 | Janela de manutenção + apply pacote BYOK + Edges + secret |
| P1 | Rodar A35 A2–A4; endurecer tabelas com grants indevidos (política alinhada a 010/021) |
| P1 | Confirmar Edges e remover/deploy versão com gates consent/BYOK |
| P2 | Reconciliar **016/025** com H17 ou documentar descontinuação de RPC |
| P2 | Revisar `companies_summary` grants + RLS `companies` |
| P3 | Harmonizar `search_path` em SECURITY DEFINER legado (`pg_catalog, public`) em fase posterior |

---

## K. Veredito final

| Classificação | **BLOQUEADO** (implantação BYOK e “pronto para produção IA individual”) |
|---------------|------------------------------------------------------------------------|

**APROVADO COM RESSALVAS** para **planejar** janela controlada: identidade do projeto confirmada, diagnóstico Hosted **atualizado** (BYOK ausente, billing parcial), SQL complementar pronto.

**Não** declarar sistema pronto para produção com BYOK nesta auditoria.

---

## 15. Declaração de encerramento

- Nenhuma migration aplicada.  
- Nenhum SQL de escrita no Hosted.  
- Nenhuma RPC de mutação executada.  
- Nenhuma Edge implantada; nenhum secret alterado.  
- Nenhuma chamada Gemini real.  
- Nenhum código funcional alterado.  
- Nenhum commit/push.  

*IA-A.3.5 — próxima etapa: executar `FASE_IA_A35_SUPABASE_READONLY.sql` (A2–C4), checklist Edges/secret, depois proposta formal de implantação com GO explícito.*