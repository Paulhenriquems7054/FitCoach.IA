# FASE 033 — Limpeza local de estruturas nutricionais legadas

**Data:** 2025-12-02  
**Escopo:** Repositório local (sem Hosted, SQL, migrations, commit ou push)

---

## 1. Resumo executivo

Removido **código executável** nutricional sem consumidor ativo, preservando stores IndexedDB legadas e capacidade de leitura de dados históricos (posts `meal`, backups, perfis com campos opcionais). A migração cloud **não** envia mais `meal_plans` / `meal_analyses` / `recipes`. Flags `photoAnalysis` retiradas do modelo de assinatura e quotas locais.

---

## 2. Inventário inicial (Etapa 1)

### A. IndexedDB (`databaseService.ts`)

| Store | Consumidores antes | Classificação |
|-------|-------------------|---------------|
| `mealPlans`, `mealAnalyses`, `recipes` | `migrationService`, CRUD exportado | **A** (API) · **C** (dados) |
| Criação em `onupgradeneeded` | Sem bump de versão | **C** — mantido |

### B. `migrationService`

| Rotina | Chamada automática? | Classificação |
|--------|---------------------|---------------|
| `migrateAllDataToSupabase` | **Não** (só docs; Admin comentado) | **B→A** |
| Push `meal_plans` / `meal_analyses` / `recipes` | Podia executar se invocado | **A** removido |
| `clearIndexedDBAfterMigration` | Destrutiva se invocada | **B** — não limpa mais stores nutri |

### C. Tipos `Meal*` (`types.ts`)

Consumidores: apenas `databaseService` + `migrationService`. **Removidos** do `types.ts` ( **A** ).

### D. Billing / `photoAnalysis`

Consumidores: hooks, `featureValidation`, `ProtectedFeature` — **sem** `pages/` com `feature="photoAnalysis"`. **Removido** ( **A** ).

### E. Comunidade / gamificação

- Tipo `meal` em `communityService` / `PostCard` — **C** (leitura legado).
- Nova opção “Refeição” removida do `CreatePostModal` (**A**).
- Conquistas/missões nutricionais → treino (**A**).

### F. Onboarding / `ChatAssistant`

Texto “treino e nutrição” e props `onMealLogged` — **A** corrigido.

---

## 3. Matriz de remoção (Etapa 2)

| Elemento | Consumidores | Situação | Ação | Risco |
|---------|--------------|----------|------|-------|
| CRUD meal/recipe `databaseService` | migrationService | Sem UI | **Removido exports** | BAIXO |
| Stores IDB meal* | Nenhum após remoção | Dados históricos | **Manter schema** | BAIXO |
| Migração Supabase meal* | Manual | Executável | **Desativado blocos** | BAIXO |
| `clearIndexedDB` meal stores | Manual | Destrutivo | **Excluir da lista** | BAIXO |
| Tipos `Meal*` | DB legado | Sem TS consumer | **Removidos** | BAIXO |
| `photoAnalysis` billing | Órfão | Sem UI | **Removido** | MÉDIO (JSON Hosted legado) |
| `meal` post novo | Comunidade | Produto | **Removido do select** | BAIXO |
| `meal` post lido | PostCard | Histórico | **Label legado** | BAIXO |
| Backup `mealPlans` keys | backupService | Restauração antiga | **Mantido** | **C** |
| SQL `meal_plans` | migrations | Hosted | **E — não alterado** | — |

---

## 4. Arquivos alterados

| Arquivo | Alteração |
|---------|-----------|
| `services/migrationService.ts` | Sem push nutrição; clear IDB sem stores meal |
| `services/databaseService.ts` | Removidas APIs meal/recipe; stores intactas |
| `types.ts` | Removidos `Meal`, `MealPlan`, `Recipe`, `GeminiMealPlanResponse`, etc. |
| `services/subscriptionService.ts` | Sem `photoAnalysis` em features |
| `hooks/useSubscription.ts`, `useAccess.ts` | Idem |
| `hooks/usePremiumAccess.ts` | Sem `canAnalyzePhoto` |
| `services/usageLimitsService.ts` | Sem contadores de foto |
| `utils/quotas.ts`, `utils/featureValidation.ts` | Sem `photoAnalysis` |
| `components/ProtectedFeature.tsx` | Union sem `photoAnalysis` |
| `services/demoService.ts` | Sem `photoAnalysisPerDay` |
| `services/gamificationService.ts` | Conquistas/missões treino |
| `services/onboardingService.ts` | Copy treino |
| `components/ChatAssistant.tsx` | Wrapper simples |
| `components/CreatePostModal.tsx`, `PostCard.tsx` | Sem novo post meal; label legado |
| `components/AppointmentModal.tsx`, `CreateGroupModal.tsx` | Sem opção nutrição |
| `docs/audits/FASE_033_LIMPEZA_LOCAL_LEGADO_NUTRICAO.md` | Este relatório |

**Nenhum arquivo SQL, migration histórica ou Hosted alterado.**

---

## 5. IndexedDB

- **Versão DB:** inalterada (`DB_VERSION = 4`).
- **Stores:** `mealPlans`, `mealAnalyses`, `recipes` **continuam existindo** no browser de instalações antigas.
- **API pública:** removida — app não lê/escreve mais via TypeScript (dados permanecem no dispositivo).
- **Pendência:** ferramenta futura de exportação legada read-only (opcional).

---

## 6. migrationService

- Migra: peso, chat, wellness (**inalterado**).
- **Não** insere em `meal_plans`, `meal_analyses`, `recipes`.
- Contadores `migrated.mealPlans|mealAnalyses|recipes` permanecem no tipo (sempre 0) para compatibilidade de log.
- `clearIndexedDBAfterMigration` **não** apaga stores nutricionais.

---

## 7. Billing

- `SubscriptionStatus.features` e `AccessStatus.features`: apenas `workoutAnalysis` (+ voz, chat, etc.).
- Stripe/Cakto/webhooks: **não** tocados.
- JSON de planos em SQL legado (`photo_analysis_unlimited`) permanece em arquivos **E**.

---

## 8. Comunidade e gamificação

- Novos posts: tipos treino, progresso, etc. (sem `meal`).
- Posts antigos `type: 'meal'`: exibem **“Registro (legado)”**.
- Conquistas `first-meal` / `meal-tracker` substituídas por sessões de treino (novos IDs).

---

## 9. Dados históricos preservados

- IndexedDB meal/recipe (físico no cliente).
- `backupService` campos opcionais `mealPlans`, `mealAnalyses`, `recipes`.
- `User.usageLimits.photosAnalyzedToday` / `lastPhotoAnalysisDate` opcionais (perfil legado).
- `dataPermissions.allowMealPlans?` / `allowPhotoAnalysis?` em `types.ts`.
- `WellnessTips.nutricao` + fallback UI (FASE 031.2).

---

## 10. Referências remanescentes (pós-limpeza)

| Ocorrência | Classificação |
|------------|---------------|
| Stores IDB + comentários `databaseService` | **C** |
| `migrationService.migrated.meal*` contadores | **D** |
| `communityService` tipo `meal` | **C** |
| `calendarService` `type: 'nutrition'` (cor antiga) | **C** — agendamentos antigos |
| `backupService` meal* | **C** |
| `openGym-main/**` | **Dependência externa** |
| `supabase/*.sql`, docs históricos | **E** |
| Chaves i18n `meal_plan`, `smartMeal` (texto treino) | **D** |

**Nenhum** `saveMealPlan`, `photoAnalysis` ou `logMeal` em `*.ts` / `*.tsx` ativos (exceto docs/audits).

---

## 11. Testes

| Comando | Resultado |
|---------|-----------|
| `npm run build` | **OK** |
| `npm test -- services/__tests__` | **106/106 OK** |
| `npm test` (completo) | **19 falhas** (React.act) — **pré-existente** |
| Testes IDB/migration/billing dedicados | Não há suítes isoladas |
| `npx tsc --noEmit` | **1132** erros (baseline Fase 032: **1136**) |

### Comparação TypeScript

| Métrica | Fase 032 | Fase 033 | Δ |
|---------|----------|----------|---|
| Total `error TS` | 1136 | 1132 | **−4** |
| Erros meal/migration meal | ~8 linhas | 0 linhas meal_plans insert | **eliminados** |
| Novos erros introduzidos | — | Não identificados (Δ negativo pequeno) | — |

Erros dominantes continuam: Supabase `never`, `@google/genai` `LiveSession`, `LoginPage`, testes com tipagem fraca.

---

## 12. Riscos e pendências

| Risco | Nível | Nota |
|-------|-------|------|
| JSON Hosted com `photo_analysis_unlimited` | MÉDIO | Fase billing Hosted |
| Dados meal órfãos no IDB | INFORMATIVO | Sem API; export futuro |
| `calendarService` case `nutrition` | BAIXO | Leitura calendário legado |
| `integrationService` / `widgetService` tipos `nutrition` | BAIXO | Módulos satélite sem rota |

**Aguardando autorização** para Fase 035 (billing Hosted), commit ou deploy.

---

## 13. Funcionalidades de treino

Confirmado preservado: auth, academias, PT, alunos, multi-tenant, assinaturas, treinos, biblioteca, calendário, desafios, relatórios, `TrainingCoachAssistant`, consumo IA de treino.