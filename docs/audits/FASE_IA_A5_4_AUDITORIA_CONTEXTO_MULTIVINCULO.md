# FASE IA-A.5.4 — Auditoria de contexto multi-vínculo e autorização do Coach Virtual

**Modo:** READ-ONLY — sem alteração de código, SQL, RLS, Hosted ou gateway.  
**Data:** 2025-12-14  
**Referências:** IA-A.5.1 a IA-A.5.3 (`docs/audits/FASE_IA_A5_*`).

---

## 1. Resumo executivo

O FitCoach.IA opera com **dois eixos de tenant** que coexistem:

1. **Multi-tenant `companies`** — `company_licenses` (aluno), `company_memberships` (staff), RPC `get_user_company_links` (`supabase/migrations/023_join_code_seat_role.sql` L210–252).
2. **Legado academia B2B** — `student_academy_links`, `academy_subscriptions`, RPCs `get_student_academy_access` / `redeem_academy_activation_code` (`013`–`015`).

A UI de autorização (**FASE 049**) centraliza **hats** (`ActiveHat`), snapshot RPC `get_platform_authorization_context` e links (`auth/authorizationService.ts` L76–78, `context/AuthorizationContext.tsx`).

O **AI Gateway (5.3)** valida escopo de tenant apenas com `userHasCompanyAccess` + `get_user_company_links` (`services/ai/context/validateAIContextScope.ts`). **Não** integra `activeHat`, `resolveValidatedStudentCompanyId`, staff, nem distingue academia vs personal além do rótulo TypeScript.

**Dados do Coach:** maior parte do histórico de treino/chat está em **IndexedDB** (`services/databaseService.ts` L5–13) **sem** `company_id`; treinos cloud em `preconfigured_workouts` com `gym_id` (`preconfiguredWorkoutService.ts` L43–45). Conversa do assistant é **RAM** sem escopo (`assistantService.ts` L103).

**Conclusão:** o Coach Virtual **não pode** operar com isolamento multi-vínculo seguro até existir **resolução server-side de contexto** + **dados etiquetados por tenant** + **matriz de permissões** alinhada a RPCs (não só flags UI).

**Recomendação próxima etapa:** implementação **IA-A.5.5** (proposta) — `resolveCoachContext(auth)` no backend/RPC + adaptar `AIContextBuilder` sem migrar Ollama.

---

## 2. Inventário de perfis

| Perfil (produto) | Representação no código | Armazenamento | Classificação |
|------------------|-------------------------|---------------|---------------|
| **Super Admin plataforma** | `platform_master` hat; `isPlatformSuperAdmin` | `platform_admin_roles` via RPC 017 (`platformAuthorization.ts` L4–6) | **COMPROVADO** |
| **Dev plataforma** | `platform_technical`; `isPlatformDeveloper` | Idem | **COMPROVADO** |
| **Proprietário/admin academia** | `gym_admin`; membership `owner`/`admin` | `company_memberships.role` (`040_company_memberships_baseline.sql` L9) | **COMPROVADO** |
| **Professor / instrutor** | `gym_trainer`; roles `instructor`, `trainer` | `company_memberships`; flags `canAccessTrainerTools` (`permissionDefinitions.ts` L110–115) | **PARCIALMENTE COMPROVADO** (permissões finas em IndexedDB) |
| **Recepção** | `gym_receptionist` | Membership + flags L117–121 | **COMPROVADO** (UI) |
| **Personal trainer** | `personal` hat; `tenant_role` `personal`/`personal_trainer`; membership `personal_trainer` | `users.tenant_role`, `company_memberships` (`roleDefinitions.ts` L89–90, L99–101) | **PARCIALMENTE COMPROVADO** |
| **Aluno academia** | `student_academy`; licença `company_licenses` | RPC links + perfil `gymRole`/`tenantRole` (`userCompanyLinksService.ts` L38–45) | **COMPROVADO** |
| **Aluno B2C** | `student_b2c` | Perfil heurístico (`roleDefinitions.ts` L45–50, L103–108) | **PARCIALMENTE COMPROVADO** |
| **Aluno legado assinatura academia** | `academyAccessService` | `student_academy_links` (backup/migrations 013–014) | **COMPROVADO** (paralelo) |

**Papéis em `public.users`:** `role`, `gym_role`, `tenant_role`, `academy_id`, `gym_id` — usados em snapshot e heurísticas de hat (**não** substituem links para multi-tenant).

---

## 3. Inventário de vínculos

| Tipo de vínculo | Mecanismo | Estabelecimento | Remoção/suspensão | Fonte de verdade |
|-----------------|-----------|-----------------|-------------------|------------------|
| Aluno ↔ **company** (academia/tenant) | `company_licenses` | Join code / redeem flows (`023`, `redeem_company_join_code`) | `status` ≠ `active` excluído de RPC (L234) | **COMPROVADO** — RPC `get_user_company_links` |
| Staff ↔ **company** | `company_memberships` | Claim master, convites (`link_staff_company_membership` em `025`) | `status` `revoked`/`expired` (check em membership) | **COMPROVADO** |
| Aluno ↔ **academia B2B** (legado) | `student_academy_links` | `redeem_academy_activation_code` | `status` blocked/expired (comentário migration 015) | **COMPROVADO** — paralelo |
| Personal ↔ **cliente** | `activation_codes` + heurística `plan_type` | `personalTrainerService.ts` L35–60 | **NÃO COMPROVADO** — TODO tabela dedicada L53 |
| Vínculo **UI ativo** | `sessionStorage` `fitcoach.active_company_id` | `ActiveCompanyContext` / `consumptionCompanyContext.ts` L11–14 | `clearActiveCompanySession` | **PARCIAL** — preferência UI, validada contra links ao consumir |

**Personal com tenant próprio:** **PARCIALMENTE COMPROVADO** — `companies` pode representar academia ou negócio; personal como **staff** em company (`membership`) ou perfil `tenant_role` personal; cliente PT **sem** FK estável aluno↔personal.

**Personal em várias academias:** **COMPROVADO** — múltiplos `company_memberships` ativos na RPC (json aggreg).

**Aluno em várias academias:** **COMPROVADO** — múltiplas linhas `company_licenses` (`listActiveStudentCompanies`, `userCompanyLinksService.ts` L103–112).

---

## 4. Arquitetura atual de autorização

### 4.1 Conceitos (separação obrigatória)

| Conceito | Onde vive | Confiança | Observação |
|----------|-----------|-----------|------------|
| **Autenticação** | Supabase Auth `auth.uid()` | Alta | Base de RPCs SECURITY DEFINER |
| **Vínculo** | `get_user_company_links`, licenças/memberships | Alta (se RPC OK) | Não confundir com `users.academy_id` isolado |
| **Papel / hat** | `ActiveHat` + `deriveAvailableHats` | Média (UI) | **Não é autorização de dados** (`AuthorizationContext` comentário L2–3) |
| **Permissão operacional** | `computeNormalizedFlags`, `permissionsService`, RLS | Mista | Staff: membership; aluno: flags sem `canConsumeAi` BYOK |
| **Elegibilidade comercial IA** | `novoAiAccessService`, `usageLimitService`, BYOK `assert_student_ai_individual_access` | Alta no BYOK | **≠** acesso a dados de tenant |
| **Escopo Coach (5.3)** | `AIContextScope` no request + `validateAIContextScope` | Baixa–média | Request vem do cliente; validação só licença aluno |

### 4.2 Mecanismos auditados

| Mecanismo | Execução | Identidade | Input frontend | Validação | Dados permitidos |
|-----------|----------|------------|----------------|-----------|------------------|
| `get_user_company_links` | Postgres RPC | `auth.uid()` | Nenhum | Licenças/memberships ativos | Lista companies do usuário |
| `userHasCompanyAccess` | Cliente pós-RPC | Links já obtidos | `companyId` | `student_license` + `active` (`userCompanyLinksService.ts` L76–86) | Boolean por company |
| `canAccessCompanyAsStaff` | Cliente | Links | `companyId` | membership staff (`L89–100`) | Staff na company |
| `resolveValidatedStudentCompanyId` | Cliente | Links + sessionStorage | `preferredCompanyId` opcional | `userHasCompanyAccess` (`consumptionCompanyContext.ts` L13–36) | Um company para **consumo IA legado** |
| `refreshAuthorizationSnapshot` | Cliente | JWT + RPC platform + links | Hat/company em storage | `isHatValid`, membership admin (`authorizationService.ts`) | Flags UI |
| `listCompanyStudents` | Cliente + SELECT | Staff check | `companyId` param | staff/super-admin (`companyStudentService.ts` L20–36) | Perfis alunos licenciados |
| `assertCompanyWorkoutAccess` | Cliente | Links | `gymId` em save workout | staff ou student (`preconfiguredWorkoutService.ts` L14–24) | CRUD treinos na company |
| `invokeAiWithPolicy` | Cliente + Edge | Perfil + RPC BYOK | Prompt/features | Aluno elegível + BYOK (`invokeAiWithPolicy.ts` L73–143) | **Inferência Gemini** — sem dados tenant automáticos |
| `validateAIContextScope` | Cliente | `getUserCompanyLinks` | `scope` + `companyId` | Igual `userHasCompanyAccess` para company scopes (`validateAIContextScope.ts` L28–58) | Só metadado texto no system prompt |

**Políticas RLS:** `company_memberships`, `company_licenses`, `student_academy_links` com RLS habilitado em backup/migrations; Coach **não** consulta tabelas diretamente hoje (**COMPROVADO** para gateway).

---

## 5. Modelo de contexto recomendado

### 5.1 Princípios

1. **`ResolvedCoachContext`** é produzido por função **confiável** (`resolveCoachContext`) usando `auth.uid()` — **não** aceitar `companyId`/`scope.kind` do cliente como prova.
2. Entrada opcional do UI: **`contextHint`** (`academy_session` | `personal_session` | `b2c`) — apenas UX; servidor escolhe tenant.
3. Separar **`dataRealmId`** (company UUID) de **`linkKind`** (`student_license` | `membership_staff` | `personal_client`).

### 5.2 Contrato proposto (especificação — não implementado)

```typescript
// Especificação IA-A.5.4 — não existe no código

type CoachContextKind =
  | 'student_b2c'
  | 'student_company'      // aluno com licença ativa em companyId
  | 'staff_company'        // professor/admin/personal como membership
  | 'platform_internal';   // super-admin audituado

type ResolvedCoachContext = {
  authUserId: string;
  kind: CoachContextKind;
  companyId: string | null;
  membershipRole: string | null;   // owner | instructor | personal_trainer | ...
  seatRole: string | null;           // student
  activeHatSnapshot: ActiveHat | null; // telemetria, não autorização
  permittedActions: CoachAction[];   // subset explícito
  dataRealmIds: string[];            // 0..1 para aluno; 1 para staff na sessão
};

type CoachAction =
  | 'coach.chat'
  | 'coach.read_assigned_workouts'
  | 'coach.read_execution_history'
  | 'coach.read_progress'
  | 'coach.read_professional_notes';
```

### 5.3 Mapeamento nomenclatura existente → proposto

| Sugestão prompt usuário | Hat / link atual | Proposta `kind` |
|-------------------------|------------------|-----------------|
| `student_academy` | `student_academy` + license | `student_company` + `companyId` |
| `student_personal_trainer` | **Mesma** checagem license hoje | **Pendente produto** — exigir `membership.role = personal_trainer` do PT **ou** tabela cliente |
| `student_personal` | `student_b2c` | `student_b2c` sem `companyId` |
| `staff` / `academy_admin` | `gym_admin`, `gym_trainer` | `staff_company` + role |
| `personal_owner` | `personal` + membership owner? | **NÃO COMPROVADO** — definir se company é do PT |

### 5.4 Resolução sugerida (algoritmo futuro)

1. `auth.uid()` obrigatório.  
2. Paralelo: `get_user_company_links()` + snapshot platform (já em `refreshAuthorizationSnapshot`).  
3. Se **staff** solicita contexto de **aluno alvo** → RPC dedicada (ex.: `assert_staff_can_view_student(company, student)`) — **NÃO IMPLEMENTADO** para Coach.  
4. Aluno com N licenças: usar `activeCompanyId` **somente** se ∈ `listActiveStudentCompanies`; senão erro `CONTEXT_AMBIGUOUS` (forçar seletor UI).  
5. BYOK: `invokeAiWithPolicy` **depois** de `ResolvedCoachContext` (independente).

---

## 6. Análise dos cenários multi-vínculo (A–G)

### Cenário A — Aluno só Academia A

| | |
|--|--|
| **Estado atual** | Licença em `company_licenses`; UI `student_academy`; consumo pode usar `resolveValidatedStudentCompanyId`. |
| **Esperado** | Coach só dados realm A. |
| **Risco** | **RISCO IDENTIFICADO** — IndexedDB/chat sem `company_id`; piloto `student_personal` ignora A (`geminiService.ts` L118). |
| **Envolvidos** | `company_licenses`, `preconfigured_workouts.gym_id`, IndexedDB. |
| **Regra necessária** | `resolveCoachContext` → `companyId=A`; tools filtram `gym_id`/licença. |

### Cenário B — Aluno Academia A + Personal B

| | |
|--|--|
| **Estado atual** | Duas licenças possíveis em companies distintas; validação 5.3 **não** diferencia labels `student_academy` vs `student_personal_trainer` (`validateAIContextScope.ts` L55–58). |
| **Esperado** | Conversas e tools **separadas** por `companyId`; sem merge. |
| **Risco** | **VULNERABILIDADE IDENTIFICADA (futura)** — declarar kind errado com `companyId` válido da outra entidade ainda passa; histórico RAM único (`assistantService.ts`). |
| **Regra necessária** | Hint de produto + validação cruzada kind↔company metadata; `conversationId` inclui `companyId`. |

### Cenário C — Personal tenant próprio

| | |
|--|--|
| **Estado atual** | Clientes via `getPersonalTrainerClients` — heurística fraca (`personalTrainerService.ts` L49–54). |
| **Esperado** | Lista fechada de alunos do PT. |
| **Risco** | **RISCO IDENTIFICADO** — falsos positivos/negativos de clientes. |
| **Regra** | Tabela/RPC `personal_trainer_clients` + Coach staff context. |

### Cenário D — Personal com tenant + academias

| | |
|--|--|
| **Estado atual** | Múltiplos hats `personal` + `gym_trainer` possíveis (`deriveAvailableHats`). |
| **Esperado** | Contexto separado atuação **owner** vs **instrutor na academia X**. |
| **Risco** | **PARCIALMENTE COMPROVADO** — `resolveActiveCompanyForHat` (`roleDefinitions.ts` L123–150) ajuda UI; Coach não usa. |

### Cenário E — Professor

| | |
|--|--|
| **Estado atual** | `listCompanyStudents` exige staff; `DEFAULT_TRAINER_PERMISSIONS` limita edição (`permissionsService.ts` L47–58) em **IndexedDB local**. |
| **Esperado** | Coach só alunos permitidos. |
| **Risco** | **RISCO IDENTIFICADO** — permissões gym em localStorage/IndexedDB não são prova server-side. |

### Cenário F — Vínculo encerrado

| | |
|--|--|
| **Estado atual** | RPC links só `status = active` (L234–245); licença revogada some do JSON. |
| **Esperado** | Bloqueio imediato. |
| **Risco** | **PARCIAL** — cache snapshot autorização (`cachedSnapshot` L54–55) pode atrasar UI; IndexedDB histórico **permanece** no dispositivo. |

### Cenário G — Histórico dual

| | |
|--|--|
| **Estado atual** | `completedWorkouts` IndexedDB sem tenant; cloud workouts têm `gym_id`. |
| **Esperado** | Proveniência por atribuição. |
| **Risco** | **RISCO IDENTIFICADO** — impossível isolar Coach só com escopo texto. |

---

## 7. Política de separação de histórico (proposta)

| Dado | Proprietário lógico | Criar/editar | Consultar hoje | Campo origem | Isolamento Coach |
|------|---------------------|--------------|----------------|----------------|------------------|
| Treino pré-configurado | `user_id` criador; escopo `gym_id` | Staff/autor + RLS path cliente | `preconfiguredWorkoutService` | `gym_id` | **PARCIAL** — possível filtrar SQL |
| Treino concluído | Usuário dispositivo | Aluno | IndexedDB | **Ausente** | **NÃO IMPLEMENTADO** |
| Plano wellness | Usuário | Aluno/IA offline | IndexedDB `wellnessPlans` | **Ausente** | **NÃO IMPLEMENTADO** |
| Peso/evolução | Usuário | Aluno | `users.weight_history` cloud + IndexedDB | user | BYOK pode enviar no prompt se caller incluir |
| Chat geral | Usuário | UI | IndexedDB `chatMessages` | **Ausente** | **NÃO IMPLEMENTADO** |
| Assistant coach | Sessão browser | `assistantService` | RAM `conversationHistory` L103 | **Ausente** | **RISCO** |
| Uso IA comercial | Company | RPC `company_monthly_usage` (`025`) | academiaLimitsService | `company_id` | Separado de BYOK |

**Política proposta:** todo registro usado pelo Coach carrega `dataRealmId` + `assignedBy` + `visibility`; consultas via **AIToolGateway** com RPC que repete `user_has_active_student_license` ou staff equivalent.

---

## 8. Modelo de conversas do Coach

| Questão | Estado atual | Recomendação |
|---------|--------------|--------------|
| Dono da conversa | RAM global por aba | Persistir com `authUserId` + `dataRealmId` + `providerId` |
| Associação contexto | Não | `conversationId = hash(user, realm, surface)` |
| Conversas paralelas academia/personal | Não | UI lista por realm; troca realm = nova thread |
| Mudança de contexto mid-chat | Não tratado | Encerrar thread; `resolveCoachContext` de novo |
| Pós encerramento vínculo | N/A | Leitura negada; retenção LGPD por política tenant |
| Provider | BYOK via policy | Metadado `providerId: gemini_byok` sem credenciais |

**COMPROVADO:** BYOK não persiste conversas em PG nas migrations 030–052 auditadas indiretamente (métricas técnicas apenas).  
**NÃO IMPLEMENTADO:** store multi-tenant de conversas.

---

## 9. Matriz de permissões

Legenda: ✅ existente comprovado | ⚠️ parcial | ❌ não comprovado | 🔶 decisão produto

| Ação | Proprietário academia | Professor | PT independente | PT na academia | Aluno | Super Admin |
|------|----------------------|-----------|-----------------|----------------|-------|-------------|
| Consultar dados aluno | ✅ `listCompanyStudents` (staff) | ⚠️ flags trainer | ❌ heurística PT | ⚠️ membership | ✅ próprio perfil | ✅ super-admin |
| Histórico treinos | ⚠️ IndexedDB local + cloud parcial | ⚠️ | ❌ | ❌ | ⚠️ local | 🔶 |
| Atribuir treinos | ⚠️ UI treinos | ⚠️ | 🔶 | 🔶 | ❌ | 🔶 |
| Modificar treinos | ⚠️ `preconfiguredWorkoutService` | ⚠️ | 🔶 | 🔶 | 🔶 próprios | 🔶 |
| Registrar execução | ⚠️ IndexedDB | ❌ | ❌ | ❌ | ⚠️ | ❌ |
| Evolução | ⚠️ `weight_history` | ⚠️ permissão dados | ❌ | ❌ | ⚠️ | 🔶 |
| Observações profissionais | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| **Contexto Coach** | ❌ | ❌ | ❌ | ❌ | ⚠️ BYOK + escopo fraco | ❌ |
| Conversas Coach | ❌ multi-tenant | ❌ | ❌ | ❌ | ⚠️ RAM/IDB | ❌ |

**BYOK (`invokeAiWithPolicy`):** apenas **aluno elegível** — staff **não** usa Coach BYOK hoje (**COMPROVADO** `invokeAiWithPolicy.ts` L95–104).

---

## 10. Auditoria de segurança

| Ameaça | Estado | Severidade |
|--------|--------|------------|
| `companyId` arbitrário | Mitigado se licença ativa (**COMPROVADO** teste 5.3) | Média |
| Escopo kind falso com company válida | **NÃO MITIGADO** | Média |
| `student_personal` sem amarração | BYOK só aluno; dados podem vazar no prompt manual | Média |
| Mistura histórico assistant | **VULNERABILIDADE** local | Alta (futuro cloud) |
| Hat como auth | Mitigado em rotas 049; **Coach ignora** | Alta se migrar sem RPC |
| Confundir elegibilidade IA com dados tenant | **RISCO** documentado | Alta |
| Vínculo revogado + cache | **PARCIAL** | Média |
| Professor acessa aluno não autorizado via Coach tools | **NÃO IMPLEMENTADO** tools | Alta quando existir |

---

## 11. Lacunas de implementação

1. RPC **`resolve_coach_context`** (ou extensão `get_platform_authorization_context`) — **NÃO IMPLEMENTADO**.  
2. Tabela/RPC **personal ↔ cliente** — **NÃO IMPLEMENTADO** (TODO em código).  
3. **AIToolGateway** — **NÃO IMPLEMENTADO**.  
4. Dados IndexedDB com **`company_id`** — **NÃO IMPLEMENTADO**.  
5. Distinção academia vs personal no `validateAIContextScope` — **NÃO IMPLEMENTADO**.  
6. Integração `activeHat` + `ActiveCompanyContext` no gateway — **NÃO IMPLEMENTADO**.  
7. Conversas persistidas multi-realm — **NÃO IMPLEMENTADO**.  
8. Staff usando Coach com dados de alunos — **NÃO IMPLEMENTADO** (produto).

---

## 12. Testes existentes e necessários

### 12.1 Existentes (relevantes)

| Teste | Cobertura | Arquivo |
|-------|-----------|---------|
| Policy BYOK | Elegibilidade aluno | `services/__tests__/studentAiPolicy.test.ts` |
| AI Gateway context | `companyId` fake vs real | `services/ai/__tests__/aiGateway.test.ts` |
| Links RPC contrato | `get_user_company_links` | `services/__tests__/userCompanyLinksService.test.ts` |
| Consumo company | `resolveValidatedStudentCompanyId` | `services/__tests__/consumptionCompanyContext.test.ts` |
| Staff membership | RPC link | `services/__tests__/linkStaffMembershipSecurity.test.ts` |
| Autorização snapshot | Hats/flags | `services/__tests__/authorizationSnapshot.test.ts`, `homeResolver.test.ts` |

### 12.2 Necessários (especificação — não criados)

- Aluno duas companies: contexto A não carrega B.  
- Kind `student_personal_trainer` rejeitado se company não for do PT (quando regra existir).  
- Vínculo revogado entre request e tool call.  
- Troca `activeCompanyId` invalida conversa anterior.  
- Staff professor sem permissão não lista aluno.  
- `resolveCoachContext` ignora `companyId` do body.  
- Regressão BYOK inalterada após contexto.

---

## 13. Compatibilidade com AI Gateway (5.3)

| Componente | Integração proposta | Preservação BYOK |
|------------|---------------------|------------------|
| `completeAI` | Pré-chamar `resolveCoachContext()` → preencher request interno | Policy **depois**, via provider |
| `AIContextBuilder` | Substituir validação cliente por contexto resolvido | Sem credenciais |
| `validateAIContextScope` | Deprecar entrada cliente; manter como assert de consistência | — |
| `GeminiBYOKProvider` | Receber `ResolvedCoachContext` para `scopeInstruction` + metadata | `invokeAiWithPolicy` intacto |
| `AIProviderRegistry` | Sem mudança | — |
| Fallback | **Proibido** | — |
| Ollama | Fora de escopo | — |

**Não migrar** novos chamadores até `resolveCoachContext` existir (**decisão 5.4**).

---

## 14. Riscos e decisões pendentes

| ID | Decisão |
|----|---------|
| D1 | Personal B é `company` separada ou assento na academia? |
| D2 | Aluno dual: conversas duas threads obrigatórias ou seletor único? |
| D3 | Coach para **staff** usa BYOK do staff ou IA plataforma futura? |
| D4 | Unificar legado `student_academy_links` com `company_licenses` no Coach? |
| D5 | Migrar histórico IndexedDB para PG com tenant ou só cloud-forward? |

---

## 15. Plano de implementação incremental (proposta pós-aprovação)

| Fase | Entrega | Depende |
|------|---------|---------|
| **IA-A.5.5** | RPC/servidor `resolveCoachContext` + testes; `AIContextBuilder` consome resolvido; deprecar trust em `scope` do cliente | Aprovação 5.4 |
| **IA-A.5.6** | `conversationId` + store local etiquetado `dataRealmId` | 5.5 |
| **IA-A.5.7** | `AIToolGateway` read-only: treinos `preconfigured_workouts` filtrados | 5.5 |
| **IA-A.5.8** | RPC personal-clientes; cenário C/D | D1, tabela |
| **IA-A.5.9** | Migrar 2º fluxo `completeAI` (ex. assistant) | 5.6–5.7 |
| **IA-A.6+** | Staff coach, RAG exercícios | produto |

---

## 16. Critérios de aceitação (auditoria 5.4)

| Critério | Status |
|----------|--------|
| Perfis inventariados | ✅ §2 |
| Vínculos mapeados | ✅ §3 |
| Autorização documentada | ✅ §4 |
| Cenários A–G | ✅ §6 |
| Separação histórico | ✅ §7 |
| Matriz permissões | ✅ §9 |
| Lacunas segurança | ✅ §10–11 |
| Plano implementação | ✅ §15 |
| Evidências em arquivos/RPC | ✅ ao longo do doc |

---

## 17. Recomendação para próxima etapa

**Aprovar este relatório** e, em seguida, autorizar **IA-A.5.5**: implementar **`resolveCoachContext`** (RPC Postgres preferencial, espelhando `user_has_active_student_license` / `user_has_active_company_membership` de `025_multi_tenant_usage_and_platform_links.sql` L32–76) e refatorar **`AIContextBuilder`** para **não confiar** em `AIContextScope` vindo do browser.

**Não iniciar** migração massiva para `completeAI`, **não** alterar BYOK, **não** implementar Ollama nesta sequência.

---

## Anexo — Matriz perfil × vínculo × fonte

| Perfil | Vínculo principal | RPC / tabela | Hat típico |
|--------|-------------------|--------------|------------|
| Aluno academia | `company_licenses` | `get_user_company_links` | `student_academy` |
| Aluno B2C | — | perfil | `student_b2c` |
| Owner | `company_memberships.role=owner` | idem | `gym_admin` |
| Professor | `membership instructor/trainer` | idem | `gym_trainer` |
| Personal staff | `membership personal_trainer` | idem | `personal` |
| Personal clientes | `activation_codes` (frágil) | SELECT ad hoc | — |
| Super admin | `platform_admin_roles` | `get_platform_authorization_context` | `platform_master` |

---

*Fim do relatório IA-A.5.4. Aguardar aprovação explícita para implementação.*