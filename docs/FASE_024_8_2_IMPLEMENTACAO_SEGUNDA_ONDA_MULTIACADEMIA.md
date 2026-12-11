# FASE 024.8.2 — Implementação da segunda onda multiacademia

**Data:** 2026-11-24  
**Referência:** `FASE_024_8_1_AUDITORIA_SEGUNDA_ONDA_MULTIACADEMIA.md`  
**Ambiente:** repositório local — **Hosted não alterado**

---

## A. Resumo executivo

### Resultado geral

Segunda onda **avançada** com foco em consumo IA por `company_id`, autorização por vínculos, propagação de tenant, gestão de alunos via Supabase e migration local **025**. Permanecem pendências de dashboards amplos, RLS confirmado no Hosted e apply das migrations **024** e **025**.

### Blocos concluídos (repositório)

| Bloco | Status |
|-------|--------|
| P0 RPC 013 (cliente + SQL 024 existente) | **Mantido** (sem novo código 013) |
| Consumo 016 / multi-tenant | **Implementado** (025 + TS) |
| Autorização RPC 017 / plataforma | **Parcial** (025 enriquece RPC; `usePermissions` por tenant) |
| Propagação `activeCompanyId` | **Parcial** (limites, App guard aluno, consumo) |
| Gestão alunos / treinos | **Parcial** (cloud list + validação treinos) |
| Convites / sessão | **Parcial** (staff multi + logout limpa tenant) |
| Testes | **Parcial** (novos unitários; UI React.act falha) |

### Bloqueios

- Migrations **024** e **025** não aplicadas no Hosted → RPCs antigas podem seguir ativas.
- `company_monthly_usage` só existe após apply **025**.
- `link_staff_company_membership` só após **025**.
- Testes SQL concorrentes: **NÃO EXECUTADOS**.

---

## Matriz de implementação (Etapa zero)

| Bloco | Arquivos principais | Dependências | Critério |
|-------|---------------------|--------------|----------|
| P0 RPC 013 | 024, `activationCodeService` | 024 local | Cliente sem RPC 013 |
| Consumo 016 | 025, `academiaLimitsService`, `consumptionCompanyContext` | 023 links | `p_company_id` + validação licença |
| Autorização | 025 (RPC 017), `platformAuthorizationService`, `usePermissions` | `get_user_company_links` | Admin staff por membership |
| Propagação tenant | `LimitesUsageIndicator`, `App.tsx`, `ActiveCompanyContext` | contexto | Limites = tenant selecionado |
| Gestão alunos | `companyStudentService`, `studentManagementService` | RLS SELECT | Lista por `company_licenses` |
| Convites / sessão | `inviteService`, `Header` | 025 membership | Staff multi; logout limpa storage |
| Testes | `consumptionCompanyContext.test.ts`, atualização usage | mocks | PASS focal |

---

## B. Arquivos alterados

| Arquivo | Mudança | Justificativa |
|---------|---------|---------------|
| `supabase/migrations/025_multi_tenant_usage_and_platform_links.sql` | **Novo** | Uso por company, RPC 017 com links, staff membership |
| `services/consumptionCompanyContext.ts` | **Novo** | Resolve `companyId` validado |
| `services/academiaLimitsService.ts` | `p_company_id` em RPCs | Multi-tenant consumo |
| `services/novoAiAccessService.ts` | companyId em limite/consumo | IA alinhada ao tenant |
| `services/platformAuthorizationService.ts` | memberships no parse; helpers admin | Autorização multi |
| `services/types/platformAuthorization.ts` | Tipos links | Contrato RPC 017+ |
| `hooks/usePermissions.ts` | Papel por `activeCompanyId` | Escopo staff |
| `hooks/useAcademyLinkedStudent.ts` | **Novo** | Guard aluno via links |
| `App.tsx` | `isStudent` via links | Rotas administrativas |
| `components/LimitesUsageIndicator.tsx` | `activeCompanyId` | UI limites correta |
| `components/Header.tsx` | Logout limpa tenant + cache plataforma | Sessão |
| `context/ActiveCompanyContext.tsx` | `clearActiveCompanySession` | Consistência |
| `services/companyStudentService.ts` | **Novo** | Alunos por licença |
| `services/studentManagementService.ts` | Cloud first em `getAllStudents` | Multi-tenant listagem |
| `services/preconfiguredWorkoutService.ts` | `assertCompanyWorkoutAccess` | Isolamento treinos |
| `services/inviteService.ts` | Staff multi + RPC membership | Convites legítimos |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Ordem 18 = 025 | Documentação |
| Testes | `consumptionCompanyContext`, `usageConsumptionSecurity` | Regressão |

---

## C. RPC 013 e migration 024

- **Cliente:** inalterado desde 024.7 — sem chamadas a 013.
- **024:** arquivo local; **NÃO VERIFICADO** no Hosted.
- **Risco P0 remanescente:** adesão via 013 no Hosted até apply **024**.

---

## D. Consumo de IA

### Contrato (após apply 025)

- `verificar_limite_antes_uso(p_user_id, p_tipo_uso, p_quantidade, p_company_id)`
- `academy_consume_usage(p_tipo_uso, p_quantidade, p_company_id)`
- Validação: `user_has_active_student_license(uid, p_company_id)`
- Contadores: tabela `company_monthly_usage` por `(user_id, company_id, periodo_mes)`
- **Sem** fallback `users.academias_id` para limite quando `p_company_id` informado
- Demo B2C: `p_company_id` NULL + `modo_demo` (comportamento preservado)

### Cliente

- `resolveValidatedStudentCompanyId()` valida contra `get_user_company_links` + `sessionStorage`
- `consumirUso` revalida licença antes do RPC
- `obterInfoUsoAluno(id, companyId)` usa tenant e leitura de limites via RPC

### Limitações

- Até apply **025**, chamadas com `p_company_id` podem falhar se o Hosted ainda expõe assinatura antiga (3 parâmetros).
- `saldo_voz_extra` permanece em `users` (recarga B2C).

---

## E. Autorização

- RPC `get_platform_authorization_context` (025) retorna `company_licenses` e `company_memberships`.
- `isCompanyAdminFromContext(ctx, companyId)` — admin owner/admin por membership.
- `usePermissions` — `isGymAdmin` considera tenant ativo; trainer/receptionist via `membershipRole`.
- **Pendente:** `AdminDashboardPage`, `gymApiKeyService`, `subscriptionValidationMiddleware` ainda singulares.

---

## F. Propagação do tenant

- `LimitesUsageIndicator` reage a `activeCompanyId`.
- `App.tsx` usa `useAcademyLinkedStudent` para rotas de aluno.
- Logout: `clearActiveCompanySession` + `clearPlatformAuthorizationCache`.
- **Pendente:** propagar seletor/consumo em `geminiService` explícito por parâmetro (usa `resolveValidatedStudentCompanyId` indireto).

---

## G. Gestão de alunos e treinos

- `listCompanyStudents(companyId)` — `company_licenses` + perfis `users`.
- `getAllStudents` — cloud primeiro, fallback IndexedDB (offline/demo).
- Treinos pré-configurados — leitura/escrita com `assertCompanyWorkoutAccess`.

**Limitação:** RLS pode impedir listagem cloud no Hosted sem policies adequadas — **NÃO VERIFICADO**.

---

## H. Convites e sessão

- Aluno via convite: continua bloqueado (join_code).
- Staff: múltiplas academias permitidas; `link_staff_company_membership` (pós-025).
- Logout limpa tenant ativo.

---

## I. Testes

| Comando | Resultado |
|---------|-----------|
| `npm test -- consumptionCompanyContext` | **PASS** |
| Suítes `services/__tests__/*` relevantes | **PASS** (activation, join, usage, platform, links) |
| `npm test` completo | **FALHA** — 5 suítes UI (`React.act`, dívida antiga) |
| `npm run build` | **PASS** |
| E2E multi-tenant | **Ausente** |
| SQL concorrência | **NÃO EXECUTADO** |

---

## J. Migrations

| Ordem | Arquivo | Depende |
|-------|---------|---------|
| 17 | 024 | 013/014 |
| 18 | **025** | 016, 017, 023 |

**Validação Hosted:** apply 024+025, conferir `GRANT EXECUTE` novas assinaturas, RLS `company_monthly_usage`, smoke `academy_consume_usage` com duas companies.

---

## K. Riscos remanescentes

| ID | Sev. | Descrição |
|----|------|-----------|
| K1 | **P0** | RPC 013 ativa no Hosted sem 024 |
| K2 | **P0** | Consumo multi sem 025 no Hosted — cliente envia `p_company_id` pode erro |
| K3 | **P1** | Dashboards/admin ainda `gym_id` singular |
| K4 | **P1** | Listagem alunos cloud depende RLS |
| K5 | **P2** | Métricas `aiMetricsService` singular |
| K6 | **P2** | Treinos pré-config — página não passa `gymId` do contexto |

---

## L. Evidências

| Afirmação | Classificação |
|-----------|----------------|
| Build OK | **TESTE LOCAL** |
| Testes serviço PASS | **TESTE LOCAL** |
| 025 protege consumo | **REPOSITÓRIO** |
| Produção segura | **NÃO VERIFICADO** |

---

## M. Veredicto

### **APROVADO COM RESSALVAS**

A segunda onda entrega a **espinha dorsal** multi-tenant de consumo (025), validação de `companyId`, autorização staff por membership no app, limites por tenant e listagem cloud de alunos. **Não** equivale a produção pronta: migrations não aplicadas no Hosted, cobertura incompleta em dashboards/middleware, e testes E2E/SQL ausentes.

---

*Fim FASE 024.8.2 — sem commit, push ou alteração Hosted.*