# FASE 031 — Remoção do módulo de nutrição (cliente)

Data: 2025-12-02  
Escopo: **apenas frontend/serviços TS** — **sem migrations SQL**, **sem alterações no Supabase**.

---

## 1. Inventário e classificação

| Item | Classificação | Ação nesta fase |
|------|---------------|-----------------|
| `pages/GeneratorPage`, `AnalyzerPage`, `SmartMealPage` | **A** — removido do produto | Já excluídas (pré-requisito); rotas lazy removidas de `App.tsx` |
| `components/MealPlan*`, `PlateAnalyzer`, `RecipeCard`, `ShoppingList` | **A** | Já excluídas |
| `NutriVoiceAssistant`, `NutriAssistant` | **A** | Já excluídas |
| `nutriContextService`, `nutritionAnalysisService`, `recipeService`, `dailyLogService` | **A** | Já excluídos |
| `components/chatbot/NutriAssistantUnified.tsx` | **A** | Substituído por `TrainingCoachAssistant.tsx` |
| `services/trainingContextService.ts` | **C** — novo núcleo treino | Criado em fase anterior; usado pelo assistente |
| `services/geminiService.ts` (meal/recipe/chat nutri) | **A/B** | **C** — podado: mantidas funções de treino/wellness/moderação |
| `services/offlineService.ts` (DB alimentos, meal plan offline) | **A** | **C** — podado: wellness re-export, chat offline, relatório semanal |
| `services/assistantService.ts` (`analyzeImage`/`editImage` refeição) | **A** | **C** — removidas funções de foto de refeição; mantido vídeo genérico |
| Rotas `#/generator`, `#/analyzer`, `#/smart-meal` | **A** | Removidas (`App.tsx`, `Sidebar.tsx`) |
| `public/manifest.json` shortcuts nutrição | **A** | Substituídos por wellness/biblioteca |
| `trialAccessService` `meal_plan` / `photo_analysis` | **B** | Removidos do tipo `Feature` (trialLimitsService ainda lê colunas DB) |
| `trialLimitsService`, `migrationService`, `accountDeletionService` | **D** — legado / infra | **Não alterados** (contadores e tabelas ainda existem no banco) |
| IndexedDB keys `mealPlans`, `mealAnalyses`, `recipes` em `databaseService` | **D** | Não alterado nesta fase |
| Comunidade (`PostCard` tipo `meal`), `Onboarding.mealsPerDay` | **D** | Fora do escopo mínimo FASE 031 |
| `chatbot/services/geminiService.ts` (meal logging tools) | **D** | Ainda presente para Live API; desligado via `useMealLogging=false` no assistente |

**Legenda:** **A** = remover do app; **B** = desacoplar UI/rotas mantendo infra; **C** = alterado; **D** = pendente / risco conhecido.

---

## 2. Arquivos removidos (esta continuação)

- `components/chatbot/NutriAssistantUnified.tsx`

---

## 3. Arquivos criados / renomeados

| Arquivo | Descrição |
|---------|-----------|
| `components/chatbot/TrainingCoachAssistant.tsx` | Assistente unificado treino (texto + voz), sem foto/refeição |

---

## 4. Arquivos modificados (principais)

| Arquivo | Mudança |
|---------|---------|
| `components/layout/Layout.tsx` | Import `TrainingCoachAssistant` |
| `App.tsx` | Remove lazy/routes nutrição; remove `onAnalyze` → analyzer na landing |
| `components/layout/Sidebar.tsx` | Remove itens e whitelist `generator` / `analyzer` / `smart-meal` |
| `services/geminiService.ts` | Mantém: `moderateContent`, `generateWeeklyReport`, `generateWellnessPlan`, `getAICoachTip`, `analyzeProgress`, `getApiKey`, `getGeminiClient` |
| `services/offlineService.ts` | Remove meal plan / foto / receitas; mantém wellness, chat offline, relatório |
| `services/assistantService.ts` | Remove `analyzeImageWithAssistant` / `editImageWithAssistant` |
| `services/trialAccessService.ts` | `Feature` sem `meal_plan` e `photo_analysis` |
| `public/manifest.json` | Shortcuts treino |
| `pages/LandingPage.tsx` | Copy treino-only (mínimo) |
| `AGENTS.md` | Descrição produto e rotas |
| `services/exemploAtualizacaoChamadasIa.ts` | Exemplo visão → contexto treino |

---

## 5. Candidatos Supabase (somente documentação — **sem mudanças**)

Tabelas/colunas a revisar em fase futura (hosting/staging):

- `meal_plans`, `meal_analyses`, `recipes`
- `users.trial_meal_plan_count`, `users.trial_photo_analysis_count`
- Logs `ai_usage_logs.feature` com valores legados (`meal_plan`, etc.)
- Features em JSON de planos (`photo_analysis_unlimited`, `meal_plans`)

---

## 6. Resultados de teste e build

| Comando | Exit code | Resultado |
|---------|-----------|-----------|
| `npm test` (suíte completa) | **1** | 20 passed / 5 failed em testes React (`React.act` — dívida conhecida) |
| `npm test -- services/__tests__` | **0** | 20 suites, 106 testes passando |
| `npm run build` | **0** | Vite build OK (~60s) |
| `npx tsc --noEmit` | — | Projeto com dívida de tipos ampla (pré-existente); não bloqueou o build |

---

## 7. Riscos pendentes

1. **Deep links** antigos (`#/generator`, `#/analyzer`, `#/smart-meal`) caem no default do router — considerar redirect para `#/wellness` ou `#/`.
2. **`trialLimitsService`** ainda incrementa contadores de foto/plano no banco se algum código legado chamar APIs — sem UI, risco baixo.
3. **`chatbot/services/geminiService.ts`** mantém tools de refeição na Live API; só desativados no `TrainingCoachAssistant`.
4. **IndexedDB** e **backupService** ainda referenciam chaves de meal plan — dados órfãos no cliente.
5. **Locales** (`sidebar.planGenerator`, etc.) e **Premium/marketing** podem ainda mencionar nutrição.
6. **`PrivacyPage` / `allowMealPlans`** — permissões legadas na UI de privacidade.

---

## 8. Checklist FASE 031 (esta entrega)

- [x] Assistente renomeado e focado em treino
- [x] Rotas e sidebar nutrição removidas
- [x] `geminiService` / `offlineService` / `assistantService` podados
- [x] Manifest e copy mínima
- [x] Build produção OK
- [x] Testes `services/__tests__` OK
- [ ] Limpeza DB / migrations (fora de escopo)
- [ ] Remoção completa referências comunidade/onboarding/privacy (fase seguinte)