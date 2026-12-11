# FASE 024.6.4 — Auditoria final independente e fechamento multiacademia

**Projeto:** FitCoach.IA  
**Referências:** 024.6 → 024.6.3  
**Data:** 2026-11-24  
**Modo:** READ-ONLY — **nenhum arquivo de código alterado nesta fase**  
**Hosted:** **não consultado**; somente evidências documentadas do usuário (C4.2, Apêndice A pendente)

---

## Resultado geral

| Veredicto | **REPROVADO** |
|-----------|----------------|
| Adesão única (`join_code`) no **repositório** | **APROVADO COM RESSALVAS** — P0 024.6.3 aplicado no TS/SQL local |
| **Etapa E — multiacademia** | **REPROVADO** — guards e limites ainda em campos singulares; `get_user_company_links` **não integrado** ao app |
| Apply migrations 022–023b no Hosted | **BLOQUEADO** — C.02/C.05/C.08 **NÃO VERIFICADOS** |
| Produção | **NÃO APROVADO** |

**Motivo do REPROVADO global:** a fase pede fechamento multiacademia; critério §5 (“enquanto existirem guards com vínculo singular”) **não atendido**.

---

## 1. Migrations e segurança (022 → 023b)

### 1.1 Ordem e dependências

| Ordem | Arquivo | Dependência | Avaliação |
|-------|---------|-------------|-----------|
| 13 | `022_join_code_shared_adhesion.sql` | `companies`, `company_licenses`, 019+ trigger | **REPOSITÓRIO** — coerente com `MIGRATIONS_BILLING_ORDER.md` |
| 14 | `022b_join_code_privilege_hardening.sql` | Funções 022 existentes | **COMPATÍVEL** — `DO` idempotente |
| 15 | `023_join_code_seat_role.sql` | 022 + `unique_user_company` | **COMPATÍVEL** repo |
| 16 | `023b_redeem_master_owner_only.sql` | `company_memberships` (022), 023 | **COMPATÍVEL** repo |

**Hosted:** ordem 010–019 aplicada **NÃO VERIFICADA** — risco se 019 ausente ao recriar trigger na 022.

### 1.2 Idempotência e rollback

| Item | Evidência | Nota |
|------|-----------|------|
| `ADD COLUMN IF NOT EXISTS join_code` | 022 | OK |
| `022b` REVOKE em loop | `pg_proc` | Reexecutável |
| `023` `seat_role` | `UPDATE … WHERE NULL` + `SET NOT NULL` | Reexecução: coluna já existe → skip parcial OK |
| `023` recria `redeem_company_join_code` inteira | Substitui 022 | Rollback exige script manual / backup |
| `023b` substitui `redeem_master_code` | Quebra contrato 011 aluno | Intencional; rollback = restaurar 011/012 |

### 1.3 SECURITY DEFINER / search_path

| Objeto | search_path | auth.uid() |
|--------|-------------|------------|
| RPCs join (022/023) | `pg_catalog, public` | Sim |
| `redeem_master_code` (023b) | `pg_catalog, public` | Sim |
| `get_user_company_links` | `pg_catalog, public` | Sim |

### 1.4 REVOKE EXECUTE (022b)

| Função | Cliente | Evidência |
|--------|---------|-----------|
| Helpers join (`normalize_join_code`, …) | REVOKE anon/authenticated | `022b` L26–35 |
| `get_active_licenses_count` | REVOKE anon/authenticated | `022b` L88–99 |
| RPCs join públicas | GRANT authenticated | `022b` L39–88 |

**Lacuna:** `validate_master_code` permanece GRANT authenticated (heranço 011/021) — aceitável para claim owner; não deve ser usado para aluno no app.

### 1.5 RLS / `company_licenses`

| Item | 023 | Hosted |
|------|-----|--------|
| REVOKE INSERT/UPDATE/DELETE cliente | L68–75 | **NÃO VERIFICADO** (C.05) |
| Políticas legadas SELECT | `migration_criar_companies_licenses.sql` | **NÃO VERIFICADO** |

---

## 2. Análise `seat_role`

### 2.1 Comportamento da migration 023

```11:13:supabase/migrations/023_join_code_seat_role.sql
UPDATE public.company_licenses
SET seat_role = 'student'
WHERE seat_role IS NULL;
```

| Pergunta | Resposta |
|----------|----------|
| Default `'student'` classifica registros antigos? | **Sim** — todas as linhas NULL viram `'student'`. |
| Isso resolve classificação correta? | **Não necessariamente** — licenças legadas de staff/admin (ex. `redeem_master` aluno antigo ou admins com linha fantasma) continuam contando como vaga. |
| Efeito na contagem | **Conservador** — tende a **supercontar** uso e **não liberar** vagas indevidamente. |
| Risco oposto (liberar vagas) | Baixo até backfill; risco alto seria marcar staff como `student` ausente — o default faz o contrário. |
| Backfill indispensável antes de “contagem definitiva”? | **Sim** para justiça comercial precisa; **não** para segurança de capacidade (default é mais restritivo). |
| Novas inserções legadas | `redeem_master` 023b **não** insere licença aluno; join insere `seat_role='student'`. INSERT cliente bloqueado. |

**Conclusão:** não presumir backfill resolvido; **planejar script pós-C.02** antes de auditoria comercial fina. Contagem operacional segura para “não passar do `max_licenses`” permanece **aceitável** com ressalva de falso esgotamento.

---

## 3. Auditoria de adesão (evidências REPOSITÓRIO)

| # | Afirmativa | Status | Evidência |
|---|------------|--------|-----------|
| 1 | Nova adesão aluno **companies** via `redeem_company_join_code` | **SIM** (fluxo desenhado) | `AcademyJoinPage` → `joinCodeService.ts` L100; signup sem master |
| 2 | Bypass `master_code` aluno | **MITIGADO** | `LoginPage.tsx` sem `linkUserToCompanyByMasterCode`; `023b` L44–48 `use_join_code` |
| 3 | Bypass cupom → licença academia | **NÃO** (adesão) | Cupom `applyCouponToUser` — plano B2C; `LandingPage`/`LoginPage` rejeitam `FC-` |
| 4 | `acceptInvite` aluno | **BLOQUEADO** | `inviteService.ts` L145–149 |
| 5 | `addCompanyLicense` | **BLOQUEADO** | `companyService.ts` L261–265 retorno fixo |
| 6 | PT invite | **PRESERVADO** | `StudentManagementPage.tsx` L1204+ `createInvite(..., 'personal')` |
| 7 | Owner/master claim | **PRESERVADO** | `masterCodeService.ts` → `redeem_master_code` (023b admin only) |
| 8 | RPC 013 adesão paralela | **BYPASS LEGADO ATIVO** | `ActivationScreen.tsx` L30; `activationCodeService.ts` L76; `supabaseService` L1104–1105 (não-cupom, não-FC-) |
| 9 | `validateMasterCode` ainda exportado | **Superfície residual** | `masterCodeService.ts` L27 — sem callers TS no signup pós-024.6.3 |

**Ressalva crítica:** bypass **#8** permanece para modelo `academy_subscriptions` / `student_academy_links` — não é adesão `company_licenses`, mas é **adesão aluno paralela** ao produto multiacademia unificado.

**Pré-condição:** sem apply 022–023b no banco, `redeem_company_join_code` **não existe** no Hosted — fluxo join **quebrado** em prod até migration.

---

## 4. Etapa E — diagnóstico multiacademia (prioridade)

### 4.1 `get_user_company_links` / `userCompanyLinksService`

| Item | Estado |
|------|--------|
| RPC definida | `023_join_code_seat_role.sql` L210–257 |
| Serviço TS | `services/userCompanyLinksService.ts` |
| **Uso no app (pages/hooks/layout)** | **NENHUM** — apenas teste Jest |
| `userHasCompanyAccess` | Não referenciado fora do teste |

**Conclusão:** infraestrutura multi-vínculo **criada** mas **não adotada** — etapa E **incompleta**.

### 4.2 SQL — última academia vs múltiplas

| Comportamento | Evidência |
|---------------|-----------|
| Segunda licença em outra `company_id` | Permitido — `unique_user_company` (repo) |
| `users.academias_id` | Atualizado para **última** redeem (`023` L176) |
| `gym_id` / `academy_id` | `COALESCE` — **não sobrescreve** se já setado (`023` L174–175) |
| Risco | Aluno em A e B: `academias_id`=B, `gym_id` ainda A → **dessincronia** |

### 4.3 Matriz de guards e campos singulares

| Arquivo | Função / contexto | Campo | Risco multi-academia | Comportamento atual | Esperado | Correção recomendada | Teste |
|---------|-------------------|-------|----------------------|---------------------|----------|----------------------|-------|
| `academiaLimitsService.ts` | `obterLimitesAcademia` L209–223 | `academias_id` | Limites só da academia “última” | SELECT único | Limites por academia **ativa na sessão** | Parâmetro `companyId` + `getUserCompanyLinks` | Aluno A+B alterna contexto |
| `academiaLimitsService.ts` | `alunoPertenceAcademiaAtiva` L259–268 | `academias_id` + join companies | Ignora segunda licença | boolean único | `EXISTS` licença ativa em qualquer company | Usar RPC links | 2 academias ativas |
| `supabase/migrations/016_usage_consumption_security.sql` | consumo IA academia | `academias_id` | Consumo atribuído a um tenant | RPC server | Consumo por company selecionada | Migration/RPC consumo | IA em 2 gyms |
| `platformAuthorizationService.ts` | `refreshPlatformAuthorization` | `gym_id`, `academy_id`, `gym_role` | Contexto único | RPC `get_platform_authorization_context` | Incluir memberships múltiplas | Estender RPC 017 + app | Autorização por company |
| `subscriptionValidationMiddleware.ts` | validação L135–157 | `gym_id` | Valida só um gym | `validateGymSubscription(gym_id)` | Validar todas ou ativa | Refatorar middleware | 2 assinaturas |
| `gymApiKeyService.ts` | admin API L213–219 | `gym_id`, `gym_role` | Admin de A não opera B | único gym_id | Membership admin por company | `assert_company_join_owner_or_admin` pattern | API key tenant |
| `gymSubscriptionService.ts` | listagens L286–288, L404–406 | `gym_id` | Lista admins por gym singular | SQL users | companies.owner_id + memberships | Query memberships | Multi admin |
| `inviteService.ts` | `acceptInvite` personal L173–181 | `academy_id` | PT bloqueado se academy_id ≠ novo | throw (exceto ramo personal) | membership sem sobrescrever primário errado | membership row + cache opcional | PT 2 academias |
| `studentManagementService.ts` | `getAllStudents(gymId)` L272+ | `gymId` arg | Admin só vê alunos de um id | filtro gym | Escopo explícito por company | UI seletor academia ativa | Admin 2 gyms |
| `StudentManagementPage.tsx` | `getGymId()` L155–157 | `currentUser.gymId` | Painel preso a academia primária | helper singular | Seletor + links | Integrar `getUserCompanyLinks` | Troca academia ativa |
| `preconfiguredWorkoutService.ts` | persistência L23, L126 | `gym_id` | Treinos isolados por um gym | eq gym_id | Treino por company + permissão | Coluna/context company | Histórico cross-gym |
| `aiMetricsService.ts` | métricas L321 | `academy_id` | Métricas um tenant | eq academy_id | Agregar por licença | Refatorar queries | Métricas 2 academias |
| `TrainerWorkoutPage.tsx` | L138 | `gym_id` | Atribuição um gym | user.gymId | Contexto ativo | State “academia ativa” | PT multi |
| `LoginPage.tsx` / `UserContext` | perfil carregado | `academyId`, `gymId` mapeados | Cache singular na sessão | `supabaseService` L365–368 | Hidratar links | UserContext + selector | Login multi |

### 4.4 Índices / constraints multi-tenant

| Mecanismo | Efeito | Evidência |
|-----------|--------|-----------|
| `unique_user_company` | Multi-company **permitido** | repo migration companies |
| `idx_student_academy_one_active` (013) | **Um** vínculo 013 ativo | `013` L48–50 — **conflita** com multi modelo 013 |
| `academias_id` tipo | `003` UUID; redeem faz `::text` | Possível inconsistência tipo app **INFERÊNCIA** |

### 4.5 Critério §5

**Guards com campo singular ainda autorizam ou negam acesso incorretamente** → **Etapa E NÃO CONCLUÍDA**.

---

## 5. Bypasses remanescentes

| ID | Bypass | Severidade | Mitigação atual |
|----|--------|------------|-----------------|
| B-013 | `redeem_academy_activation_code` | **Alta** (outro modelo) | Documentado legado; não desligado |
| B-UI | Signup `registerWithInvite` + código não-cupom | **Média** | 013 se código academia legado |
| B-DB | Hosted sem 023b | **Crítica** até apply | `redeem_master` 011 ainda efetivo no Hosted |
| B-RPC | Cupom plano “academy” no B2C | **Baixa** adesão | Não cria `company_licenses` típico |
| B-LOG | Cakto manual L1163 loga `master_code` | **Baixa** | Console servidor, não payments |

---

## 6. Testes (17 casos join-related)

### 6.1 Executados (unitários, mock)

| Suite | Casos | Cobertura real |
|-------|-------|----------------|
| `joinCodeService.test.ts` | 7 | Preview/redeem mock; não multi |
| `activationCodeService.test.ts` | 5+ | FC- block; 013 mock |
| `userCompanyLinksService.test.ts` | 2 | Mapeamento RPC mock |
| `joinCodeUtils.test.ts` | 2 | Prefixo FC- |

**Total relatado 024.6.3:** 17 **PASS** (reexecução não repetida nesta fase — **DOCUMENTAÇÃO**).

### 6.2 Lacunas (§6 pedido)

| Cenário | Coberto? |
|---------|----------|
| Aluno duas academias | **Não** |
| Aluno + PT | **Não** |
| Sem vínculo / revogado | **Parcial** (join errors mock) |
| Dados outra academia | **Não** |
| Professor multi-academia | **Não** |
| PT tenant independente | **Não** |
| Academia ativa switch | **Não** |
| Vagas / seat_role | **Não** (SQL) |
| Concorrência última vaga | **NÃO EXECUTADO** (`supabase/tests/join_code_concurrency_last_seat.sql`) |
| Rotação/revogação SQL | **Não** |
| `get_user_company_links` integração | **Não** |

---

## 7. Cakto e Stripe

| Item | Evidência | Status |
|------|-----------|--------|
| `join_code` provisionado | `cakto-webhook/index.ts` L414–433 | **IMPLEMENTADO** repo |
| Sem invite aluno | L455 comentário | **IMPLEMENTADO** |
| Idempotência `cakto_webhooks` | Padrão existente L130+ | **PRESERVADO** |
| Payments/invoices metadata | L468–472, L491–494 `has_join_code` | **SEM master_code** no metadata principal |
| `master_code` em row `companies` + e-mail | L393, L505+ | **OK** (owner) |
| Log empresa manual L1163 | Ainda imprime master | **Média** — não é PII join |
| Stripe | Sem diff 024.6.3 | **PRESERVADO** |
| Deploy webhook | Não realizado | **NÃO VERIFICADO** e2e |

---

## 8. Hosted (sem consulta remota)

| Objeto / consulta | Classificação |
|-------------------|---------------|
| Cupons CRUD anon (C4.2) | **INCOMPATÍVEL** com endurecimento 021 até apply |
| Colunas gate users/coupons | **CONFIRMADA** (C4.2.2 usuário) |
| `companies.join_code`, `seat_role` | **NÃO VERIFICADO** — **C.02** |
| Privilégios `company_licenses` | **NÃO VERIFICADO** — **C.05** |
| `payment_status` distribuição | **NÃO VERIFICADO** — **C.08** |
| Trigger 019 / 022 | **NÃO VERIFICADO** — **C.09** |
| Migrations 022–023b aplicadas | **NÃO VERIFICADO** — objetos ausentes esperados |
| `validate_master_code` anon | **INCOMPATÍVEL** com 022 local até apply |

**Consultas ainda necessárias:** C.02, C.04, C.05, C.07, C.08, C.09, C.12 (`unique_user_company`), pós-apply checagem EXEC helpers.

---

## 9. Riscos para produção

1. Apply 022–023b sem staging + concorrência SQL.  
2. Multi-academia **incorreta** em limites IA e gestão alunos.  
3. Coexistência 013 + companies — dois FSOT de vínculo.  
4. `seat_role` default — academias com licenças staff legadas podem ver “sem vagas” cedo.  
5. `get_user_company_links` morto — investimento SQL sem benefício UX.  
6. Webhook/repo divergentes do Hosted atual.

---

## 10. Plano de correção final (pós-024.6.4)

### P0 — antes de Hosted staging

1. Desligar ou cercar **013** para novos tenants `companies` (feature flag + copy em `ActivationScreen`).  
2. Integrar **`getUserCompanyLinks`** em `UserContext` + seletor “academia ativa”.  
3. Refatorar **`academiaLimitsService`** e consumo **016** para `companyId` ativo.  
4. Backfill **`seat_role`** script documentado pós-C.02.  
5. Testes: multi-academia + concorrência SQL em staging.

### P1

6. `platformAuthorizationService` / `ProtectedFeature` usam links.  
7. `StudentManagementPage` / `studentManagementService` escopo por company selecionada.  
8. Treinos (`preconfiguredWorkoutService`, `TrainerWorkoutPage`) isolamento por vínculo.  
9. Remover log `master_code` em webhook manual (hardening).

### P2

10. Unificar ou sunset `student_academy_links` com migração dados.  
11. Anti-enumeração preview join (024.6.1 M-04).

---

## 11. Arquivos que precisam de correção (Etapa E)

| Prioridade | Arquivos |
|------------|----------|
| P0 | `context/UserContext.tsx`, `services/academiaLimitsService.ts`, `pages/StudentManagementPage.tsx`, `ActivationScreen.tsx` (copy/flag) |
| P1 | `services/platformAuthorizationService.ts`, `services/subscriptionValidationMiddleware.ts`, `services/studentManagementService.ts`, `services/preconfiguredWorkoutService.ts`, `pages/TrainerWorkoutPage.tsx`, `hooks/usePlatformAuthorization.ts` |
| P2 | `services/aiMetricsService.ts`, `services/gymSubscriptionService.ts`, `supabase/migrations/016_usage_consumption_security.sql` (ou 024+) |

---

## 12. Registro da fase

| Item | Valor |
|------|--------|
| Documento criado | `docs/FASE_024_6_4_AUDITORIA_FINAL_JOIN_CODE_MULTIACADEMIA.md` |
| Código alterado | **Nenhum** |
| Conclusão | **REPROVADO** (multiacademia + Hosted + bypass 013) |

---

**Fim — FASE 024.6.4**