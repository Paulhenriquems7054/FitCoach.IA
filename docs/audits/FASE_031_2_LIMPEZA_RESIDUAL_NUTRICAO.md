# FASE 031.2 — Limpeza de referências residuais e consolidação do domínio de treinamento

**Data:** 2025-12-02  
**Escopo:** Repositório local apenas (sem Supabase Hosted, SQL, migrations, commit ou push).

---

## 1. Objetivo

Eliminar referências residuais à nutrição no cliente, mantendo o FitCoach.IA exclusivamente como plataforma de treino físico, academias e assistente de IA de treino.

---

## 2. Arquivos analisados (amostra representativa)

- `App.tsx`, `pages/PrivacyPage.tsx`, `pages/PremiumPage.tsx`, `components/WelcomeSurvey.tsx`
- `components/TrialExpiredPaywall.tsx`, `components/SubscriptionSuccessModal.tsx`, `components/wellness/WellnessTipsCard.tsx`
- `chatbot/services/geminiService.ts`, `components/chatbot/TrainingCoachAssistant.tsx`, `components/LiveConversation.tsx`, `chatbot/components/ChatbotPopup.tsx`
- `services/trialLimitsService.ts`, `services/permissionsService.ts`, `services/assistantService.ts`, `services/wellnessOfflineService.ts`
- `services/studentManagementService.ts`, `services/supabaseService.ts`, `services/demoService.ts`, `services/onboardingService.ts`, `services/i18nService.ts`
- `locales/pt.json`, `locales/en.json`, `locales/es.json`
- `types.ts`, `context/UserContext.tsx`, `pages/ChallengesPage.tsx`
- Documentação: `AGENTS.md`, `README.md`, `docs/GUIA_DIVULGACAO_E_ATENDIMENTO_CLIENTE.md`

---

## 3. Arquivos alterados nesta fase

| Arquivo | Resumo |
|---------|--------|
| `App.tsx` | Redirect `#/generator`, `#/analyzer`, `#/smart-meal` → `#/wellness` |
| `chatbot/services/geminiService.ts` | Remoção total de `logMeal` / meal logging / `useMealLogging` |
| `components/LiveConversation.tsx`, `TrainingCoachAssistant.tsx`, `ChatbotPopup.tsx` | Assinatura `startLiveAudioSession` sem meal |
| `services/trialLimitsService.ts` | Apenas limites de **voz** no trial |
| `services/permissionsService.ts` | `DataPermissions` sem meal/photo; `normalizeDataPermissions` |
| `types.ts` | Permissões legadas opcionais; `WellnessTips.recuperacao` |
| `context/UserContext.tsx`, `studentManagementService.ts`, `supabaseService.ts`, `demoService.ts` | Defaults sem `allowMealPlans` / `allowPhotoAnalysis` |
| `pages/PrivacyPage.tsx` | UI e textos de exportação sem planos alimentares |
| `components/WelcomeSurvey.tsx` | Enquete reorientada a treino; chaves storage legadas mantidas |
| `locales/*.json`, `services/i18nService.ts` | Strings comerciais/navegação sem nutrição |
| `services/assistantService.ts` | Personalidades `trainingCoach`; prompt storage com fallback legado |
| `services/wellnessOfflineService.ts`, `WellnessTipsCard.tsx` | `dicas_inteligentes`: UI **Recuperação** (`recuperacao ?? nutricao`) |
| `pages/PremiumPage.tsx`, `TrialExpiredPaywall.tsx`, `SubscriptionSuccessModal.tsx` | Marketing premium só treino |
| `pages/ChallengesPage.tsx` | Desafios sem meal prep / vegetais |
| `services/onboardingService.ts` | Passo wellness em vez de “Plano Nutricional” |
| `components/ChatAssistant.tsx` | Comentário sem `logMeal` |
| `AGENTS.md`, `README.md`, `GUIA_DIVULGACAO_E_ATENDIMENTO_CLIENTE.md` | Identidade produto treino |
| `docs/CODIGO_WEBHOOK_LIMPO.ts` | Defaults de permissão alinhados |

**Removidos na FASE 031 (referência):** páginas `GeneratorPage`, `AnalyzerPage`, `SmartMealPage`, serviços nutricionais dedicados.

---

## 4. Classificação global (residual pós-031.2)

| Classe | Onde ainda aparece | Ação nesta fase |
|--------|-------------------|-----------------|
| **1 — Ativa** | Nenhuma rota/UI/tool de plano alimentar, `logMeal`, gerador/analisador | Removido/desativado |
| **2 — Residual sem execução** | Comentários em `databaseService`, `migrationService`, tipos `Meal*` em `types.ts` | Mantido (IndexedDB/schema legado) |
| **3 — Compartilhado** | `subscriptionService.photoAnalysis`, `ProtectedFeature`, `quotas.photoAnalysisPerDay` | Mantido (flags de plano; sem UI nutricional) |
| **4 — Histórico/docs** | `docs/audits/FASE_031_*`, SQL trial em `docs/`, `N8N-FLOW-README.md` (Nutri.IA legado) | Mantido para auditoria |
| **5 — Banco legado** | `users.trial_meal_plan_count`, `trial_photo_analysis_count`, tabelas `meal_plans` | Não alterado (restrição Hosted) |

---

## 5. Tratamentos por item do escopo

### A. PrivacyPage e Premium

- Removidos toggles e cópias de **planos alimentares** e **análise de fotos** em `PrivacyPage`.
- `getUserPermissions` + `normalizeDataPermissions` ignoram chaves legadas no JSON salvo.
- Textos em `PremiumPage`, paywalls e modal de assinatura focados em treino/IA de treino.

### B. trialLimitsService

- Funções e campos de `photoAnalysis` / `mealPlan` removidos do módulo.
- Leitura Supabase restrita a colunas de **voz** (`trial_voice_total_seconds`, etc.).
- Colunas `trial_meal_plan_count` / `trial_photo_analysis_count` permanecem apenas no Hosted (documentadas).

### C. chatbot — logMeal

- **Zero** ocorrências de `logMeal`, `useMealLogging`, `onMealLogged` no `chatbot/`.
- Ferramenta não desativada por flag: código e declarações removidos.
- Assistente principal de produção: `TrainingCoachAssistant` + `trainingContextService`.

### D. WelcomeSurvey

- Perguntas reformuladas para limitações físicas, equipamentos e rotina de **treino**.
- IDs `nutriIA_enquete_*` e `refeicoes_dia` / `horarios_refeicoes` **mantidos** para não invalidar respostas já salvas (significado das respostas antigas pode diferir — ver compatibilidade abaixo).

**Compatibilidade:** respostas salvas com prompts antigos (alimentação) permanecem no `localStorage`; novos usuários veem formulário de treino. IDs reutilizados (`restricoes`, `refeicoes_dia`, etc.) podem ter semântica distinta — consumidores futuros devem tratar como dados opacos ou migrar em fase de banco.

### E. Locales

- `locales/pt.json`, `en.json`, `es.json`: chaves `planGenerator`, `smartMeal`, `home.smart_navigation`, `meal_plan` reescritas com cópia de **treino** (chaves antigas preservadas para não quebrar `t()`).

### F. Deep links

```590:596:App.tsx
    const legacyNutritionRoutes = new Set(['/generator', '/analyzer', '/smart-meal']);
    if (legacyNutritionRoutes.has(normalizedPath)) {
        if (typeof window !== 'undefined' && window.location.hash !== '#/wellness') {
            window.location.replace('#/wellness');
        }
        return <PageLoader />;
    }
```

- Evita loop (`replace` só se hash ≠ `#/wellness`).
- Sem lazy import das páginas removidas.

### G. dicas_inteligentes.nutricao

- Campo **`nutricao`** permanece no tipo/JSON legado (planos antigos e possível resposta da IA).
- UI: `WellnessTipsCard` exibe **Recuperação** com `tips.recuperacao ?? tips.nutricao`.
- Novos planos offline gravam `recuperacao` em vez de macros/dieta.

### H. Documentação produto

- `README.md`, `AGENTS.md`, `GUIA_DIVULGACAO_E_ATENDIMENTO_CLIENTE.md` atualizados para treino.
- Relatórios FASE 025/031 mantidos como histórico.

---

## 6. Funcionalidades de treino preservadas

- Rotas wellness, treinos pré-configurados, trainer workout, biblioteca, relatórios, gestão academia/alunos.
- `TrainingCoachAssistant`, chat texto/voz, consumo IA via serviços existentes.
- IndexedDB de treinos/wellness intacto.

---

## 7. Testes

| Comando | Resultado |
|---------|-----------|
| `npm run build` | **OK** (Vite production) |
| `npm test -- services/__tests__` | **OK** — 20 suites, **106** testes |
| Testes dedicados chatbot | Não há suíte no repositório |
| `npx tsc --noEmit` | **Falhou** — ~1137 erros; saída completa em `docs/audits/FASE_031_2_tsc_output.txt` |

**Erros TypeScript:** dívida **pré-existente** em praticamente todo o projeto (React class components, Supabase typings `never`, `@google/genai` `LiveSession`, etc.). Nenhum erro novo atribuível exclusivamente a remoção de `logMeal`. Ajuste menor em `permissionsService.getUserPermissions` (cast removido) alinha com tipagem do `User`.

---

## 8. Pendências (requerem Hosted ou fases futuras)

- Colunas `trial_meal_plan_count`, `trial_photo_analysis_count` e tabelas `meal_plans` / store IndexedDB `mealPlans`.
- Flags `photoAnalysis` em `subscriptionService` / quotas (sem superfície nutricional).
- Tipos `Meal`, `GeminiMealPlanResponse` em `types.ts` (legado).
- Docs legados `N8N-FLOW-README.md`, empacotamento Nutri.IA.
- Pasta `openGym-main/` (terceiro; não escopo FitCoach cliente).

---

## 9. Critério de conclusão

- Nenhuma funcionalidade nutricional acessível por rotas, UI principal ou ferramentas do assistente.
- Produto e copy principal apresentam **treino físico**.
- Build e testes de serviços passando.

**Aguardando autorização** para qualquer operação no Supabase Hosted, publicação, commit ou push.