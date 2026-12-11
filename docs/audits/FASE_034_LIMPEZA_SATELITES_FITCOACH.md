# FASE 034 — Limpeza dos componentes satélites e alinhamento FitCoach.IA

**Data:** 2025-12-02  
**Escopo:** Repositório local (sem Hosted, SQL, migrations, commit ou push)  
**Continuidade:** Fases 031, 031.2, 032, 033

---

## 1. Resumo executivo

Satélites do cliente (`calendarService`, `widgetService`, `integrationService`, notificações, i18n embutido e cópias de suporte) foram auditados e limpos onde havia **código executável** nutricional sem consumidores. Integração MyFitnessPal e lembretes de refeição foram removidos. Widget padrão `nutrition-1` substituído por conquistas; layouts salvos com widget `nutrition` são **ocultados na carga**, sem apagar IndexedDB.

**Nenhuma** alteração em Supabase, Stripe, Cakto, RLS ou billing comercial. Dados históricos (calendário `type: nutrition`, stores `mealPlans`, posts, export `meal`) preservados.

---

## 2. Inventário inicial (amostra crítica)

| Área | Arquivo | Ocorrência | Consumidores | Classe | Ação FASE 034 |
|------|---------|------------|--------------|--------|----------------|
| Widgets | `widgetService.ts` | `nutrition-1`, `type: nutrition` | auto-init, `appSettings` | A/B | Default treino/conquistas; sanitizar carga |
| Integrações | `integrationService.ts` | MFP, `type: nutrition`, `calories` | **Nenhum** em pages/ | A | Removido MFP; só Strava/Spotify |
| Notificações | `notificationService.ts` | `scheduleMealReminder`, `mealReminders` | `NotificationSettings` | A/B | Removido agendamento; UI sem toggle |
| Calendário | `calendarService.ts` | `type: 'nutrition'` | `CalendarPage`, modais | C | Mantido + comentário legado |
| Filtros | `filterService.ts` | `recipe`, `meal` | filtros salvos IDB | C/D | Union mantida; doc em tipo |
| Marketplace | `marketplaceService.ts` | `recipe`, `meal-plan` | itens legados IDB | C | Tipos mantidos; doc serviço |
| Mobile | `mobileService.ts` | `nutrition` em widget | sem UI ativa | A | Tipo ativo → `achievements` |
| i18n embutido | `i18nService.ts` | chave `dashboard.nutrition` | **0** grep `t()` | D | Renomeada → `sessions` |
| Suporte KB | `supportService.ts` | texto “nutrição” no assistente | FAQ estática | B | Cópia só treino |
| Billing cliente | `types.ts` | `allowMealPlans?`, `allowPhotoAnalysis?` | normalizadores ignoram | C | Mantido (perfil Hosted/JSON) |
| Export | `exportService.ts` | `meals?`, `content: meal` | export histórico | C | Sem alteração |
| Comunidade | `communityService.ts` | `category: nutrition` | leitura posts antigos | C | Sem alteração |
| IndexedDB | `databaseService.ts` | stores meal* | leitura/backup | C/E | Sem alteração destrutiva |

**Fora de escopo:** pasta `openGym-main/` (projeto irmão com domínio nutrição próprio).

---

## 3. Matriz de dependências (pós-limpeza)

```mermaid
flowchart LR
  subgraph executavel [Executável treino]
    WS[widgetService]
    INT[integrationService]
    NS[notificationService]
    CS[calendarService]
  end
  subgraph legado [Legado não executável]
    IDB[(mealPlans stores)]
    CAL[nutrition appointments]
    WLEG[widget type nutrition oculto]
  end
  WS --> IDB
  CS --> CAL
  WS --> WLEG
```

| De | Para | Risco residual |
|----|------|----------------|
| `widgetService.loadLayouts` | widgets `nutrition` salvos | **Nenhum** render (visible: false) |
| `integrationService` | Strava/Spotify stub | **Baixo** — sem MFP |
| `notificationService` | `type: meal` em fila antiga | **Baixo** — sem novo agendamento |
| `calendarService` | eventos `nutrition` | **Baixo** — só exibição cor legada |
| `migrationService` | contadores mealPlans | **Nenhum** push cloud (Fase 033) |

---

## 4. Serviços analisados e alterações

### 4.1 `calendarService.ts`
- **Preservado:** union `workout | nutrition | consultation | other`.
- **Alterado:** comentário em `getTypeColor('nutrition')` — legado histórico.
- **UI:** `AppointmentModal` já não oferece opção “nutrição” para novos agendamentos (Fase 032).

### 4.2 `widgetService.ts`
- **Removido** do default: widget `nutrition-1`.
- **Adicionado** default: `achievements-1` (Conquistas).
- **`loadLayouts`:** widgets com `type === 'nutrition'` → `visible: false`, título fallback “Legado (desativado)”.
- **Tipo `nutrition`:** mantido na union apenas para JSON salvo (**C**).

### 4.3 `integrationService.ts`
- **Removido:** `connectMyFitnessPal`, `syncMyFitnessPal`, tipo `nutrition`, campo `calories` ativo.
- **Mantido:** Strava, Spotify, `syncIntegration`, `disconnect`.

### 4.4 `notificationService.ts` + `NotificationSettings.tsx`
- **Removido:** `scheduleMealReminder`.
- **`mealReminders`:** opcional, default `false`; sem UI.
- **`ScheduledNotification.type`:** union ainda inclui `meal` para notificações já agendadas em memória (**C**).

### 4.5 `filterService.ts` / `marketplaceService.ts` / `mobileService.ts`
- Comentários de legado em tipos `recipe | meal | meal-plan`.
- **Mobile:** tipo ativo de widget sem `nutrition` → `achievements`.

### 4.6 `i18nService.ts`
- Chave `dashboard.nutrition` → `dashboard.sessions` (pt/en/es/fr embutidos).
- **Locales** `locales/*.json`: chaves `smartMeal` / `meal_plan` mantidas (texto já de treino; Fase 031.2).

### 4.7 Billing e permissões (cliente)
- **Sem mudança** em `subscriptionService`, Stripe, Cakto.
- `dataPermissions.allowMealPlans?` / `allowPhotoAnalysis?` em `types.ts` — **C**, documentados na Fase 033.
- **Grep pós-Fase:** `photoAnalysis`, `scheduleMealReminder`, `connectMyFitness` = **0** em `*.ts` / `*.tsx`.

### 4.8 `supportService.ts`
- Artigo KB “assistente de IA” — texto alinhado a treino/bem-estar físico (sem prometer nutrição).

---

## 5. Widgets — removidos vs preservados

| Widget / id | Antes | Depois |
|-------------|-------|--------|
| `nutrition-1` (default) | Visível, tipo nutrition | **Removido** do default |
| `achievements-1` | — | **Default** novo |
| Layouts salvos `nutrition` | Visíveis | **Ocultos** na carga (dados preservados) |
| `workouts-1`, `stats-1`, `progress-1` | Ativos | **Inalterados** |

---

## 6. Chaves i18n

| Ação | Detalhe |
|------|---------|
| Removida (uso) | `dashboard.nutrition` no objeto embutido de `i18nService.ts` |
| Adicionada | `dashboard.sessions` (mesmo significado “Sessões”) |
| Preservadas | `smartMeal`, `meal_plan` em `locales/pt.json`, `en.json`, `es.json` |

---

## 7. Dados históricos preservados

- IndexedDB: `mealPlans`, `mealAnalyses`, `recipes` (stores e criação em upgrade).
- Backup/restore: `backupService` campos `mealPlans` / `recipes`.
- Calendário: registros com `type: 'nutrition'`.
- Comunidade: categoria `nutrition`, conteúdo `meal` (leitura).
- Export: flags `meals` e `content: 'meal'`.
- `accountDeletionService`: lista Hosted `meal_plans` (sem execução SQL local).
- Perfis: `allowMealPlans`, `allowPhotoAnalysis`, `nutricao?` em wellness tips.

---

## 8. Arquivos alterados

| Arquivo | Natureza |
|---------|----------|
| `services/widgetService.ts` | Default + sanitização carga |
| `services/integrationService.ts` | Remoção MFP/nutrition |
| `services/calendarService.ts` | Comentário legado |
| `services/notificationService.ts` | Remoção meal reminder |
| `components/NotificationSettings.tsx` | Remoção toggle refeição |
| `services/mobileService.ts` | Tipo widget |
| `services/filterService.ts` | Comentário tipo |
| `services/marketplaceService.ts` | Comentário cabeçalho |
| `services/i18nService.ts` | Chave `sessions` |
| `services/supportService.ts` | Cópia KB |

---

## 9. Resultados dos testes

| Comando | Resultado | Baseline |
|---------|-----------|----------|
| `npm run build` | **OK** (Vite) | Fase 033 OK |
| `npm test -- services/__tests__` | **106/106** pass | Fase 033 106/106 |
| `npx tsc --noEmit` | **1132** erros (`docs/audits/FASE_034_tsc_output.txt`) | Fase 032: **1136**; Fase 033: **1132** |
| Jest completo | *Não reexecutado* | Fase 033: 19 falhas `React.act` (pré-existente) |

### Comparação TypeScript

| Métrica | Fase 032 | Fase 033 | Fase 034 |
|---------|----------|----------|----------|
| Total erros `error TS` | 1136 | 1132 | **1132** |
| Δ vs 032 | — | −4 | **0** (sem regressão) |
| Erros novos atribuíveis à Fase 034 | — | — | **Nenhum** (grep sem `nutrition`/`meal` nos novos arquivos alterados na saída TSC) |

Erros permanecem concentrados em dívida histórica (`User` types, `React.act`, Postgrest `never`, etc.) — ver amostra final do log TSC.

---

## 10. Auditoria final — ocorrências remanescentes (`*.ts` / `*.tsx`)

| Padrão | Onde | Classificação | Executável? |
|--------|------|---------------|-------------|
| `nutrition` | `widgetService`, `calendarService`, `communityService` | C | Não (oculto / leitura / cor) |
| `mealPlans` / stores | `databaseService`, `migrationService`, `backupService` | C/E | Não CRUD público (Fase 033) |
| `allowMealPlans?` | `types.ts` | C | Não (ignorado) |
| `nutricao?` | `types.ts`, `WellnessTipsCard` | B/C | Só leitura campo wellness legado |
| `meal` | `exportService`, `notificationService.type`, `filterService.type` | C | Export/notif legada; sem UI meal |
| `photoAnalysis` | — em TS ativo | — | Removido (Fase 033) |
| `nutrition-1` | — | — | **Eliminado** do default |
| `MyFitnessPal` | só em `*.md` docs antigos | E | Não |

**Critério de sucesso atingido:** nenhuma funcionalidade nutricional **agendável/conectável** ativa nos satélites auditados; produto consolidado como **treino físico** no fluxo cliente.

---

## 11. Riscos e pendências

| Item | Risco | Mitigação / próxima fase |
|------|-------|---------------------------|
| Layouts IDB ainda contêm JSON `nutrition` | Baixo | Sanitização em memória; opcional migração não destrutiva futura |
| `accountDeletionService` referencia `meal_plans` | Baixo | Coerente com Hosted; não alterado por restrição |
| Docs legados (`GUIA_*`, SQL) citam nutrição | Informativo | **E** — não alterados nesta fase |
| `openGym-main/` | Confusão de escopo | Tratar como repositório irmão |
| Fase billing catálogo (`allowMealPlans` em SQL default users) | Médio longo prazo | Fase futura Hosted com staging |
| Jest UI completo | Médio ambiente | Rodar em CI quando `React.act` estabilizar |

---

## 12. Autorização

Alterações **locais apenas** — aguardando autorização para commit, push ou fases Hosted (035+).