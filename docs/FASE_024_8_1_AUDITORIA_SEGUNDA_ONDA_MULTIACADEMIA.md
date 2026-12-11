# FASE 024.8.1 — Auditoria da segunda onda multiacademia

**Projeto:** FitCoach.IA  
**Tipo:** Auditoria técnica independente — **READ-ONLY** (nenhum código ou migration alterado)  
**Referências:** `FASE_024_6_4`, `FASE_024_7`, `MIGRATIONS_BILLING_ORDER.md`  
**Data:** 2026-11-24  
**Hosted:** **não consultado**

---

## A. Resumo executivo

| Métrica | Valor |
|---------|-------|
| Arquivos examinados (amostra direta) | **70** (57 `*.ts`/`*.tsx` do app + 7 migrations 013–024 + 3 relatórios obrigatórios + serviços auxiliares) |
| Ocorrências brutas de campos singulares no app (`*.ts`/`*.tsx`) | **~430** correspondências (`rg` no repositório raiz, excl. `openGym-main/`) |
| Ocorrências **relevantes** para multi-tenant (autorização/isolamento/consumo) | **~95** pontos classificados neste relatório |
| Integração `useActiveCompany` / links | **5 arquivos** apenas |
| Principais riscos | Consumo IA atrelado a `users.academias_id` (016); autorização plataforma singular (017); gestão de alunos em IndexedDB; RPC 013 no Hosted se 024 não aplicada |
| **Veredicto (prontidão multiacademia)** | **REPROVADO** |
| **Veredicto (qualidade da auditoria)** | Entrega completa conforme escopo 024.8.1 |

A Fase 024.7 introduziu contexto de tenant e bloqueio cliente da RPC 013, mas **a maior parte do app continua derivando papel, filtros e consumo de colunas singulares em `users`**. O modelo de vínculos (`get_user_company_links`, `company_licenses`, `company_memberships`) **não é a fonte de autorização** na segunda onda pendente.

---

## B. Inventário de referências

Contagem por campo no **código aplicativo** (`services/`, `pages/`, `hooks/`, `components/`, `App.tsx`, `context/`, sem `openGym-main/` nem SQL legado em `docs/`).

| Campo / mecanismo | Ocorrências app (`*.ts`/`*.tsx`) | Autorização (A) | Isolamento (B) | Contexto (C) | Consumo (D) | Exibição (E) | Compat. (F) | Teste (H) |
|-------------------|-----------------------------------|-----------------|----------------|--------------|-------------|--------------|-------------|-----------|
| `gym_id` / `gymId` | ~161 (services) + ~100 (pages) + dispersos | Alta | Alta | Média | Baixa | Média | Alta | Baixa |
| `academy_id` / `academyId` | ~50 | Média | Média | Média | Baixa | Média | Alta | Baixa |
| `academias_id` | ~2 TS (`inviteService`); **8** na migration **016** | Baixa TS | — | — | **Crítica SQL** | — | Alta SQL | Mock 016 |
| `gym_role` / `gymRole` | ~80 | Alta | Média | Média | Baixa | Média | Alta | Alguns testes |
| `tenant_role` / `tenantRole` | ~35 | Alta (`App.tsx`) | Média | — | — | Média | Alta | — |
| `is_gym_managed` | ~15 | Baixa | — | — | — | Baixa | Alta | — |
| `get_user_company_links` / `userCompanyLinksService` | Serviço + contexto + 2 consumidores de limites | Parcial | Parcial | **Sim (5 telas)** | Indireto | — | — | 4 testes mock |
| `tenantGymId` / `activeCompanyId` | 3 páginas + seletor | Parcial staff | Parcial | Sim | Não ligado ao RPC 016 | — | Fallback `gymId` em Trainer | — |
| `academy_consume_usage` | `academiaLimitsService.ts` L115 | — | — | — | **Singular DB** | — | — | 1 teste mock |
| `get_platform_authorization_context` | `platformAuthorizationService` | **Singular** | — | — | — | — | — | Testes mock |
| `get_student_academy_access` | `academyAccessService` | Modelo 013 (1 vínculo) | — | — | — | Assinatura | Legado | Testes mock |

**Nota:** Leituras de `gymId` em tipos, mapeamento de perfil (`supabaseService`) ou testes foram classificadas F/H quando não decidem acesso sozinhas.

---

## C. Matriz de serviços

| Serviço | Fonte de tenant hoje | Usa `get_user_company_links`? | Multi-academia | Situação pós-024.7 |
|---------|----------------------|-------------------------------|----------------|---------------------|
| `userCompanyLinksService` | RPC 023 | N/A (fonte) | Modelo correto | **OK** (não adotado globalmente) |
| `ActiveCompanyContext` | RPC + `sessionStorage` | Sim | Alternância validada | **Parcial** (5 consumidores) |
| `platformAuthorizationService` | RPC 017 → `users.gym_id`, `gym_role` | Não | Não | **Pendente** |
| `usePermissions` / `permissionsService` | `user.gymRole` + RPC plataforma | Não | Não | **Pendente** |
| `studentManagementService` | Parâmetro `gymId` → IndexedDB | Não | Um gym por chamada | **Pendente / divergente** |
| `databaseService` (`getStudentsByGymId`) | Filtro `gymId` local IDB | Não | Singular | **Pendente** |
| `preconfiguredWorkoutService` | `gym_id` em INSERT/SELECT | Não | Por gym singular | **Pendente** |
| `academiaLimitsService` | `companyId` em limites; RPC 016 sem `companyId` | Parcial | Leitura multi; **consumo singular** | **Parcial** |
| `novoAiAccessService` | `companyId` opcional; default `links[0]` | Parcial | UI pode desalinhar do débito | **Parcial** |
| `subscriptionValidationMiddleware` | `users.gym_id` | Não | Um gym | **Pendente** |
| `gymApiKeyService` | `users.gym_id` + `gym_role` | Não | Admin de um gym | **Pendente** |
| `gymSubscriptionService` | `gym_id` em queries | Não | Singular | **Pendente** |
| `aiMetricsService` | `users.academy_id` + `tenant_role` | Não | Agregação errada multi | **Pendente** |
| `inviteService` | `academy_id` UPDATE cliente | Não | Bloqueia 2ª academia (não-personal) | **P1** (staff) |
| `academyAccessService` | RPC 014 (modelo 013) | Não | Um vínculo | **Legado F** |
| `activationCodeService` | Descontinuado no cliente | Não | N/A | **OK cliente** |
| `geminiService` / `gymApiKeyService` | `gymId` do perfil | Não | Chave API um gym | **P2** |
| `auditService` | `gym_id` em logs | Não | Métricas | **P3** |

---

## D. Auditoria dos guards

### D.1 Roteamento e papel (`App.tsx`)

| Local | Mecanismo | Categoria | Risco |
|-------|-----------|-----------|-------|
| L673–677 | `tenantRole === 'student' && academyId` **ou** `gymRole === 'student' && gymId` | A | Aluno multi: `academy_id` pode ser COALESCE antigo (023 L178) enquanto licença ativa está em outra company |
| L730, L832–850 | Enquete / fluxos condicionados a `academyId` singular | A/E | Aluno segunda academia pode ser tratado como B2C |
| Guards de trial/paywall | `accountType`, campos perfil | A | Não consultam links |

**Fonte de autorização:** perfil `User` hidratado de `users` (`supabaseService`), **não** `ActiveCompanyContext`.

### D.2 `usePermissions` + `usePlatformAuthorization`

```34:40:hooks/usePermissions.ts
    const isGymAdmin =
        platformAuth.platformKnown &&
        (platformAuth.isGymAdmin || platformAuth.isPlatformSuperAdmin);
    ...
    const isTrainer = user.gymRole === 'trainer';
```

| Aspecto | Achado |
|---------|--------|
| Admin de academia | `isGymAdminFromContext` → `gym_role === 'admin'` em **uma** linha `users` (RPC 017 L67–70) |
| Owner via `company_memberships` | **Não** refletido na RPC 017 |
| Escopo por tenant ativo | Inexistente — admin recebe permissões globais na UI |

**Categoria:** A. **Risco multi-tenant:** P1 — staff com memberships em A e B; papel em `users` pode não corresponder ao tenant selecionado.

### D.3 `platformAuthorizationService`

| Verificação | Resultado |
|-------------|-----------|
| Identifica tenant | `gym_id`, `academy_id` do RPC |
| Papéis | `gym_role`, `tenant_role` singulares |
| Vínculos reais | **Não** lê `company_licenses` / `company_memberships` |
| Parâmetro cliente | RPC sem `p_user_id` — **OK** |
| Cache | Por `userId`; não invalida em troca de tenant |

### D.4 Páginas com guard parcial 024.7

| Página | Guard | Lacuna |
|--------|-------|--------|
| `StudentManagementPage` | `getGymId()` → `activeCompanyId` + `isAuthorizedStaffAt` | Listagem via **IndexedDB** `getAllStudents(gymId)` — não Supabase/RLS; `isDefaultAdmin` ainda usa `loadGymConfig` / `currentUser.gymId` |
| `TrainerWorkoutPage` | `tenantGymId` com fallback `currentUser.gymId` | Fallback singular; lista alunos IndexedDB |
| Demais rotas sensíveis | `AdminDashboardPage`, `GymAdminPage`, `SettingsPage` | **Sem** `useActiveCompany` |

### D.5 `ProtectedFeature` / `AccessBlockChecker`

Dependem de assinatura e campos perfil (`academyId`, etc.) — **sem** validação de vínculo por company ativa.

---

## E. Auditoria do isolamento

### E.1 Contexto 024.7 (`ActiveCompanyContext`)

| Tema | Evidência | Classificação |
|------|-----------|---------------|
| Carga inicial | `refreshLinks` no `useEffect` quando `user.id` muda | C — **REPOSITÓRIO** |
| Persistência | `sessionStorage` `fitcoach.active_company_id` | C |
| Validação seleção | `setActiveCompanyId` exige link aluno ou staff | A/C — **OK** |
| Logout | `Header` / `clearLoginSession` **não** limpa `sessionStorage` do tenant | C — **P2** (próximo login pode herdar tenant anterior até `refreshLinks`) |
| Revogação de vínculo | Sem listener; só na próxima `refreshLinks` | C — **P2** |
| Telas que ignoram troca de tenant | `LimitesUsageIndicator`, `AdminDashboardPage`, `PreconfiguredWorkoutsPage`, `geminiService`, maioria do chatbot | B — **P1** |

### E.2 Consultas por tenant

| Fluxo | Filtro | Risco vazamento A→B |
|-------|--------|---------------------|
| Treinos pré-configurados academia | `preconfigured_workouts.gym_id = gymId` | **P2** se UI passar `user.gymId` errado (página não usa seletor) |
| Métricas IA | `users.academy_id = academy.id` | **P2** contagem errada, não necessariamente vazamento PII cross-tenant |
| Gestão alunos | IndexedDB `gymId` | **P1** desalinhamento com Supabase; em demo local, “isolamento” é por chave local |
| Wellness plans (`TrainerWorkoutPage`) | `wellness_plans` por `user_id` aluno | **P2** histórico não filtrado por company na leitura |

### E.3 Cenário: trocar academia no Header

- **Staff:** `StudentManagementPage` / `TrainerWorkoutPage` recarregam com `tenantGymId` — **isolamento parcial**.
- **Aluno:** limites exibidos em `LimitesUsageIndicator` chamam `obterInfoUsoAluno` **sem** `companyId` → usa `listActiveStudentCompanies(links)[0]`, **não** `activeCompanyId` — **desalinhamento UI vs preferência** (P1).

---

## F. Auditoria de consumo

### F.1 `academiaLimitsService` + `novoAiAccessService`

| Função | Comportamento | Categoria |
|--------|---------------|-----------|
| `obterLimitesAcademia(userId, companyId)` | SELECT `companies` por `companyId` | B/D — **OK** se `companyId` validado |
| `alunoPertenceAcademiaAtiva` | `company_licenses` por par user+company | A — **OK** |
| `consumirUso` | RPC `academy_consume_usage` **sem** parâmetro de company | D — **singular** |
| `obterInfoUsoAluno` | Limites: primeiro id de `listActiveStudentCompanies`; uso: contadores globais em `users` | D/E — **P1** multi |

### F.2 Migration 016 — `academy_consume_usage`

```300:301:supabase/migrations/016_usage_consumption_security.sql
  SELECT COALESCE(c.limite_voz, 0) INTO v_limite_voz
  FROM public.companies c WHERE c.id = v_row.academias_id;
```

| Pergunta | Resposta |
|----------|----------|
| Identifica academia | `users.academias_id` (atualizado para **última** redeem em 023 L176) |
| Multi-vínculo | Consumo e limites de voz/texto/imagem usam **uma** academia na linha `users` |
| `seat_role` / `company_licenses` | **Não** usados no consumo 016 |
| Hosted apply | **NÃO VERIFICADO** |
| Exceder limite comercial | Aluno em A+B: pode usar pool de B enquanto UI mostra limites de A (ou `[0]`) — **P1** |

### F.3 Contagem de vagas (023)

- Join code: contagem com `seat_role = 'student'` — **REPOSITÓRIO**.
- `inviteService` dead path para `student` (bloqueado L145–148) — **OK**.
- `studentManagementService.createStudent` define `gymId` singular — não cria `company_licenses` — **P2** (modelo duplo demo vs cloud).

### F.4 `verificar_limite_antes_uso` (016)

JOIN `companies` em `u.academias_id` — mesma limitação singular que o consumo.

---

## G. RPC 013 e migration 024

### G.1 Consumidores residuais (app)

| Consumidor | Estado | Evidência |
|------------|--------|-----------|
| `activationCodeService.ts` | Não chama RPC | Retorno fixo `DEPRECATED_ACADEMY_013_MESSAGE` |
| `ActivationScreen.tsx` | UI legado + promo | `validateAndActivateCode` → erro join |
| `supabaseService` authFlow | Sem ativação 013 | **REPOSITÓRIO** (pós-024.7) |
| Testes | Esperam ausência de RPC | `activationCodeService.test.ts` |
| `get_student_academy_access` | Modelo paralelo 013/014 | `academyAccessService` — **legítimo** para assinatura legada, **não** multi-company |

**Busca `redeem_academy_activation` em `*.ts`/`*.tsx`:** apenas testes e comentários — **REPOSITÓRIO**.

### G.2 Migration 024 (local)

- Substitui `preview_academy_activation_code` / `redeem_academy_activation_code` por stub `deprecated_use_join_code`.
- GRANT `authenticated` mantido (chamada possível, resposta negativa).
- **Hosted:** se 013 original ainda ativo → **bypass de adesão aluno via API autenticada** permanece — **P0** até apply 024.

### G.3 Impacto colateral 024

- Não altera `student_academy_links` nem `get_student_academy_access`.
- Titulares já vinculados no modelo 013 preservados — **OK**.

---

## H. Testes — cobertura e lacunas

| Cenário | Existente | Executado nesta fase | Aprovado | Nota |
|---------|-----------|----------------------|----------|------|
| Aluno duas academias (links) | `userCompanyLinksService.test.ts` | **Não** (read-only; sem re-run obrigatório) | **DOC:** PASS em 024.7 | Mock RPC |
| RPC 013 bloqueada no cliente | `activationCodeService.test.ts` | Não | DOC PASS 024.7 | Mock |
| Join code | `joinCodeService.test.ts` | Não | DOC PASS 024.7 | Mock |
| Consumo `academy_consume_usage` | `usageConsumptionSecurity.test.ts` | Não | Mock titular | Não passa `companyId` |
| Plataforma singular | `platformAuthorization.test.ts` | Não | Mock | Reflete RPC 017 |
| `get_student_academy_access` confidencialidade | `academyAccessConfidentiality.test.ts` | Não | Hosted SQL em doc | — |
| Alternância tenant UI | — | Ausente | — | — |
| Isolamento A/B dados | — | Ausente | — | — |
| Troca usuário + cache tenant | — | Ausente | — | — |
| Concorrência redeem join | — | **NÃO EXECUTÁVEL** | — | Sem DB |
| Regressão `npm test` completo | — | — | **Falha UI** (React.act) | Dívida pré-024.8 |

**Regra aplicada:** nenhum teste foi declarado como executado nesta auditoria.

---

## I. Matriz de riscos

### P0

| ID | Achado | Evidência | Cenário | Impacto | Componente | Correção recomendada | Teste comprobatório |
|----|--------|-----------|---------|---------|----------|------------------------|---------------------|
| P0-013 | RPC 013 mutável no Hosted se migration **024** não aplicada | Migrations 013/014 ativas no repo; 024 só local; cliente não chama | Usuário autenticado chama `redeem_academy_activation_code` direto (PostgREST) | Nova adesão modelo 013 paralela a `company_licenses` | Postgres Hosted | Apply 024 + validação pós-deploy | Tentativa redeem 013 → `deprecated_use_join_code` |
| P0-INVITE? | **Não elevado a P0:** `inviteService` UPDATE `users` com `academias_id` para staff ainda depende de políticas RLS/trigger 012 — sem prova de bypass sem Hosted | `inviteService.ts` L192–218 | — | — | — | Auditar RLS em 024.8.2 | — |

### P1

| ID | Achado | Evidência | Cenário | Impacto |
|----|--------|-----------|---------|---------|
| P1-016 | Consumo IA ignora tenant selecionado | `consumirUso` L115–117; SQL 016 L300–301 | Aluno A+B usa IA; débito contra `academias_id` última | Limites comerciais incorretos; possível uso além do plano de A |
| P1-UI | `LimitesUsageIndicator` sem `activeCompanyId` | L37 `obterInfoUsoAluno(user.id)` | Troca academia no Header | UI mostra limites da primeira company, não da selecionada |
| P1-PERM | `usePermissions` admin global por `gym_role` singular | `usePermissions.ts` L34–37, RPC 017 | Owner membership em B, `gym_role` desatualizado | UI concede ou nega funções admin incorretamente |
| P1-STUDENT | Gestão alunos IndexedDB por `gymId` | `studentManagementService` + `databaseService` L988+ | Staff cloud com alunos reais em Supabase | Lista errada / não multi-tenant real |
| P1-INVITE | Staff bloqueado em segunda academia (exceto personal) | `inviteService.ts` L173–181 | Professor convidado para B tendo `academy_id` A | Conflito com multiacademia staff |
| P1-APP | `App.tsx` define “aluno real” por `academyId` singular | L673–677 | Segunda licença ativa sem atualizar `academy_id` | Rotas/features erradas |

### P2

| ID | Achado |
|----|--------|
| P2-CTX | Logout não limpa `fitcoach.active_company_id` |
| P2-WORKOUT | `preconfiguredWorkoutService.getGymPreconfiguredWorkouts` sem uso do seletor; `PreconfiguredWorkoutsPage` não integra tenant |
| P2-METRICS | `aiMetricsService.getAcademyConversionMetrics` filtra `academy_id` |
| P2-VALIDATE | `validateUserAccess` usa `user.gym_id` único |
| P2-TRAINER | Fallback `currentUser.gymId` em `TrainerWorkoutPage` |

### P3

| ID | Achado |
|----|--------|
| P3-SELETOR | UUID truncado no `ActiveCompanySelector` |
| P3-AUDIT | `auditService` referência `gym_id` |
| P3-DOCS | SQL legado em `supabase/migration_*.sql` fora da ordem 010–024 |

---

## J. Plano de correção (Fase 024.8.2 — proposta)

Ordem sugerida por dependência:

1. **Hosted / SQL (arquivo local primeiro):** migration consumo multi-tenant (`academy_consume_usage(p_company_id)` + `verificar_limite_*`), alinhada a 023; documentar em `MIGRATIONS_BILLING_ORDER`; **não aplicar Hosted sem autorização**.
2. **Apply 024** em ambiente autorizado; smoke RPC 013.
3. **`platformAuthorization`:** estender RPC (ex. memberships + licenças ativas) ou complementar app só com `get_user_company_links` para guards — atualizar `usePermissions` com escopo `activeCompanyId`.
4. **Camada UI:** propagar `useActiveCompany` → `LimitesUsageIndicator`, `novoAiAccessService.consumirUsoAposChamada`, `App.tsx` guards aluno, dashboards admin.
5. **`studentManagementService`:** bifurcar ou substituir listagens IndexedDB por queries Supabase com filtro `company_id` + validação membership staff.
6. **`preconfiguredWorkoutService` + páginas:** obrigar `companyId` validado em leitura/escrita.
7. **`inviteService`:** memberships para staff multi-academia; parar de sobrescrever `academy_id` como única fonte.
8. **Testes:** cenários A/B, tenant switch, consumo por company; marcar concorrência SQL como NÃO EXECUTADO até DB.
9. **Higiene:** limpar `sessionStorage` no logout; invalidar caches (`platformAuthorization`, links) em troca de tenant.

---

## K. Evidências e limitações

| Afirmação | Classificação |
|-----------|----------------|
| Contagens `rg` em `*.ts`/`*.tsx` | **REPOSITÓRIO** |
| Conteúdo migrations 013–024 | **REPOSITÓRIO** |
| RPC 013 desativada em produção | **NÃO VERIFICADO** (inferência: vulnerável se 024 não apply) |
| RLS em UPDATE `users` via `inviteService` | **NÃO VERIFICADO** |
| Testes Jest PASS 024.7 | **DOCUMENTAÇÃO** |
| Multiacademia “funciona” end-to-end | **REPROVADO / INFERÊNCIA negativa** |
| `student_academy_links` SELECT cliente | **DOCUMENTAÇÃO** (015) |

---

## L. Veredicto

### **REPROVADO** (prontidão multiacademia para segunda onda fechada)

**Justificativa técnica:** Apesar do avanço 024.7 (contexto de tenant, bloqueio cliente RPC 013, limites por `companyId` na leitura), **permanecem dependências estruturais de campos singulares** em autorização (`get_platform_authorization_context`, `App.tsx`, `usePermissions`), **consumo de IA atrelado a `users.academias_id` (016)** sem parâmetro de tenant, e **isolamento incompleto** (5 consumidores de `useActiveCompany`, gestão de alunos em IndexedDB). O risco **P0** de adesão via RPC 013 no Hosted persiste enquanto a migration **024** não for aplicada. A segunda onda **não pode ser considerada concluída**; a auditoria 024.8.1 cumpre seu papel ao mapear e priorizar a **024.8.2**.

---

## Apêndice — Ocorrências detalhadas (amostra crítica)

| Arquivo | Linha / função | Campo | Cat. | Finalidade | Origem dado | Dep. singular | Risco | Correção |
|---------|----------------|-------|------|------------|-------------|---------------|-------|----------|
| `platformAuthorizationService.ts` | `parseRpcData` L43–46 | `gym_id`, `academy_id`, `gym_role` | A | Cache autorização | RPC 017 | Sim | P1 | Estender RPC ou mesclar links |
| `017_platform_authorization_foundation.sql` | `get_platform_authorization_context` L67–70 | colunas `users` | A | Backend guard | `users` | Sim | P1 | Incluir memberships |
| `studentManagementService.ts` | `getAllStudents` L272 | arg `gymId` | B | Listar alunos | IndexedDB | Sim | P1 | Query por company + licenças |
| `preconfiguredWorkoutService.ts` | `getGymPreconfiguredWorkouts` L126 | `gym_id` | B | Filtro treinos | Parâmetro UI | Sim | P2 | `companyId` validado |
| `academiaLimitsService.ts` | `consumirUso` L115 | RPC 016 | D | Débito uso | `users.academias_id` | Sim | P1 | `p_company_id` |
| `novoAiAccessService.ts` | `obterInfoUsoAluno` L217–219 | `links[0]` | D/E | Limites UI | Primeiro link | Sim | P1 | `activeCompanyId` |
| `subscriptionValidationMiddleware.ts` | `validateUserAccess` L156–157 | `gym_id` | A | Assinatura gym | `users` | Sim | P2 | Validar company ativa |
| `gymApiKeyService.ts` | `autoSetupGymApiKey` L204–219 | `gym_id`, `gym_role` | A/F | Setup API key | `users` | Sim | P2 | Membership admin |
| `inviteService.ts` | `acceptInvite` L173–196 | `academy_id`, `academias_id` | A/G | Vínculo staff | Convite + UPDATE | Sim | P1 | `company_memberships` |
| `App.tsx` | guards L673–677 | `academyId`, `gymId` | A | Tipo de conta | Perfil | Sim | P1 | Links aluno |
| `ActiveCompanyContext.tsx` | `pickDefaultCompanyId` | stored + links | C | Default tenant | sessionStorage | Não | P2 | Sincronizar com UI limites |
| `023_join_code_seat_role.sql` | redeem UPDATE users L174–178 | `academias_id` | G | Última redeem | SQL | Sim | P1 | Consumo deve usar licença ativa |
| `024_deprecate_rpc_013_student_adhesion.sql` | funções stub | — | A | Bloqueio 013 | SQL | N/A | P0 se não apply | Deploy controlado |

---

*Fim do relatório FASE 024.8.1 — ambiente Hosted intocado; nenhum código alterado.*