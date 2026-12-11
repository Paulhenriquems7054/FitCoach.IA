# FASE 032 — Auditoria de consolidação arquitetural do FitCoach.IA

**Data:** 2025-12-02  
**Modo:** READ-ONLY (nenhum arquivo de código alterado; apenas este relatório foi criado)  
**Baseline:** FASE 031 + FASE 031.2 (remoção do domínio nutricional no cliente)

---

## 1. Resumo executivo

O **cliente FitCoach.IA** está **operacionalmente voltado a treino**: rotas nutricionais principais foram removidas, deep links redirecionam para `#/wellness`, o assistente em produção é `TrainingCoachAssistant` com instrução de sistema anti-nutrição (`trainingContextService`), e **não há** `logMeal`, páginas gerador/analisador ou serviços `recipeService` / `nutritionAnalysisService` no tree ativo.

Permanecem **camadas legadas e satélites** que não expõem produto nutricional ao usuário médio, mas ainda aparecem em tipos, IndexedDB, billing (`photoAnalysis`), comunidade/gamificação, migração cloud e SQL versionado. A pasta **`openGym-main/`** é projeto irmão com domínio de nutrição próprio — **fora do escopo** do produto FitCoach web.

| Pergunta (critério §12) | Resposta curta |
|------------------------|----------------|
| 1. Livre de nutrição **ativa** no cliente? | **Sim**, para fluxos acessíveis (rotas, IA coach, premium copy principal). Resíduos **B/C/D** persistem. |
| 2. Referências interferem em **regras de negócio**? | **Parcial**: `photoAnalysis` / quotas de foto e JSON de planos em migrations ainda definem catálogo; **sem UI** que consuma análise de prato. |
| 3. O que remover no futuro? | IndexedDB meal/recipe, APIs mortas em `databaseService`, tipos `Meal*`, flags `photoAnalysis`, posts `meal` na comunidade, `migrationService` meal → Supabase. |
| 4. Treino **preservado**? | **Sim** — academias, alunos, wellness, biblioteca, pré-configurados, calendário, desafios, relatórios, assistente. |
| 5. Riscos multi-tenancy? | **Médio** — testes de serviço passam; coexistência `gym_id` / `academy_id` e scripts legados de RLS documentados; Hosted **não validado** aqui. |
| 6. Falta para consolidar SaaS só treino? | Limpeza local faseada (tipos, IndexedDB, billing flags, UX satélite), depois planejamento Hosted. |
| 7. Próxima fase mais segura? | **Fase A:** remoção de compatibilidade **local** sem consumidor (IndexedDB + tipos + dead code), sem SQL. |

---

## 2. Escopo e limitações

- **Analisado:** repositório local (`D:\FitCoach.IA-main`), exceto escopo reduzido em `openGym-main/` (citado como terceiro).
- **Não analisado:** Supabase Hosted (tabelas/colunas/RLS/RPC **não confirmadas** em runtime remoto).
- **Comandos executados (somente leitura/verificação):**

| Comando | Exit | Resultado |
|---------|------|-----------|
| `npm run build` | 0 | Build production OK (~1m 21s) |
| `npm test -- services/__tests__` | 0 | 20 suites, **106** testes OK |
| `npm test` (suíte completa) | 1 | 20 OK, **5 falhas** (`React.act is not a function` — ambiente React/Jest) |
| `npx tsc --noEmit` | 2 | **1136** erros (`error TS`) |
| `npm run lint` | — | **Não definido** em `package.json` |

Saída TSC anterior persistida em `docs/audits/FASE_031_2_tsc_output.txt` (1137 linhas na Fase 031.2); recontagem atual: **1136**.

---

## 3. Inventário nutricional — visão por classe

Legenda: **A** executável · **B** residual · **C** compatibilidade dados · **D** compartilhado · **E** histórico · **F** investigar

### 3.1 Ausência confirmada (produto ativo)

| Termo / artefato | Evidência | Classe |
|------------------|-----------|--------|
| `logMeal`, `useMealLogging` | 0 ocorrências em `chatbot/` e TS ativo | — removido |
| `GeneratorPage`, `AnalyzerPage`, `SmartMealPage` | 0 arquivos; 0 imports lazy | — removido |
| `recipeService`, `nutritionAnalysisService`, `dailyLogService` | 0 arquivos | — removido |
| Rotas ativas `#/generator` etc. | `App.tsx` L590–596: redirect `#/wellness` | **B** (shim) |

### 3.2 Itens representativos (não exaustivo — busca global 2025-12-02)

| Arquivo | Linha (aprox.) | Trecho / papel | Classe | Consumidor ativo? | Recomendação |
|---------|----------------|----------------|--------|-------------------|--------------|
| `types.ts` | 119–121 | `allowMealPlans?`, `allowPhotoAnalysis?` | **C** | `normalizeDataPermissions` ignora | Manter até limpar perfis; remover tipo depois |
| `types.ts` | 202–276 | `Meal`, `MealPlan`, `GeminiMealPlanResponse`, `Recipe` | **B/C** | Só `databaseService` / `migrationService` | Fase limpeza tipos |
| `types.ts` | 110–112 | `photosAnalyzedToday`, `lastPhotoAnalysisDate` | **D** | `usageLimitsService`, `usePremiumAccess` | Renomear/deprecar ou remover com feature |
| `databaseService.ts` | 9–11, 196–210, 1301–1472 | Stores `mealPlans`, `mealAnalyses`, `recipes` + CRUD | **B** | **Só** `migrationService`, `backupService` | Remover stores/API se migração descontinuada |
| `migrationService.ts` | 134–175 | `.from('meal_plans')` / `meal_analyses` | **F** | Invocação manual/admin? | Confirmar quem chama; desabilitar push nutrição |
| `backupService.ts` | 62–133 | Backup chaves `mealPlans` etc. | **B** | Export/restore usuário | Alinhar com IndexedDB |
| `subscriptionService.ts` | 15, 69, 214… | `photoAnalysis: boolean` | **D** | `featureValidation`, hooks | Renomear para `workoutAnalysis` ou remover flag órfã |
| `utils/quotas.ts` | 7, 80 | `photoAnalysisPerDay` | **D** | Não usado por páginas removidas | Deprecar |
| `hooks/usePremiumAccess.ts` | 122–131 | `canAnalyzePhoto()` | **B** | **Sem** import em páginas | Dead API |
| `usageLimitsService.ts` | 66–75 | `incrementPhotoAnalysisCount` | **B** | Sem caller UI | Dead API |
| `components/ChatAssistant.tsx` | 1–31 | Comentário “nutricionista”; props `onMealLogged` | **B** | Wrapper → `ChatbotPopup`; props não usadas | Limpar copy/tipos |
| `components/wellness/WellnessTipsCard.tsx` | 23 | `recuperacao ?? nutricao` | **C** | Wellness UI | Manter fallback |
| `locales/*.json` | `smartMeal`, `meal_plan` | Chaves legadas, texto treino | **C** | i18n se referenciado | Renomear chaves em fase UX |
| `services/i18nService.ts` | 114 | chave `nutrition` → label “Sessões” | **C/D** | Dashboard i18n embutido | Renomear chave interna |
| `services/onboardingService.ts` | 35 | “treino e **nutrição** inteligente” | **B** | Onboarding steps | Corrigir texto |
| `PostCard.tsx`, `CreatePostModal.tsx` | meal tipo post | Comunidade | **B** | Comunidade **sem** rota em `App.tsx` | Remover opção ou módulo inteiro |
| `gamificationService.ts` | 139–152, 260 | achievements `meal_count` | **B** | Possível UI desafios | Substituir por treino |
| `AppointmentModal.tsx` | 126 | `<option value="nutrition">` | **B** | Calendário se ativo | Trocar por consultoria treino |
| `chatbot/services/geminiService.ts` | 707–709 | Tools: web + maps apenas (live) | **—** | Treino/voz | OK |
| `services/trainingContextService.ts` | 8–21 | Prompt anti-nutrição | **—** | `TrainingCoachAssistant` | OK |
| `supabase/*.sql` | vários | `meal_plans`, `trial_meal_plan_count` | **E** | Migrations versionadas | Plano Hosted futuro |
| `openGym-main/**` | — | Domínio openNutrition | **E/F** | Não é FitCoach app | Ignorar ou submodule futuro |

**Contagem auxiliar (rg, excl. `openGym-main`, `docs`, `*.md`):** `logMeal` 0 arquivos; `mealPlan` 3 arquivos (`databaseService`, `migrationService`, `backupService`).

---

## 4. Matriz de dependências (modelo de dados local)

| Estrutura | Origem | Consumidores (frontend) | Dependências | Recomendação |
|-----------|--------|-------------------------|--------------|----------------|
| IndexedDB `mealPlans` | `databaseService` schema | `getMealPlans` → `migrationService`; `backupService` | Tipos `MealPlan` | **Remover** após desligar migração |
| IndexedDB `mealAnalyses` | idem | `migrationService`, backup | `MealAnalysisResponse` | idem |
| IndexedDB `recipes` | idem | `migrationService`, backup | `Recipe` | idem |
| `users.usageLimits.photosAnalyzedToday` | `types.ts` / perfil | `usageLimitsService`, `usePremiumAccess` | Nenhuma página analisador | **Deprecar** |
| `subscription.features.photoAnalysis` | `subscriptionService` | `featureValidation`, tests | JSON planos em SQL legado | Alinhar catálogo comercial |
| `data_permissions` legadas | Supabase perfil | `normalizeDataPermissions` | Perfis antigos | **C** até migration perfil |
| `dicas_inteligentes.nutricao` | Wellness plans IA/offline | `WellnessTipsCard` (fallback) | JSON em IndexedDB/Supabase wellness | Manter fallback; novos usam `recuperacao` |
| Supabase `meal_plans` (referência) | migrations SQL | `migrationService.ts` (client) | Hosted **não validado** | Fase DB planejada |
| Edge Functions | `supabase/functions/` | — | **Sem** match `meal_plan` no grep local | INFORMATIVO |

---

## 5. Auditoria funcionalidades de treino (preservadas)

### 5.1 Gestão de academias / multi-tenant (evidência código)

- Páginas/serviços presentes: `GymAdminPage`, `StudentManagementPage`, `studentManagementService`, `academyAccessService`, `gymSubscriptionService`, `companyService`, `activationCodeService`.
- Testes de referência: `academyAccessConfidentiality`, `subscriptionValidationMultiAcademy`, `studentListingSecurity`, `platformAuthorization` — **passando** em `services/__tests__`.
- `preconfiguredWorkoutService.ts` filtra por `gym_id` (L45, L149) — evidência de isolamento por academia no treino pré-configurado.

### 5.2 Personal trainers e alunos

- `personalTrainerService`, vínculos `userCompanyLinksService`, `ActiveCompanyContext`, `consumptionCompanyContext` integrados ao consumo de IA.
- Login/activation flows em `LoginPage`, `AcademyJoinPage`, `ActivationSuccessPage` (lazy em `App.tsx`).

### 5.3 Treinamento (núcleo produto)

| Área | Rota / artefato | Estado |
|------|-----------------|--------|
| Plano wellness | `#/wellness` → `WellnessPlanPage` | Ativo |
| Treinos PT | `TrainerWorkoutPage` | Ativo |
| Pré-configurados | `PreconfiguredWorkoutsPage` | Ativo |
| Biblioteca | `LibraryPage` | Ativo |
| Análise progresso | `AnalysisPage` | Ativo |
| Calendário | `CalendarPage` | Ativo |
| Desafios | `ChallengesPage` (desafios reformulados 031.2) | Ativo |
| Relatórios | `ReportsPage` + `usageLimitsService` (reports) | Ativo |

### 5.4 Assistente de IA

| Canal | Implementação | Orientação treino |
|-------|---------------|-------------------|
| Layout global | `TrainingCoachAssistant` (`Layout.tsx`) | `buildTrainingSystemInstruction` |
| Popup legado | `ChatbotPopup` / `ChatAssistant` wrapper | Personalidades `chatbot/geminiService` genéricas; **não** meal tools |
| Live audio | `startLiveAudioSession` | Tools: **searchWeb**, **searchMaps** opcionais; voz via `trainingContextService` no coach principal |
| Texto (serviço app) | `assistantService.ts` | `trainingCoach` default; proíbe dietas no prompt |

**Risco médio:** `ChatbotPopup` ainda permite personalidades `businessExpert` etc. — não nutricionais, mas não especializadas em treino. **INFORMATIVO.**

Não foram feitas chamadas pagas à API Gemini nesta auditoria.

---

## 6. Billing, trial e permissões

| Item | Estado pós-031.2 | Interfere negócio? | Nota |
|------|------------------|--------------------|------|
| `trialLimitsService` | Só **voz** | Não para meal/plan | Colunas trial meal/photo podem existir no Hosted (não validado) |
| `trialAccessService` | Sem `meal_plan` / `photo_analysis` no tipo `Feature` | Não | OK |
| `subscriptionService.photoAnalysis` | Ainda `true/false` por plano | **Potencial** se reativar UI | Sem página consumidora |
| `ProtectedFeature` | Aceita `photoAnalysis` | Não | Só citado em **docs**, não em `pages/` |
| `permissionsService` | 3 flags treino/chat/peso | Não | OK |
| Stripe/Cakto / webhooks | Não inspecionados em runtime | — | Sem alteração permitida |

**Conclusão billing:** catálogo lógico ainda **carrega** feature de foto; **não bloqueia** treino, mas gera **inconsistência de produto** (MÉDIO).

---

## 7. Multi-tenancy e segurança (read-only)

| Tema | Evidência | Risco |
|------|-----------|-------|
| Consumo IA por empresa | `consumptionCompanyContext`, `academiaLimitsService` + testes | BAIXO (com testes) |
| Coexistência `gym_id` / `academy_id` | `supabaseService` comentários legados; múltiplos serviços | MÉDIO — dívida de nomenclatura |
| Dados nutrição em scripts RLS antigos | `docs/audits/FASE_025_*.md`, `migration_rls_multi_tenant_completo.sql` | **ALTO** se reaplicar script legado (histórico) |
| `migrationService` envia meal para cloud | Cliente ainda capaz se invocado | **ALTO** operacional se UI expuser migração |
| Aluno vê treinos | `preconfiguredWorkoutService` por `gym_id`; testes academia | MÉDIO — validar em staging Hosted |

**Não** foram executadas substituições de campos nem validação no Hosted.

---

## 8. TypeScript e testes — análise

### 8.1 Volume e concentração

- **1136** erros `tsc` reproduzidos em 2025-12-02.
- Top arquivos por contagem (inclui testes com tipagem fraca): `couponArchitecture.test.ts` (100), `LoginPage.tsx` (42), vários `services/__tests__/*` (26–40), `supabaseService.ts` (30).

### 8.2 Relação com Fases 031 / 031.2

- Grep na saída TSC: **~8** linhas citando `meal` / `meal_plans` / `meal_analyses` (ex.: `migrationService.ts`, `gamificationService.ts` tipo `meal`).
- Erros dominantes: `LiveSession` em `@google/genai`, `User.id`, Supabase `never`, `ErrorBoundary` / React 19, **não** regressão massiva de imports nutricionais removidos.
- **Build Vite passa** apesar do `tsc` — esperado em projeto com dívida de tipos.

### 8.3 Testes

| Suíte | Resultado |
|-------|-----------|
| `services/__tests__` | **106/106** OK (referência confiável AGENTS.md) |
| Jest completo | 19 falhas em 5 suites (React Testing Library / `React.act`) — **pré-existente** |

---

## 9. Matriz final de consolidação

| Área | Estado atual | Risco | Evidência | Próxima ação |
|------|--------------|-------|-----------|----------------|
| Nutrição no frontend (rotas/IA) | Removida; redirect wellness | BAIXO | `App.tsx`, sem `logMeal` | Manter redirects |
| Nutrição nos serviços | CRUD IndexedDB + migração | MÉDIO | `databaseService`, `migrationService` | Fase A local |
| IndexedDB meal/recipe | Schema + funções vivas | MÉDIO | grep consumidores | Remover com backup |
| Tipos legados `Meal*` | Presentes | BAIXO | `types.ts` | Consolidar tipos treino |
| Billing e trial | `photoAnalysis` órfão | MÉDIO | `subscriptionService` | Fase billing |
| Assistente IA | Treino-first | BAIXO | `trainingContextService` | Opcional: unificar personalidades |
| Gestão academias | Ativa + testada | BAIXO | páginas + `__tests__` | Staging Hosted |
| Personal / alunos | Ativa | BAIXO | serviços vínculo | — |
| Treinos | Núcleo íntegro | BAIXO | rotas lazy | — |
| Multi-tenancy | Testes OK; legado SQL | MÉDIO–ALTO | FASE 025 doc | Não reaplicar scripts nutri |
| Segurança | Sem mudanças nesta fase | — | testes serviço | Auditoria Hosted separada |
| Testes e TypeScript | Build OK; tsc 1136 | MÉDIO | comandos §2 | Fase dívida TS |

---

## 10. Plano recomendado — próximas fases (não autorizadas)

1. **Fase 033 — Limpeza local sem Hosted:** remover APIs IndexedDB meal/recipe, callers em `migrationService`/`backupService`, dead hooks `canAnalyzePhoto`; ajustar copy residual (`onboardingService`, `ChatAssistant`).
2. **Fase 034 — Tipos e contratos:** podar `Meal*`, `usageLimits` foto, enums comunidade `meal`; alinhar `gamificationService`.
3. **Fase 035 — Billing/trial catálogo:** mapear `photoAnalysis` / JSON planos para features só treino (sem alterar webhooks até staging).
4. **Fase 036 — TypeScript:** metas por arquivo (LoginPage, supabaseService, testes); não misturar com limpeza nutrição.
5. **Fase 037 — Hosted (com autorização):** inventário real `meal_plans`, colunas trial, `ai_usage_logs.feature`; RLS; **somente leitura staging primeiro**.
6. **Fase 038 — Segurança multi-tenant E2E:** cenários academia + personal + aluno com dados treino.
7. **Fase 039 — Go-live identidade:** revisão marketing/docs legados Nutri.IA fora de `docs/audits`.

**Próxima fase mais segura:** **033 (limpeza local sem consumidor)** — não toca Hosted, reduz superfície residual e risco de migração acidental.

---

## 11. Respostas objetivas (critério de conclusão)

1. **Funcionalidades nutricionais ativas no cliente?** Não no fluxo principal; permanecem **módulos satélite** e **dados legados** sem UI de gerador/analisador.
2. **Interferência em regras de negócio?** **Limitada** — flags `photoAnalysis` e migração cloud; não afeta prescrição de treino atual.
3. **Remoção futura segura:** IndexedDB meal*, tipos Meal*, `incrementPhotoAnalysisCount`, achievements `meal_count`, opções comunidade `meal`, chaves i18n `meal_plan`/`smartMeal` (com care).
4. **Treino preservado:** **Sim** — evidência rotas, serviços e testes billing/academia.
5. **Riscos multi-tenancy/autorização:** **Sim, a tratar** em staging — especialmente scripts SQL legados e `migrationService` nutricional.
6. **Falta consolidar:** limpeza local + alinhamento billing + validação Hosted + dívida TS.
7. **Próxima fase:** **033 — limpeza local IndexedDB/tipos/dead code**.

---

## 12. Autorização

Nenhuma implementação foi realizada nesta FASE 032. **Aguardando autorização** para Fase 033 ou demais itens do plano §10.

*Relatório gerado por auditoria automatizada local; Hosted não inspecionado.*