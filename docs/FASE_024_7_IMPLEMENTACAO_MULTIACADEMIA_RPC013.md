# FASE 024.7 — Implementação multiacademia e eliminação do bypass RPC 013

**Data (local):** 2025-11-24  
**Referência:** `docs/FASE_024_6_4_AUDITORIA_FINAL_JOIN_CODE_MULTIACADEMIA.md`  
**Ambiente:** apenas repositório local — **Supabase Hosted não alterado**

---

## A. Resumo executivo

### Resultado geral

Implementação **parcial mas estruturalmente correta** do modelo multiacademia no frontend e descontinuação do fluxo RPC 013 no **cliente** + migration local **024** para o Postgres. A base de vínculos passa a ser `get_user_company_links` / `userCompanyLinksService` com contexto `ActiveCompanyContext`.

### Itens concluídos

- Contexto de academia ativa (`ActiveCompanyContext`) integrado em `index.tsx`.
- Seletor de tenant no `Header` quando há mais de um vínculo.
- `userCompanyLinksService` endurecido (aluno = `student_license`; staff via `membership`).
- `academiaLimitsService` e `novoAiAccessService` consultam licenças por `companyId` / links.
- `StudentManagementPage`, `TrainerWorkoutPage`, `AcademyJoinPage` alinhados ao tenant ativo.
- RPC 013 bloqueada em `activationCodeService`, `ActivationScreen`, `authFlow` (signup).
- Migration `024_deprecate_rpc_013_student_adhesion.sql` (arquivo local).
- Testes unitários focados atualizados/passando.
- `npm run build` — **sucesso**.

### Itens pendentes

- Refatoração ampla da matriz 024.6.4: `platformAuthorizationService`, `gymApiKeyService`, `studentManagementService`, `preconfiguredWorkoutService`, `aiMetricsService`, consumo RPC 016 ainda referenciando `academias_id` em vários fluxos.
- Testes React do contexto (alternância UI E2E).
- Exibir nome da academia no seletor (hoje mostra prefixo do UUID).
- `npm test` completo (suítes de componentes UI falham por `React.act` — dívida pré-existente).

### Bloqueios

- **HOSTED:** migration 024 não aplicada — RPC 013 no banco real pode ainda permitir adesão até apply manual em staging/prod autorizado.
- **HOSTED:** sem staging para testes SQL concorrentes / RLS (classificados **NÃO EXECUTADOS**).

---

## B. Arquivos alterados

| Arquivo | Alteração | Justificativa |
|---------|-----------|---------------|
| `context/ActiveCompanyContext.tsx` | **Novo** — links, tenant em `sessionStorage`, `refreshLinks` | Fonte de preferência de tenant sem usar `gym_id` |
| `components/ActiveCompanySelector.tsx` | **Novo** — select multi-academia | Alternância entre vínculos autorizados |
| `components/Header.tsx` | Inclusão do seletor | UX multiacademia |
| `index.tsx` | `ActiveCompanyProvider` | Propagação do contexto |
| `services/userCompanyLinksService.ts` | Helpers staff/aluno, sem fallback legado | Autorização por vínculo |
| `services/academiaLimitsService.ts` | `companyId` + licenças ativas | Limites por tenant |
| `services/novoAiAccessService.ts` | Links + `alunoPertenceAlgumaAcademiaAtiva` | Consumo IA por academia |
| `services/activationCodeService.ts` | RPC 013 não chamada | Bypass cliente eliminado |
| `services/supabaseService.ts` | Signup sem ativação 013 | Bypass auth eliminado |
| `pages/ActivationScreen.tsx` | Redirecionamento / mensagem join | UI sem adesão 013 |
| `pages/AcademyJoinPage.tsx` | `refreshLinks` + `setActiveCompanyId` pós-redeem | Multi-vínculo após join |
| `pages/StudentManagementPage.tsx` | `getGymId` via tenant staff ativo | Gestão isolada por academia |
| `pages/TrainerWorkoutPage.tsx` | `tenantGymId` via contexto | Treinos por tenant |
| `supabase/migrations/024_deprecate_rpc_013_student_adhesion.sql` | **Novo** — stub deprecação | Proteção backend (após apply) |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Ordem 17 = 024 | Documentação |
| `services/__tests__/activationCodeService.test.ts` | Expectativas 024.7 | Cenário RPC 013 |
| `services/__tests__/userCompanyLinksService.test.ts` | Cenários 2 academias + staff | Cenários 1 e 5 (parcial) |

---

## C. Integração multiacademia

### Serviços integrados

- `getUserCompanyLinks` → `ActiveCompanyContext` no boot e após join.
- `academiaLimitsService.obterLimitesAcademia(userId, companyId)`.
- `alunoPertenceAcademiaAtiva(userId, companyId)` via `company_licenses` (não `users.academias_id`).
- `novoAiAccessService` resolve `companyId` opcional pelos links.

### Guards corrigidos (prioridade P0 da auditoria)

- Gestão de alunos (`StudentManagementPage`) — tenant staff validado.
- Atribuição de treinos (`TrainerWorkoutPage`).
- Acesso IA academia (`academiaLimitsService` / `novoAiAccessService`).

### Contexto de tenant

- Armazenamento: `sessionStorage` (`fitcoach.active_company_id`).
- `setActiveCompanyId` exige `userHasCompanyAccess` ou `canAccessCompanyAsStaff`.
- Sem fallback silencioso de `gym_id` no contexto (admin plataforma mantém exceções documentadas em `StudentManagementPage`).

### Fluxos atualizados

- Adesão oficial: `#/academy-join` → `redeem_company_join_code` → refresh de links.
- Ativação legada 013: mensagem fixa + link para academy-join.

### Referências legadas restantes

- `currentUser.gymId`, `gymRole`, `loadGymConfig` — compatibilidade admin plataforma e trechos não migrados.
- `inviteService` ainda escreve `academias_id` em convites (convites staff — revisar em fase futura).
- Múltiplos serviços da matriz 024.6.4 **não** refatorados nesta entrega.

---

## D. RPC 013

### Consumidores encontrados

| Consumidor | Estado 024.7 |
|------------|----------------|
| `activationCodeService.ts` | Não chama RPC |
| `ActivationScreen.tsx` | Ativação retorna erro join_code |
| `authFlowService` (`supabaseService.ts`) | Sem ativação no signup |
| Documentação / migrations 013–015 | Histórico preservado |
| Hosted (não verificado) | Pode ainda executar lógica antiga |

### Bypasses eliminados

- Cliente: nenhuma chamada a `preview_academy_activation_code` / `redeem_academy_activation_code`.
- Signup sem código academia legado.

### Fluxos preservados

- Cupons / promos em `ActivationScreen` (`promotionalCodeService`).
- `joinCodeService` (022/023).
- Convites staff (não aluno via 013).

### Proteções implementadas

- **REPOSITÓRIO:** migration 024 redefine funções para `deprecated_use_join_code`.
- **REPOSITÓRIO:** `activationCodeService` retorna `DEPRECATED_ACADEMY_013_MESSAGE`.

### Dependências pendentes

- Apply da migration **024** no Hosted (com validação de consumers service_role, se houver).

---

## E. Licenças e vagas

### Regra aplicada

- Contagem e “pertence à academia” baseadas em `company_licenses` ativas com `seat_role` aluno (RPC 023 e serviço).
- Staff (`membership` com `consumes_seat: false`) não contam como aluno em `userHasCompanyAccess`.

### `seat_role`

- Código local respeita `student` / default; **sem backfill** (conforme instrução).

### Dados legados

- Registros sem classificação confiável: tratados de forma conservadora no SQL 023 (default `student` apenas em **novos** inserts na migration — não reexecutado no Hosted).

### Limitações

- Contagem comercial **NÃO VERIFICADA** em dados reais Hosted (C.02).

---

## F. Testes

| Teste | Resultado | Evidência |
|-------|-----------|-----------|
| `activationCodeService.test.ts` — sem RPC 013 | **PASS** | Jest 2025-11-24 |
| `userCompanyLinksService.test.ts` — 2 academias + staff | **PASS** | Jest 2025-11-24 |
| `joinCodeService.test.ts` | **PASS** | Jest 2025-11-24 |
| Cenário 2 isolamento UI (A/B) | **PENDENTE** | Sem teste E2E |
| Cenário 3 sem vínculo (guards globais) | **PENDENTE** | Serviços não migrados |
| Cenário 7 concorrência SQL join | **NÃO EXECUTADO** | Sem banco local/Hosted |
| `npm test` completo | **FALHA** (UI) | `React.act` em componentes |
| `npm run build` | **PASS** | Vite build ok |

---

## G. Migrations

### Criadas

- `024_deprecate_rpc_013_student_adhesion.sql`

### Ordem

Após `023b_redeem_master_owner_only.sql` (ver `MIGRATIONS_BILLING_ORDER.md`).

### Dependências

- Funções 013/014 existentes; join_code 022+.

### Objetos que exigem validação Hosted

- `preview_academy_activation_code`, `redeem_academy_activation_code` após substituição por stub.
- Confirmar que nenhum job `service_role` dependia do comportamento antigo de resgate aluno.

---

## H. Segurança e isolamento

### Riscos corrigidos

- Adesão paralela de aluno via app (013) **no cliente**.
- Gestão de alunos usando apenas `gymId` + `localStorage` (admin academia).

### Riscos remanescentes

- RPC 013 ativa no Hosted até apply da 024.
- Rotas/serviços ainda filtrando por `gym_id` singular.
- Seletor de tenant é preferência — operações sensíveis devem validar no RPC (já assim em join_code).

### Garantias que dependem de RLS/Hosted

- Isolamento real de dados entre academias nas queries diretas a tabelas sem filtro `company_id`.
- Contagem transacional de vagas em `redeem_company_join_code`.

---

## I. Evidências e limitações

| Afirmação | Classificação |
|-----------|----------------|
| Build de produção compila | **TESTE LOCAL** |
| Testes Jest 024.7 passam | **TESTE LOCAL** |
| Migration 024 bloqueia 013 | **REPOSITÓRIO** (não **HOSTED**) |
| Multiacademia funciona end-to-end | **INFERÊNCIA** (parcial — faltam serviços) |
| Hosted ainda permite 013 | **INFERÊNCIA** (padrão pré-024) |
| Matriz 024.6.4 totalmente remedida | **NÃO VERIFICADO** |

---

## J. Veredicto

### **APROVADO COM RESSALVAS**

**Justificativa:** A espinha dorsal multiacademia (RPC de links, contexto de tenant, bloqueio 013 no app, limites por licença, migration 024 preparada e testes focados) foi entregue. Os critérios de aprovação integral da fase 024.7 **não** são atendidos porque (1) a matriz ampla de guards/serviços da auditoria 024.6.4 permanece em grande parte intacta, (2) a migration 024 não foi aplicada no Hosted, e (3) testes E2E/SQL concorrentes não foram executados. O repositório está em estado **avançado para validação manual pós-apply 024 e segunda onda de refatoração** nos serviços listados como pendentes.

---

## Matriz inicial (amostra pós-024.7)

| Arquivo/serviço | Campo ou mecanismo atual | Uso | Correção necessária |
|-----------------|---------------------------|-----|---------------------|
| `ActiveCompanyContext` | `get_user_company_links` | Seleção tenant | **Feito** |
| `StudentManagementPage` | `activeCompanyId` + staff | Gestão | **Feito** (admin plataforma legado) |
| `TrainerWorkoutPage` | `tenantGymId` | Treinos | **Feito** |
| `academiaLimitsService` | `company_licenses` | Limites | **Feito** |
| `activationCodeService` | RPC 013 | Adesão | **Bloqueado cliente + SQL 024 local** |
| `platformAuthorizationService` | `gym_id` / perfil | Autorização | **PENDENTE** |
| `studentManagementService` | filtros `gym_id` | CRUD alunos | **PENDENTE** |
| `preconfiguredWorkoutService` | tenant singular | Treinos pré-config | **PENDENTE** |
| RPC `academy_consume_usage` | `academias_id` | Consumo | **PENDENTE** (SQL 016) |

---

*Fim do relatório FASE 024.7 — sem commit, push ou alteração no Supabase Hosted.*