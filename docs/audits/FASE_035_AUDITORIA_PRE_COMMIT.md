# FASE 035 — Auditoria final e preparação para commit local

**Data:** 2025-12-02  
**Escopo:** READ-ONLY (sem commit, push, deploy, SQL, Hosted ou alteração de código)  
**Base:** Fases 031, 031.2, 032 (auditoria), 033, 034

---

## 1. Resumo executivo

O cliente **FitCoach.IA** está consolidado como plataforma de **treinamento físico**: rotas nutricionais principais removidas ou redirecionadas para `#/wellness`, assistente **`TrainingCoachAssistant`** com `trainingContextService`, sem `logMeal`, sem páginas gerador/analisador e sem integração MyFitnessPal. Satélites (widgets, notificações, integrações) não expõem fluxos nutricionais executáveis.

**Build:** OK. **Testes de serviço:** 106/106. **Jest completo:** 19 falhas em testes React UI (pré-existentes). **TypeScript:** 1132 erros (inalterado vs Fase 034; dívida histórica).

**Recomendação:** O conjunto das Fases 031–034 é **elegível para um commit temático** após você executar localmente `git status` / `git diff` (o Git CLI falhou neste ambiente — ver §3). **Não autorizar commit** nesta fase.

---

## 2. Auditoria Git

### 2.1 Comandos solicitados

| Comando | Resultado neste ambiente |
|---------|---------------------------|
| `git status` | **Não executado** — `git.exe` retorna `BUG (fork bomb)` |
| `git diff` | Idem |
| `git diff --stat` | Idem |
| `git diff --check` | Idem |
| `git log` | Idem |

**Evidência alternativa:** existe repositório em `D:\FitCoach.IA-main\.git` com `HEAD` → `refs/heads/main`.

### 2.2 Ação obrigatória antes do commit (no seu terminal)

Execute na raiz do projeto:

```powershell
git status
git diff --stat
git diff --check
git log -10 --oneline
```

Classifique manualmente:

1. **Fases 031–034** — inventário consolidado abaixo (§9).
2. **Alterações anteriores** — aparecerão no diff contra último commit; **separar** se misturadas.
3. **Fora do escopo nutrição** — ex.: `openGym-main/`, `dist/`, `node_modules/`, `.env.local`, artefatos de build.
4. **Documentação** — `docs/audits/FASE_031*.md` … `FASE_035*.md`, logs TSC opcionais.
5. **Não commitar** — secrets, saídas geradas grandes se a política do repo as ignorar (`dist/`, `*.local`).

**Nenhum** comando destrutivo (`reset`, `checkout --`, `clean`) foi utilizado.

---

## 3. Inventário consolidado de alterações (Fases 031 → 034)

### 3.1 Removidos (referência histórica)

- `components/chatbot/NutriAssistantUnified.tsx` (e páginas/serviços nutri dedicados citados na Fase 031: `GeneratorPage`, `AnalyzerPage`, `SmartMealPage`, `recipeService`, etc.) — **ausentes** no tree atual (`grep`/`glob` confirma).

### 3.2 Criados

| Arquivo | Fase |
|---------|------|
| `components/chatbot/TrainingCoachAssistant.tsx` | 031 |
| `services/trainingContextService.ts` | (núcleo treino, pré-031) |
| `docs/audits/FASE_031_REMocao_MODULO_NUTRICAO.md` | 031 |
| `docs/audits/FASE_031_2_LIMPEZA_RESIDUAL_NUTRICAO.md` | 031.2 |
| `docs/audits/FASE_032_AUDITORIA_CONSOLIDACAO_FITCOACH.md` | 032 |
| `docs/audits/FASE_033_LIMPEZA_LOCAL_LEGADO_NUTRICAO.md` | 033 |
| `docs/audits/FASE_034_LIMPEZA_SATELITES_FITCOACH.md` | 034 |
| `docs/audits/FASE_034_tsc_output.txt` | 034 (gerado) |

### 3.3 Modificados — Fase 031 / 031.2 (núcleo produto)

`App.tsx`, `AGENTS.md`, `README.md`, `public/manifest.json`, `components/layout/Layout.tsx`, `components/layout/Sidebar.tsx`, `chatbot/services/geminiService.ts`, `components/LiveConversation.tsx`, `components/chatbot/ChatbotPopup.tsx`, `services/geminiService.ts`, `services/offlineService.ts`, `services/assistantService.ts`, `services/trialAccessService.ts`, `services/trialLimitsService.ts`, `services/permissionsService.ts`, `types.ts`, `context/UserContext.tsx`, `services/studentManagementService.ts`, `services/supabaseService.ts`, `services/demoService.ts`, `pages/LandingPage.tsx`, `pages/PrivacyPage.tsx`, `pages/PremiumPage.tsx`, `pages/ChallengesPage.tsx`, `components/WelcomeSurvey.tsx`, `components/ChatAssistant.tsx`, `components/TrialExpiredPaywall.tsx`, `components/SubscriptionSuccessModal.tsx`, `services/onboardingService.ts`, `services/wellnessOfflineService.ts`, `components/wellness/WellnessTipsCard.tsx`, `locales/pt.json`, `locales/en.json`, `locales/es.json`, `services/i18nService.ts`, `docs/CODIGO_WEBHOOK_LIMPO.ts`, `GUIA_DIVULGACAO_E_ATENDIMENTO_CLIENTE.md`, `services/exemploAtualizacaoChamadasIa.ts`

### 3.4 Modificados — Fase 033 (legado local / billing cliente)

`services/migrationService.ts`, `services/databaseService.ts`, `types.ts` (remoção tipos `Meal*`), `services/subscriptionService.ts`, `hooks/useSubscription.ts`, `hooks/useAccess.ts`, `hooks/usePremiumAccess.ts`, `services/usageLimitsService.ts`, `utils/quotas.ts`, `utils/featureValidation.ts`, `components/ProtectedFeature.tsx`, `services/demoService.ts`, `services/gamificationService.ts`, `components/CreatePostModal.tsx`, `components/PostCard.tsx`, `components/AppointmentModal.tsx`, `components/CreateGroupModal.tsx`

### 3.5 Modificados — Fase 034 (satélites)

`services/widgetService.ts`, `services/integrationService.ts`, `services/calendarService.ts`, `services/notificationService.ts`, `components/NotificationSettings.tsx`, `services/mobileService.ts`, `services/filterService.ts`, `services/marketplaceService.ts`, `services/i18nService.ts`, `services/supportService.ts`

### 3.6 Fase 032

Somente relatório READ-ONLY — **sem diff de código** atribuível.

### 3.7 Alterações provavelmente **fora** do commit temático

| Item | Motivo |
|------|--------|
| `openGym-main/**` | Projeto irmão / nutrição própria — não é o web app FitCoach |
| `dist/**` | Artefato de build |
| `node_modules/**` | Dependências |
| `.env`, `.env.local` | **Nunca** commitar secrets |
| Outras mudanças não listadas no `git diff` | Revisar caso a caso |

---

## 4. Auditoria funcional (preservação)

| Domínio | Status | Evidência |
|---------|--------|-----------|
| Autenticação / login | Preservado | `LoginPage` no bundle build; guards em `App.tsx` |
| Academias / multi-tenant | Preservado | `GymAdminPage`, `academyAccessService`, testes `academyAccessConfidentiality`, `consumptionCompanyContext` |
| PT / professores / alunos | Preservado | `TrainerWorkoutPage`, `StudentManagementPage`, `personalTrainerService` |
| Treinos / biblioteca / pré-configurados | Preservado | Chunks `PreconfiguredWorkoutsPage`, `LibraryPage`, `workoutCatalogService` |
| Calendário / desafios | Preservado | `CalendarPage`, `ChallengesPage` |
| Relatórios / análise | Preservado | `ReportsPage`, `AnalysisPage` |
| Wellness / planos | Preservado | `WellnessPlanPage`, redirects legados → wellness |
| **TrainingCoachAssistant** | Ativo | `Layout.tsx` + `trainingContextService` |
| IA treino | Preservado | `geminiService`, `novoAiAccessService`, limites em testes 106/106 |
| Deep links nutri | Neutralizados | `App.tsx` `legacyNutritionRoutes` → `#/wellness` |

**Imports órfãos de módulos nutri removidos:** não encontrados (`recipeService`, `GeneratorPage`, `logMeal`, `Nutri*.tsx`).

---

## 5. Auditoria da remoção nutricional

### 5.1 Grep executável (`*.ts` / `*.tsx`)

| Padrão | Encontrado? | Classificação |
|--------|-------------|---------------|
| `logMeal` | Não | — |
| `scheduleMealReminder` | Não | — |
| `connectMyFitness` / `MyFitnessPal` (código) | Não | — |
| `nutrition-1` | Não | Removido Fase 034 |
| `photoAnalysis` (billing ativo) | Não | Removido Fase 033 |
| `recipeService` / `GeneratorPage` | Não | Removido Fase 031 |
| `allowMealPlans?` | `types.ts` | **Compatibilidade histórica** (opcional, ignorado) |
| `allowPhotoAnalysis?` | `types.ts` | Idem |
| `nutrition` (tipo) | `widgetService`, `calendarService`, `communityService` | **Dados/UI legado** — sem criação ativa |
| `meal` | `PostCard`, `exportService`, `filterService`, `gamificationService` union | **Histórico / tipos legados** |
| `mealsPerDay` | `Onboarding.tsx`, `types.ts` | **Compartilhado** — enquete hábitos, não produto meal plan |
| `trainingContextService` “nutrição” | Prompt anti-nutrição | **Comportamento desejado** |

**Conclusão:** Não há **funcionalidade nutricional ativa** no cliente (geração de plano, log de refeição, análise de prato, integração MFP, widget nutri visível).

### 5.2 UI residual (não bloqueante)

- `ExportModal`: opção `meals` exporta dados legados se existirem — **histórico**.
- `Onboarding`: `mealsPerDay` — campo numérico; sem rota para plano alimentar.

---

## 6. Dados e compatibilidade

| Item | Tratamento |
|------|------------|
| IndexedDB `mealPlans`, `mealAnalyses`, `recipes` | Stores preservadas; **sem API pública** CRUD (Fase 033) |
| Widgets JSON `nutrition` | Sanitizados na carga (`visible: false`) — Fase 034 |
| Posts `meal` | Leitura + label “Registro (legado)” |
| Calendário `type: nutrition` | Cor/label legado |
| `migrationService` | Não envia meal* ao Supabase |
| `backupService` | Restaura meal* se presente no backup |
| WelcomeSurvey keys antigas | Mantidas para não invalidar localStorage |

**Nenhuma exclusão de dados** realizada neste ciclo de fases.

---

## 7. Segurança e billing

| Área | Alterado nas Fases 031–034? | Observação |
|------|----------------------------|------------|
| `supabase/functions/*` webhooks Stripe/Cakto | **Não** (não listado nos diffs das fases) | Confirmar com `git diff` local |
| `stripeCheckoutService`, `caktoService` | **Não** nos pacotes 033/034 | Testes `caktoWebhookSecret`, `applyPaidRecharge` passando |
| RLS / migrations SQL | **Não** | Restrição do projeto |
| `subscriptionService` features | Fase 033 removeu `photoAnalysis` do **modelo cliente** | JSON SQL legado no repo ainda menciona nutri — **E** |
| Academia / activation codes | Testes 106/106 incluem confidencialidade e join codes | Sem regressão detectada |
| `platformAuthorizationService` | Sem alteração atribuída 033/034 | Teste passando |

**Nenhuma alteração indireta intencional** em isolamento multi-tenant ou consumo RPC identificada nesta auditoria.

---

## 8. Resultados dos testes (Fase 035)

| Comando | Resultado | Baseline |
|---------|-----------|----------|
| `npm run build` | **OK** | Fase 034 OK |
| `npm test -- services/__tests__` | **106/106** | Idem |
| `npm test` (completo) | **125** testes: **106 pass**, **19 fail**; **5** suites UI fail | Fase 031: 19 fails `React.act` |
| `npx tsc --noEmit` | **1132** erros (reutilizado `FASE_034_tsc_output.txt` — **sem diff de código** desde 034) | Fase 034: 1132 |
| `git diff --check` | **Não executado** (Git CLI indisponível) | — |

### 8.1 Falhas Jest (independentes da limpeza nutri)

Suites: `components/ui/Alert.test.tsx`, `Button.test.tsx`, `Card.test.tsx`, `Toast.test.tsx` (e duplicatas em `__tests__`). Erro típico: **`React.act` não encontrado** — ambiente React 19 / setup Jest.

### 8.2 TypeScript — origem dos erros

| Categoria | Exemplos | Relação com Fases 031–034 |
|-----------|----------|---------------------------|
| Componentes UI / `ErrorBoundary` | `Property 'state' does not exist` | **Independente** |
| `User` / tipos perfil | `Property 'id' does not exist` | **Independente** |
| Gemini / `@google/genai` | `LiveSession` export | **Independente** |
| Postgrest `never` | migrations typing | **Independente** |
| Capacitor | módulo ausente | **Independente** |
| **Limpeza nutri** | `gamificationService.ts(308)` union inclui `'meal'` vs tipo `'streak'` | **1 erro** ligado a refatoração gamificação (Fase 033) — cosmético no TSC, não bloqueia build |

**Nenhuma correção** aplicada nesta fase (conforme restrição).

---

## 9. Arquivos elegíveis para o futuro commit

**Sugestão de escopo do commit temático** (após validar com `git diff`):

- Todo o bloco §3.3 + §3.4 + §3.5.
- Documentação `docs/audits/FASE_031*.md` … `FASE_035_AUDITORIA_PRE_COMMIT.md`.
- Opcional: `docs/audits/FASE_034_tsc_output.txt` (rastreabilidade; arquivo grande).

**Mensagem sugerida (rascunho, não executar):**

> Consolidar remoção do módulo nutricional no cliente e alinhar satélites ao produto exclusivamente de treino, preservando dados históricos e billing.

---

## 10. Arquivos que devem ficar **fora** do commit

- `.env.local`, credenciais, chaves API.
- `node_modules/`, `dist/` (se não versionados pela política do repo).
- `openGym-main/` (a menos que o projeto intencionalmente versione o monorepo completo — **não recomendado** para commit “só FitCoach web”).
- Mudanças locais não relacionadas detectadas no `git diff` (WIP, formatação massiva, etc.).
- Artefatos pessoais / logs fora de `docs/audits/`.

---

## 11. Riscos identificados

| Risco | Severidade | Mitigação |
|-------|------------|-----------|
| Git não auditado por CLI neste ambiente | **Alto** para commit | Usuário roda `status`/`diff` antes do stage |
| JSON de planos / SQL no repo ainda cita `meal_plans` | Baixo no cliente | Fase Hosted futura |
| `ExportModal` / backup meal* | Baixo | Export legado consciente |
| TSC 1132 erros | Médio dívida | Não bloqueia Vite build |
| Jest UI 19 fails | Baixo | Pré-existente |
| WelcomeSurvey IDs reutilizados | Baixo | Documentado Fase 031.2 |

---

## 12. Recomendação final

1. **Aprovar o conteúdo funcional** das Fases 031–034 para versionamento: build e testes de billing/academias estáveis; nutrição inativa no cliente.
2. **Executar localmente** a auditoria Git (§2.2) e **revisar** se há arquivos estranhos no working tree.
3. **Stage seletivo** apenas dos caminhos do §9; excluir §10.
4. **Aguardar autorização explícita** antes de `git commit` (não executado nesta fase).
5. **Pós-commit sugerido (futuro):** corrigir o único erro TSC `streak`/`meal` em `gamificationService`; suite React `act`; catálogo Hosted meal* (staging).

---

**Status:** Relatório entregue. **Commit não autorizado.** Aguardando autorização explícita do usuário.