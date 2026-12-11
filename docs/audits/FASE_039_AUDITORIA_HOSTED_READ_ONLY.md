# FASE 039 — Auditoria READ-ONLY do Supabase Hosted e validação de compatibilidade

**Projeto:** FitCoach.IA  
**Data:** 2025-12-02  
**Ponto de partida:** [FASE_038_AUDITORIA_PRONTIDAO_ENTRADA_ACADEMIA.md](./FASE_038_AUDITORIA_PRONTIDAO_ENTRADA_ACADEMIA.md)  
**Status desta entrega:** **FASE 039 — AUDITORIA LOCAL CONCLUÍDA / VALIDAÇÃO HOSTED PENDENTE**

---

## Declaração final obrigatória

| Item | Situação |
|------|----------|
| Dados Hosted alterados | **Não** |
| Migrations aplicadas | **Não** |
| SQL de escrita executado | **Não** |
| RPCs mutáveis executadas | **Não** |
| Secrets solicitados ou expostos | **Não** |
| Deploy | **Não** |
| Commit / push | **Não** (git CLI indisponível neste ambiente) |
| Acesso comprovado ao Supabase Hosted pelo Cursor | **Não** |
| Evidências que dependem do proprietário | **Todas as consultas H-039-01 a H-039-12** em [docs/sql/FASE_039_HOSTED_READ_ONLY.sql](../sql/FASE_039_HOSTED_READ_ONLY.sql) |

Evidências da **Fase 024.10** sobre o Hosted são **históricas** (data ~2026-11-26) e **não** constituem estado atual — apenas contexto de risco até nova coleta.

**Não avançar para Fase 040 sem autorização expressa do proprietário.**

---

## 1. Resumo executivo

Esta fase consolidou o **inventário local** de migrations **017, 022, 022b, 023, 023b, 024, 025, 025b** (e dependências **013–016** para adesão/consumo legados), mapeou **consumidores** no app e preparou **12 blocos de SQL READ-ONLY** para o proprietário executar no SQL Editor do Supabase Hosted.

Sem resultados Hosted nesta rodada:

- **Nenhuma** classificação Local × Hosted pode ser fechada como **COMPATÍVEL** ou **INSEGURO** com evidência atual.
- O código local **espera** join code (022+), multi-vínculos (023), `link_staff` **3 argumentos** (025b), consumo por `p_company_id` (025/025b) e `platform_admin_roles` (017 recriado em 025).
- **Divergências prováveis** (a confirmar no Hosted): overloads antigos de `academy_consume_usage` / `verificar_limite_antes_uso` (016 = 3 params vs 025 = 4 params com `p_company_id`); `link_staff` 2-arg (025) vs 3-arg (025b); ausência de `join_code` / RPCs 022; tabela `invites` exposta (risco **histórico** 024.10).

**Recomendação imediata:** executar `FASE_039_HOSTED_READ_ONLY.sql` no Hosted, colar resultados (ou anexar export CSV) e **reabrir** a seção 6 deste relatório — ou produzir addendum **FASE 039.1** — antes de qualquer apply ou Fase 040 de implementação.

---

## 2. Escopo e limitações

- **READ-ONLY** no repositório: leitura de migrations, serviços, Edge Functions, documentação.
- **Proibido** nesta fase: apply SQL, mutações, correções de código.
- **Hosted:** zero conexão; comparação estrutural fica em **PENDENTE DE EVIDÊNCIA**.
- **Build/testes:** não executados nesta fase (não comprovam Hosted).
- **Git:** `git status` / `git diff` **não executados** — `git` ausente no PATH do shell do agente.

---

## 3. Evidências locais (comprováveis sem Hosted)

### 3.1 Arquitetura de onboarding (código)

| Fluxo | Camada local | Depende de Hosted |
|-------|--------------|-------------------|
| Join aluno | `joinCodeService`, `AcademyJoinPage` | `preview_company_join_code`, `redeem_company_join_code`, `companies.join_code` |
| Owner/admin | `masterCodeService` → `redeem_master_code` | RPC `023b` |
| Staff convite | `inviteService` → `link_staff_company_membership(p_company_id, p_role, p_invite_code)` | `025b` + tabela `invites` |
| Autorização UI | `platformAuthorizationService` → `get_platform_authorization_context` | `017` + extensão `025` |
| Vínculos | `userCompanyLinksService` → `get_user_company_links` | `023` |
| Consumo IA academia | `academiaLimitsService` | `verificar_limite_antes_uso(…, p_company_id)`, `academy_consume_usage(…, p_company_id)` |
| Provisionamento | `cakto-webhook` | `generate_master_code`, `generate_company_join_code`, INSERT `companies` |

### 3.2 Assinaturas RPC **esperadas pelo código TypeScript atual**

| RPC | Chamada local | Assinatura esperada (repo) |
|-----|---------------|----------------------------|
| `preview_company_join_code` | `joinCodeService` | `(p_code TEXT)` |
| `redeem_company_join_code` | `joinCodeService` | `(p_code TEXT)` |
| `get_user_company_links` | `userCompanyLinksService` | `()` |
| `link_staff_company_membership` | `inviteService` L210–216 | `(p_company_id UUID, p_role TEXT, p_invite_code TEXT)` — **025b** |
| `get_platform_authorization_context` | `platformAuthorizationService` | `()` → JSONB com memberships/licenses após **025** |
| `verificar_limite_antes_uso` | `academiaLimitsService` L57–62 | `(p_user_id UUID, p_tipo_uso TEXT, p_quantidade INT, p_company_id UUID)` |
| `academy_consume_usage` | `academiaLimitsService` L137–140 | `(p_tipo_uso TEXT, p_quantidade INT, p_company_id UUID)` |
| `redeem_master_code` | `masterCodeService` | `(p_code TEXT)` — corpo **023b** |
| `generate_master_code` | `companyService`, webhook | sem args (legado em `migration_criar_companies_licenses.sql`) |
| `redeem_academy_activation_code` | legado / stub **024** | `(p_code TEXT)` — app redireciona a join code |

**Conflito local documentado:** `025` introduz `link_staff` 2-arg e depois `025b` **DROP** + 3-arg — Hosted deve ter **apenas** a versão final se 025b aplicada integralmente.

---

## 4. Inventário das migrations (Entregável A)

| Recurso | Migration local | Objeto esperado | Arquivos consumidores | Situação local |
|---------|-----------------|-----------------|------------------------|----------------|
| Join code colunas | `022_join_code_shared_adhesion.sql` | `companies.join_code*`, `generate_company_join_code` | `cakto-webhook`, `joinCodeService` | **Implementado** |
| Privilégios join RPC | `022b_join_code_privilege_hardening.sql` | REVOKE anon, GRANT authenticated | `joinCodeService` | **Implementado** |
| Vagas / seat_role | `023_join_code_seat_role.sql` | `company_licenses.seat_role`, `redeem_company_join_code`, `get_user_company_links` | `joinCodeService`, `ActiveCompanyContext` | **Implementado** |
| Master só owner | `023b_redeem_master_owner_only.sql` | `redeem_master_code` | `masterCodeService` | **Implementado** |
| Deprecate 013 redeem | `024_deprecate_rpc_013_student_adhesion.sql` | stub `redeem_academy_activation_code` | `activationCodeService` | **Implementado** (stub) |
| `company_memberships` | `022` | tabela + UNIQUE(company_id,user_id) | redeem, master, staff | **Implementado** |
| `join_code_events/attempts` | `022` | auditoria + rate limit helpers | RPCs em `022` | **Implementado** |
| `company_monthly_usage` | `025_multi_tenant_usage_and_platform_links.sql` | tabela + RPC consumo 4-arg | `academiaLimitsService` | **Implementado** |
| `link_staff` + convite | `025b_remediation_multiacademy_security.sql` | 3-arg + valida `invites` | `inviteService` | **Implementado** |
| `get_platform_authorization_context` v2 | `025` (redefine) | inclui licenses/memberships | `platformAuthorizationService` | **Implementado** (sobrescreve `017`) |
| `platform_admin_roles` | `017_platform_authorization_foundation.sql` | tabela sem policy client | `platformAuthorizationService`, seed docs | **Implementado** |
| `company_licenses` base | `migration_criar_companies_licenses*.sql` (legado) + `012`/011 | tabela licenças | `companyService`, `companyStudentService` | **Parcial** — baseline fora da série 022–025 numerada |
| `invites` DDL | — | **Não** em 022–025b | `inviteService`, `ActivationSuccessPage` | **Referência apenas** (Hosted legado) |
| `revoke_expired_subscriptions` | `migration_revogar_acesso_automatico.sql` | função DEFINER | comentários cron | **Legado não numerado** |
| `generate_master_code` | legado companies migration | função | `companyService`, webhook | **Legado não numerado** |
| Adesão 013/014 | `013`, `014` | `redeem_academy_activation_code` completo | substituído por join no app | **Conflitante** com `024` stub |
| Consumo 016 | `016_usage_consumption_security.sql` | overload 3-arg consumo | substituído por `025` | **Conflitante** se Hosted só tiver 016 |

Legenda situação local: ver classificação na spec (implementado / parcial / referência / conflitante).

**Nenhuma** linha acima comprova apply no Hosted.

---

## 5. Consultas SQL preparadas

Arquivo único: [docs/sql/FASE_039_HOSTED_READ_ONLY.sql](../sql/FASE_039_HOSTED_READ_ONLY.sql)

| ID | Conteúdo |
|----|----------|
| H-039-01 | RPCs relevantes: assinatura, `prosecdef`, `proconfig`, owner, EXECUTE |
| H-039-02 | `companies`: colunas, constraints, índices, colunas críticas |
| H-039-03 | `company_memberships`: estrutura, RLS, policies, grants |
| H-039-04 | `company_licenses`: estrutura, RLS, `seat_role`, constraints |
| H-039-05 | `company_monthly_usage` |
| H-039-06 | `join_code_events`, `join_code_attempts` |
| H-039-07 | `invites` — RLS, policies, grants (foco anon/authenticated) |
| H-039-08 | `users` — RLS, policies, grants, colunas vínculo, policies com username |
| H-039-09 | `companies` — RLS, policies, grants |
| H-039-10 | `platform_admin_roles` |
| H-039-11 | Panorama SECURITY DEFINER (join, redeem, platform, consume) |
| H-039-12 | `user_subscriptions`, `academies`, etc. |

Última query opcional em `supabase_migrations.schema_migrations` pode retornar **42P01** — **registrar o erro** (evidência válida de ausência de catálogo).

---

## 6. Resultados Hosted recebidos

**Nenhum resultado fornecido nesta execução.**

Todas as linhas da comparação abaixo permanecem **PENDENTE DE EVIDÊNCIA**.

---

## 7. Comparação Local × Hosted (template — preencher após coleta)

| Objeto | Local | Hosted | Classificação |
|--------|-------|--------|---------------|
| `preview_company_join_code(TEXT)` | 022 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `redeem_company_join_code(TEXT)` | 023 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `companies.join_code` | 022 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `get_user_company_links()` | 023 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `link_staff_company_membership(uuid,text,text)` | 025b | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `academy_consume_usage(text,int,uuid)` | 025b | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `verificar_limite_antes_uso(uuid,text,int,uuid)` | 025 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `get_platform_authorization_context()` + memberships | 025 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `redeem_master_code` 023b | 023b | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `company_memberships` | 022 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `company_licenses.seat_role` | 023 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `company_monthly_usage` | 025 | _pendente_ | PENDENTE DE EVIDÊNCIA |
| `invites` RLS + grants | app usa INSERT | _pendente_ | PENDENTE (histórico: **INSEGURO** se B-04/B-05 ainda iguais) |
| `platform_admin_roles` | 017 | _pendente_ | PENDENTE DE EVIDÊNCIA |

---

## 8. Auditoria de RLS e Grants (Hosted pendente)

**Local (desenho alvo após 022–025b):**

- `company_memberships`: RLS on, SELECT authenticated, sem write client.
- `company_licenses`: sem INSERT/UPDATE client; SELECT authenticated.
- `join_code_*`: sem acesso client.
- `company_monthly_usage`: sem acesso client (service_role).
- `platform_admin_roles`: sem GRANT authenticated.
- `invites`: **deveria** ter RLS + write restrito; **DDL ausente** no repo numerado.

**Hosted:** aguardar H-039-03, 04, 06, 07, 08, 09, 10, 12.

---

## 9. Auditoria de RPCs e SECURITY DEFINER (Hosted pendente)

**Local:** funções críticas em `022`–`025b` usam `SET search_path = pg_catalog, public` (ou `public` em 017) e `REVOKE … FROM PUBLIC` nas versões recentes.

**Verificar no Hosted (H-039-01, H-039-11):**

- EXECUTE concedido a `anon` em preview/redeem/join.
- `revoke_expired_subscriptions` com EXECUTE PUBLIC (legado).
- Overload duplicado de `link_staff` ou `academy_consume_usage`.

---

## 10. Auditoria de `invites` (Hosted pendente)

**Local:**

- `createInvite` — INSERT direto (`inviteService` L68–77).
- Staff — RPC `link_staff` valida convite (`025b`).
- Aluno — fluxo descontinuado; join code.

**Hosted histórico (024.10, não atual):** RLS desabilitado, grants completos a anon/authenticated — **se ainda vigente = BLOQUEADOR**.

Aguardar **H-039-07**.

---

## 11. Auditoria de `platform_admin_roles` (Hosted pendente)

**Local 017:** tabela com RLS, sem policies para authenticated; escrita via `grant_platform_role_service` (service_role).

**App:** `get_platform_authorization_context` fail-closed.

Aguardar **H-039-10** + confirmação de seed de super admins (ação humana, sem UUIDs neste relatório).

---

## 12. Matriz de prontidão do onboarding (atualizada)

Legenda Hosted: **PE** = Pendente evidência | **H** = hipótese a partir de 024.10 (não estado atual).

| Etapa Fase 038 | Local | Hosted | Prontidão |
|----------------|-------|--------|-----------|
| Painel Master cadastra academia | Ausente UI | PE | **Não** |
| Provisionamento | Webhook + `createCompany` | PE | **Indeterminado** |
| Convite Auth admin | Ausente | PE | **Não** |
| Join code aluno | Implementado | PE (H: ausente) | **Indeterminado** |
| Multi-vínculo aluno | 023 + UI | PE | **Indeterminado** |
| Vagas backend | 023 redeem | PE | **Indeterminado** |
| Super Admin RPC | 017/025 | PE | **Indeterminado** |

---

## 13. Matriz de riscos (Etapa D)

| Requisito | Evidência local | Evidência Hosted | Situação | Risco |
|-----------|-------------------|------------------|----------|-------|
| Cadastro manual Master | UI ausente | PE | Gap produto | **ALTO** |
| Identidade individual admin | Supabase Auth signup | PE | Parcial | **MÉDIO** |
| Convite Auth por e-mail | Ausente | PE | Ausente | **CRÍTICO** |
| Confirmação identidade | Config Auth externa | PE | NÃO AVALIADO | **MÉDIO** |
| Senha pelo administrador | Signup | PE | Parcial | **MÉDIO** |
| Recuperação senha Auth | IndexedDB na LoginPage | PE | Divergente | **CRÍTICO** |
| Geração join code | 022 RPC | PE | NÃO AVALIADO | **ALTO** |
| Preview join code | `joinCodeService` | PE | NÃO AVALIADO | **ALTO** |
| Redeem join code | `AcademyJoinPage` | PE | NÃO AVALIADO | **ALTO** |
| Vínculos múltiplos aluno | 023 + links RPC | PE | NÃO AVALIADO | **ALTO** |
| Vínculo staff | 025b + invites | PE (H: invites exposto) | NÃO AVALIADO | **CRÍTICO** |
| Controle vagas | RPC 023 | PE | NÃO AVALIADO | **ALTO** |
| Validação assinatura empresa | redeem + companies fields | PE | NÃO AVALIADO | **ALTO** |
| Isolamento multi-tenant | RPC + RLS desenho | PE | NÃO AVALIADO | **CRÍTICO** |
| Abuso join code | attempts/events 022 | PE | NÃO AVALIADO | **MÉDIO** |
| Tabelas críticas | migrations | PE | NÃO AVALIADO | **CRÍTICO** |
| Super Admin | 017 | PE | NÃO AVALIADO | **ALTO** |

---

## 14. Plano de correções recomendado (sem implementação — Etapa E)

### Bloqueadores de segurança (prioridade antes de go-live)

| ID | Evidência | Componente | Correção recomendada | Tipo |
|----|-----------|------------|----------------------|------|
| S-039-01 | Hipótese 024.10 `invites` | Postgres Hosted | RLS + revogar DML anon/authenticated; staff só via RPC | Migration Hosted |
| S-039-02 | Fase 038 forgot password | `LoginPage` + Auth | `resetPasswordForEmail` | Código + config Auth |
| S-039-03 | EXECUTE anon em RPCs join | 022b | Reexecutar hardening; validar H-039-01 | Migration / grant |

### Bloqueadores de onboarding

| ID | Evidência | Correção | Tipo |
|----|-----------|----------|------|
| O-039-01 | Fase 038 | Painel Master provisionamento (Edge + service) | Código |
| O-039-02 | Ausente | Convite admin Supabase Auth | Edge + código |
| O-039-03 | PE | Apply staging 022→025b ordenado | Migration Hosted |

### Divergências schema/RPC (confirmar com H-039)

| ID | Hipótese | Ação |
|----|----------|------|
| D-039-01 | Hosted só 016 consumo | Apply 025/025b ou shim overload |
| D-039-02 | `link_staff` 2-arg | Apply 025b |
| D-039-03 | Sem `join_code` coluna | Apply 022 |

### Multi-tenant

| ID | Ação |
|----|------|
| M-039-01 | Validar `get_user_company_links` no Hosted |
| M-039-02 | Reduzir SELECT direto `companies` no client onde RLS fraco |

### Como validar pós-correção (futuro)

1. Reexecutar `FASE_039_HOSTED_READ_ONLY.sql`.  
2. Testes em staging: redeem join (2 alunos, última vaga), staff 3-arg, consume com `p_company_id`.  
3. Pentest controlado em `invites` (deve falhar sem RPC).

---

## 15. Pendências de evidência

1. Executar **H-039-01 … H-039-12** no SQL Editor e anexar resultados ao chat ou `docs/audits/FASE_039_HOSTED_RESULTADOS.md` (criação opcional pelo proprietário).
2. Reexecutar consultas **B-04/B-05** de `invites` se ainda não houver data pós-dez/2025.
3. Confirmar ordem real de apply (não confiar em `schema_migrations` se 42P01).
4. Registrar se `revoke_expired_subscriptions` existe com EXECUTE PUBLIC.

---

## PARTE 2 — Validação Hosted pendente (instruções ao proprietário)

1. Abrir Supabase Dashboard → SQL Editor → projeto **produção** ou **staging** (preferir staging).
2. Executar cada seção de [FASE_039_HOSTED_READ_ONLY.sql](../sql/FASE_039_HOSTED_READ_ONLY.sql) separadamente.
3. Exportar resultado (copiar grid ou CSV).
4. Enviar ao assistente com rótulo `H-039-0X` por bloco.
5. **Não** executar RPCs de negócio nem INSERT de teste.

Sem esses resultados **não** concluir compatibilidade ou segurança do Hosted.

---

## 16. Conclusão e próxima fase recomendada

| Item | Conclusão |
|------|-----------|
| Inventário local | **Concluído** neste documento |
| SQL READ-ONLY | **Concluído** em `docs/sql/FASE_039_HOSTED_READ_ONLY.sql` |
| Comparação Hosted | **Pendente** |
| Riscos | Classificados com **NÃO AVALIADO** onde falta Hosted |

**Próxima fase recomendada (após autorização):** **Fase 039.1 — Consolidação dos resultados Hosted** (somente análise e atualização deste relatório; ainda sem apply/código), **ou** autorização explícita para **Fase 040** de remediação planejada na Fase 038/039.

**Não iniciar Fase 040 de implementação nesta entrega.**

---

## Arquivos consultados (amostra)

`supabase/migrations/017_platform_authorization_foundation.sql`, `022_join_code_shared_adhesion.sql`, `022b_join_code_privilege_hardening.sql`, `023_join_code_seat_role.sql`, `023b_redeem_master_owner_only.sql`, `024_deprecate_rpc_013_student_adhesion.sql`, `025_multi_tenant_usage_and_platform_links.sql`, `025b_remediation_multiacademy_security.sql`, `013_academy_activation_security.sql`, `016_usage_consumption_security.sql`, `supabase/migration_revogar_acesso_automatico.sql`, `services/joinCodeService.ts`, `services/inviteService.ts`, `services/academiaLimitsService.ts`, `services/platformAuthorizationService.ts`, `services/companyService.ts`, `services/masterCodeService.ts`, `supabase/functions/cakto-webhook/index.ts`, `docs/audits/FASE_038_AUDITORIA_PRONTIDAO_ENTRADA_ACADEMIA.md`, `docs/audits/FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md`.

## Arquivos criados nesta fase

| Arquivo | Finalidade |
|---------|------------|
| `docs/audits/FASE_039_AUDITORIA_HOSTED_READ_ONLY.md` | Relatório Fase 039 |
| `docs/sql/FASE_039_HOSTED_READ_ONLY.sql` | Consultas H-039-01–12 |

Nenhum outro arquivo do projeto foi alterado.