# FASE — Auditoria READ-ONLY: Lógica de Utilização de IA no FitCoach.IA

**Data:** 2025-12-06 (repositório local)  
**Escopo:** Código, documentação, migrations versionadas, testes unitários mockados (sem chamadas pagas a provedores, sem acesso ao Supabase Hosted).  
**Status:** Conclusão da fase de documentação — **nenhuma alteração de produto ou infraestrutura foi executada.**

---

## 1. Resumo executivo

O FitCoach.IA concentra chamadas a **Google Gemini** num modelo **BYOK (Bring Your Own Key)**: o browser invoca a Edge Function `ai-proxy` com JWT do Supabase; a chave Gemini é resolvida no servidor (`getActiveCredential`), não no bundle Vite (`vite.config.ts` força `VITE_GEMINI_API_KEY` vazia).

O **controle comercial de uso** (texto, imagem, voz) foi desenhado para o **novo modelo academia + modo demo** via RPCs `verificar_limite_antes_uso` e `academy_consume_usage` (migrations **016** e **025** no repositório). O cliente orquestra isso principalmente em `novoAiAccessService` e `academiaLimitsService`.

**Problema central encontrado:** coexistem **dois sistemas de autorização** e **vários caminhos de IA sem gate ou sem consumo**:

| Camada | Serviço | Quem usa |
|--------|---------|----------|
| Legado B2C trial/assinatura | `aiAccessService` + `AiAccessGate` | UI (só bloqueia **alunos** `tenantRole === 'student'`) |
| Novo limites RPC | `novoAiAccessService` | `chatbot/services/geminiService` (chat, visão, voz pré-check) |
| Voz B2C colunas `voice_*` | `usageLimitService` + `trialAccessService` | Voz (`checkVoiceUsage`, `LiveConversation`) |
| Nenhum | `services/geminiService`, `assistantService` | Home (dica), Análise, Coach embutido no layout |

**Riscos prioritários (com evidência no código):**

1. **P1** — `TrainingCoachAssistant` → `assistantService` pode chamar `invokeAiProxy` **sem** `assertNovoAiAccessOrThrow` / `consumirUsoAposChamada` quando online (`iaController` + `invokeAssistantGateway`).
2. **P1** — `analyzeProgress` / `getAICoachTip` chamam IA **sem** verificação de limite nem débito de cota.
3. **P2** — Falhas na verificação de acesso no chatbot podem **seguir para o proxy** (fail-open parcial); voz ao vivo tem `catch` que **continua** se a checagem falhar.
4. **P2** — `useSubscription().canAccess` retorna `true` enquanto `loading`, liberando UI de voz no assistente.
5. **Dependência Hosted não comprovada** — RPCs/tabelas `company_monthly_usage`, `ai_usage`, `get_user_company_links` só existem como migrations/SQL no repo; aplicação no Hosted **não foi validada nesta auditoria**.

---

## 2. Inventário de recursos de IA

| Recurso de IA | Página / componente | Serviço responsável | Provedor / modelo | Finalidade | Situação |
|---------------|---------------------|---------------------|-------------------|------------|----------|
| Chat coach (popup) | `ChatbotPopup` + `AiAccessGate` | `chatbot/geminiService.sendMessageToGemini` → `aiGatewayService` | Gemini via Edge (`gemini-flash-lite-latest`, `gemini-2.5-pro`) | Treino / coach texto | **Ativo** — gate duplo (UI legado + RPC no envio) |
| Análise de imagem (visão) | `ChatbotPopup` | `chatbot/geminiService` (visão) | `gemini-flash-lite-latest` / `image_edit` | Exercício / imagem | **Ativo** — `assertNovoAiAccess` + consumo |
| TTS | Chatbot / voz | `generateSpeechFromText` | `gemini-2.5-flash-preview-tts` | Leitura de resposta | **Ativo** — **sem** gate comercial no código |
| Voz ao vivo (Live) | `LiveConversation`, `TrainingCoachAssistant` | `startLiveAudioSession` | `live` → **501** na Edge | Consultoria voz | **Desativado** — retorna erro BYOK / não implementado |
| Coach layout (texto) | `Layout` → `TrainingCoachAssistant` | `assistantService.sendAssistantMessage` → `iaController` / `invokeAssistantGateway` | Mesmos modelos assistant | Treino | **Ativo** — **sem** gate/consumo novo modelo |
| Busca grounded / maps | Assistant / chatbot | `assistantService`, `chatbot/geminiService` | `grounded`, `maps` | Informação contextual | **Ativo** — sem gate |
| Dica do coach | `HomePage` | `services/geminiService.getAICoachTip` | `gemini-1.5-flash` | Motivação treino | **Ativo** — sem gate/consumo |
| Análise de progresso | `AnalysisPage` | `services/geminiService.analyzeProgress` | `gemini-1.5-flash` | Evolução peso/objetivo | **Ativo** — sem gate/consumo; envia `weightHistory` |
| Moderação comunidade | *(sem call site em pages)* | `services/geminiService.moderateContent` | `moderate` + `gemini-1.5-flash` | Segurança conteúdo | **Implementado, não referenciado** em UI grep |
| Plano wellness / relatório semanal | `WellnessPlanPage`, `ReportsPage` | `generateWellnessPlan`, `generateWeeklyReport` | **Offline** (`offlineService`) | Bem-estar | **Sem IA online** no caminho atual |
| Planos IA aluno (comercial) | `StudentAiPlansPage` | `getAiAccessStatus` (só exibição) | N/A | Venda B2C | **UI + constantes**; limites na página são **marketing**, não enforcement |
| IA local Ollama | `iaController`, `localAIService` | HTTP local | Ollama | Fallback dev/offline | **Opcional** — `localStorage` / health check |
| Métricas | Vários | `aiMetricsService.trackAiUsage` | Postgres `ai_usage` | Analytics | **Best-effort** — tolera 404 |
| Billing tracker (estimativa) | Chat após resposta | `billingTrackerService` | Cliente | Custo estimado tokens | **Paralelo** ao RPC; não autoritativo |
| openGym-main coach | Pasta `openGym-main/api/coach` | Múltiplos adapters | OpenAI, Anthropic, Gemini, etc. | Coach openGym | **Satélite** — não é o app FitCoach hash router |
| Edge ai-proxy | Supabase Function | `supabase/functions/ai-proxy` | REST Gemini BYOK | Proxy autenticado | **Código presente** — deploy/CORS **não comprovados** no Hosted |

**Nutrição:** documentação de remoção (`FASE_031_*`, `FASE_033_*`). Prompts do coach enfatizam treino; personalidades no chatbot ainda incluem tópicos genéricos (ex. negócios). Não há módulo principal de dieta no fluxo IA mapeado.

---

## 3. Arquitetura e diagrama (evidência no código)

```mermaid
flowchart TB
  subgraph UI["Frontend React"]
    CP[ChatbotPopup + AiAccessGate]
    TCA[TrainingCoachAssistant sem AiAccessGate]
    HP[HomePage getAICoachTip]
    AP[AnalysisPage analyzeProgress]
    LC[LiveConversation gates trial+AiAccess]
  end

  subgraph AuthLayers["Autorização - paralela"]
    AAS[aiAccessService trial/subscription]
    NAAS[novoAiAccessService RPC limits]
    ULS[usageLimitService voice_* B2C]
    DEV[isDeveloper platform snapshot]
  end

  subgraph Gateway["aiGatewayService"]
    INV[supabase.functions.invoke ai-proxy]
  end

  subgraph Edge["Edge ai-proxy"]
    JWT[requireAuthenticatedUser]
    BYOK[getActiveCredential]
    RL[consumeAiProxyRateLimit]
    GEM[geminiGenerateContent REST]
  end

  subgraph Consume["Pós-sucesso cliente"]
    CU[consumirUsoAposChamada]
    RPC1[academy_consume_usage]
    RPC2[consume_b2c_voice_seconds - voz legado]
    MET[trackAiUsage / billingTracker]
  end

  CP --> AAS
  CP --> NAAS
  CP --> INV
  TCA --> ASS[assistantService / iaController]
  ASS --> INV
  HP --> INV
  AP --> INV
  LC --> NAAS
  LC --> ULS

  NAAS --> VLA[verificar_limite_antes_uso RPC]
  INV --> JWT --> BYOK --> RL --> GEM
  CP --> CU --> RPC1
  ULS --> RPC2
  CU --> MET
```

### Caminhos que ignoram etapas

| Caminho | Etapas omitidas |
|---------|------------------|
| `assistantService` online | `assertNovoAiAccessOrThrow`, `consumirUsoAposChamada`, `AiAccessGate` |
| `getAICoachTip`, `analyzeProgress` | Qualquer gate ou consumo |
| `generateSpeechFromText`, grounded/maps sem caller gate | Gate comercial |
| `sendMessageToGemini` se `getUser()` falhar ou erro não `AI_ACCESS_DENIED` | Bloqueio antes do proxy |
| `startLiveAudioSession` catch final (linha ~520) | Bloqueio se verificação de voz falhar |
| Non-student em `AiAccessGate` | `getAiAccessStatus` — `setAllowed(true)` imediato |

---

## 4. Fluxo ponta a ponta (chat principal — caminho mais completo)

1. **Início:** usuário abre `ChatbotPopup` (global / rota).
2. **UI gate:** `AiAccessGate` — se `platformAuth.loading` → `allowed=false` (fail-closed para render); developer via snapshot → allow; **se `tenantRole !== 'student'` → allow sem checar assinatura**.
3. **Envio:** `sendMessageToGemini` carrega usuário do **IndexedDB** (`databaseService.getUser`).
4. **Autorização:** `assertNovoAiAccessOrThrow` → `verificarLimiteAntesUso` RPC com `company_id` de `consumptionCompanyContext.resolveValidatedStudentCompanyId` (sessionStorage `fitcoach.active_company_id` + links).
5. **Provedor:** `invokeAiProxy` → Edge valida JWT, BYOK, rate limit técnico, chama Gemini.
6. **Resposta:** texto “streamado” por chunks no cliente (não é SSE real do modelo).
7. **Consumo:** `consumirUsoAposChamada` → `academy_consume_usage` (auth.uid() deve coincidir com userId).
8. **Métricas paralelas:** `trackAiUsage` (`ai_usage`), `trackBillingOperation` (estimativa tokens no cliente).
9. **Erros:** `AI_ACCESS_DENIED` → mensagem ao usuário; BYOK → paywall configuração; rate limit → `ByokError` AI_RATE_LIMIT.

**Identidade:** Supabase Auth na Edge; no cliente, mistura perfil Supabase sincronizado para IndexedDB e leitura local para gates.

---

## 5. Autorização e permissões (Fases 049 / 051)

### Integração com snapshot centralizado

| Pergunta | Resposta (evidência) |
|----------|----------------------|
| IA consulta snapshot centralizado? | **Parcial.** `AiAccessGate` usa `usePlatformAuthorization` só para **developer** e loading. Limites usam **RPC direto**, não `authorizationService`. |
| Verificação paralela? | **Sim** — `aiAccessService`, `novoAiAccessService`, `usageLimitService`, `trialAccessService`, `useSubscription`. |
| Serviços de IA chamam RPCs direto? | **Sim** — `verificar_limite_antes_uso`, `academy_consume_usage`, `consume_b2c_*`. |
| IndexedDB/localStorage liberam uso? | **Parcial** — gates leem `getUser()` local; voz pode usar dados locais se Supabase falhar (com política em `usageLimitPolicy`). |
| Developer libera IA? | **Sim** — `isDeveloper` → snapshot `isPlatformDeveloperAuthorized` fail-closed se cache não OK (`developerUtils.ts`). Bypass em `novoAiAccessService`, `usageLimitService`, Edge ainda exige BYOK do usuário. |
| Super Admin vs Developer? | **Diferentes** — `isPlatformSuperAdmin` vs `isPlatformDeveloper` (`platformAuthorizationService.ts`). Super admin não está mapeado como bypass universal de IA no gateway. |
| Master vs Técnico? | **Plataforma** — `canAccessPlatformMaster` / `Technical` no hook 051; **não** ligados aos gates de IA analisados. |
| IA condicionada a perfil/plano? | **Combinação inconsistente** por rota (ver matriz). |
| Aluno usa IA? | Sim, se demo (3 interações RPC **025**), licença academia ativa, trial/assinatura legado na UI, ou bypass dev. |
| Personal / professor? | UI gate **não** bloqueia non-student; consumo depende de RPC com `company_id` (aluno) — **papéis staff não mapeados** explicitamente no novo serviço. |
| Academia disponibiliza IA? | Modelo: limites em `companies` + uso em `company_monthly_usage` (**025**). |
| Permissão por recurso? | Features `chat|voice|vision|plan` em `novoAiAccessService`; voz também `checkVoiceUsage`. |

### Matriz de autorização (somente o comprovado no código)

| Perfil (como o código distingue) | Recurso | Condição de acesso | Limite encontrado | Fonte |
|----------------------------------|---------|-------------------|-------------------|--------|
| Platform developer | Todos via UI | Snapshot RPC OK | Ilimitado (cliente) | `developerUtils`, `novoAiAccessService` |
| Aluno (`tenantRole===student`) | Chat UI | `getAiAccessStatus` trial/subscription OU gate loading=false negado | Trial/assinatura B2C (`subscriptions`, campos user) | `AiAccessGate`, `aiAccessService` |
| Aluno | Chat envio | `verificar_limite_antes_uso` | Demo 3 texto OU cotas `companies` + `company_monthly_usage` | `novoAiAccessService`, migration **025** |
| Aluno | Voz | `assertNovoAiAccess` + `checkVoiceUsage` | Mensal academia + `saldo_voz_extra`; diário B2C `voice_*` | `chatbot/geminiService`, `usageLimitService` |
| Não-aluno (admin gym, B2C, etc.) | Chat UI | `AiAccessGate` → **sempre allow** | Não checado na UI | `AiAccessGate.tsx` L41-44 |
| Não-aluno | Coach layout | Sem gate | BYOK apenas | `Layout` + `assistantService` |
| Qualquer autenticado | ai-proxy | JWT + BYOK configurado | Rate limit técnico Edge **031** | `ai-proxy/index.ts` |
| Qualquer | Dica / análise progresso | Online + BYOK | **Nenhum** no serviço | `services/geminiService.ts` |

### Regra de segurança — fail-open / fail-closed

| Situação | Comportamento encontrado |
|----------|-------------------------|
| Snapshot / platform loading | `AiAccessGate` → **bloqueia** aluno (`allowed=false`) |
| RPC `verificar_limite_antes_uso` erro | `academiaLimitsService` → `podeUsar: false` → **bloqueia** |
| Erro genérico em `getNovoAiAccessStatus` | **bloqueia** (`hasAccess: false`) |
| `sendMessageToGemini` erro não `AI_ACCESS_DENIED` | **continua** para proxy (warn) |
| `checkVoiceUsage` erro técnico | **bloqueia** em produção; fail-open só `VITE_USAGE_LIMIT_RELAXED=true` em DEV |
| `checkVoiceUsage` sem usuário | **bloqueia** (exceto relaxed) |
| `useSubscription.canAccess` loading | **allow** (`return true`) |
| Rate limit Edge indisponível | **503** `rate_limit_unavailable` — **bloqueia** |
| BYOK ausente | **403** — **bloqueia** |

---

## 6. Planos, assinaturas e limites de consumo

### Evidência autoritativa (Postgres no repositório)

- **Migration 016:** `verificar_limite_antes_uso` amarrado a `auth.uid()`, reset mensal, modo demo, limites via `users` + `companies` (modelo legado `academias_id`).
- **Migration 025:** overload com `p_company_id`; demo **3 interações** sem empresa; com empresa → `company_monthly_usage` + `user_has_active_student_license`.
- **B2C voz/texto:** RPCs `consume_b2c_voice_seconds`, `consume_b2c_text_message` (**016**) usadas em `usageLimitService`.

### Tabela limites (não deduzir comercial além da regra)

| Perfil / plano | Limite | Período | Tipo | Compartilhado? | Evidência |
|----------------|--------|---------|------|----------------|-----------|
| Demo (sem academia) | 3 interações texto/imagem (não voz no demo RPC) | Contador demo | Por usuário | Individual | **025** SQL L171-174 |
| Aluno vinculado academia | `limite_texto/imagem/voz` da `companies` | Mensal `company_monthly_usage` | Unidades (não tokens) | Por usuário dentro do tenant | **025** |
| Voz extra | `saldo_voz_extra` no user | Acumulado recarga | Minutos | Individual | **025** voz |
| B2C voz (`voice_*`) | `voice_daily_limit_seconds` etc. | Diário | Segundos | Individual | `usageLimitService` |
| Edge rate limit | 60 text/min, etc. | 1 min | Requisições | Por usuário auth | `ai_proxy_limits.ts` |
| `StudentAiPlansPage` marketing | 15 min/dia voz, chat “ilimitado” | UI | — | — | Constantes **não** enforcement |
| Platform developer | Ilimitado no cliente | — | — | — | `isDeveloper` |

### Respostas objetivas

1. Cada plano tem limite IA? **No código:** academia sim (DB); B2C misto trial + colunas voz; catálogo UI parcialmente descolado.  
2. Iguais para todos perfis? **Não.**  
3. Limite academia compartilhado? **Por aluno** na tabela mensal por `user_id`+`company_id`, limites máximos da empresa.  
4. Personal trainer consumo próprio? **Não comprovado** — sem RPC específica “PT tenant” na trilha IA.  
5. Aluno consome cota de quem? **Empresa ativa** (`p_company_id`) ou demo individual.  
6. Por solicitação ou tokens? **Solicitação/unidade** no RPC; Edge não debita tokens comercialmente; cliente estima tokens em `billingTrackerService`.  
7. Antes ou depois? **Depois** do sucesso no chatbot (`consumirUsoAposChamada` pós-resposta).  
8. Erro contabiliza? **Não** no fluxo chat (só após texto recebido).  
9. Concorrência? RPC `academy_consume_usage` revalida limite (**025**); rate limit concorrente na Edge **031** — **não testado integrado**.  
10. Rate limit? **Sim** técnico na Edge.  
11. Limite vs falha técnica? `novoAiAccess` distingue; voz mistura mensagens “limite diário” vs erro técnico.  
12. Admin ilimitado? **Developer** sim; gym admin **não** automaticamente no gateway.

---

## 7. Contabilização, histórico e custos

| Mecanismo | Entidade | Recurso / modelo | Tokens / custo | Autoridade |
|-----------|----------|------------------|--------------|------------|
| `academy_consume_usage` | `auth.uid()` + optional `company_id` | tipo texto/imagem/voz | Não | **Postgres** (se migration aplicada) |
| `consume_b2c_*` | User B2C | voz/texto | Segundos/mensagens | Postgres |
| `users.uso_*` / demo | User | Legado + demo | Unidades | Leitura cliente; **UPDATE reset mensal em `obterUsoAluno`** pode conflitar com trigger billing **012** |
| `ai_usage` insert | user_id | feature enum | amount | Cliente insert — **falsificação possível se RLS fraca** (não auditado Hosted) |
| `ai_events` | métricas trial | event_type | metadata | Cliente |
| `ai_usage_logs` / `ai_monthly_usage` | gym_id | scripts `supabase/migration_ai_usage_logs.sql` | — | **Não** em `migrations/` numeradas — existência Hosted **não comprovada** |
| `billingTrackerService` | sessão local | estimativa | tokens estimados | **Não autoritativo** |
| Edge log `ai_proxy_ok` | user_id, operation, model | sim (log) | não custo $ | Servidor |

**Perguntas-chave:** separação tenant → **025** `company_id`; por usuário → sim; recurso no RPC → tipo uso; modelo → log Edge + corpo request, não tabela comercial; renovação mensal → SQL `periodo_mes`; duplicidade → idempotência **não** vista no cliente para métricas.

---

## 8. Provedores, modelos e credenciais

| Provedor | Modelo (exemplos no código) | Chamador | Execução | Credencial | Situação |
|----------|----------------------------|----------|----------|------------|----------|
| Google Gemini | `gemini-1.5-flash`, `gemini-flash-lite-latest`, `gemini-2.5-pro`, TTS, image | `ai-proxy`, serviços TS | Edge REST | BYOK por usuário (criptografia em `_shared/byok_*`) | **Arquitetura alvo** |
| Ollama | modelo local | `localAIService` | localhost | N/A | Opcional |
| Vários | openGym coach | `openGym-main` | API openGym | Env servidor openGym | Fora do app principal |

**Segurança credenciais (sem valores):**

- `vite.config.ts` define `VITE_GEMINI_API_KEY` e `GEMINI_API_KEY` como string vazia no bundle — **evidência de remoção de chave global**.
- `env.example` documenta não usar `VITE_GEMINI_API_KEY` na Fase 047.
- `getApiKey` em `services/geminiService.ts` retorna sempre `null`.
- **Risco residual P2:** BYOK depende de usuário configurar chave; custo vai para conta Gemini do tenant/usuário — controle comercial FitCoach é via RPC, não via fatura Google.
- **P3:** `gymApiKeyService` referência comentada a `VITE_GEMINI_MASTER_API_KEY`.

Streaming: chat simula no cliente; Live **não** disponível.

Timeout: `GEMINI_FETCH_TIMEOUT_MS = 120_000` na Edge.

---

## 9. Multi-tenant e isolamento

- Tenant resolvido por `resolveValidatedStudentCompanyId` (links + sessionStorage).
- Consumo debitado com `p_company_id` quando há vínculo (**025**).
- **Ambiguidade:** aluno com múltiplas academias — primeiro vínculo ativo ou sessionStorage; personal trainer com tenant próprio **não** refletido na trilha consumo analisada.
- **Divergência produto:** modelo B2B academia + aluno vs. gates B2C trial ainda na UI.
- Prompts/histórico: `assistantService` guarda histórico em memória; custom prompt em `localStorage` — **sem isolamento tenant explícito**.
- `trackAiUsage` usa `academyId` do objeto user local — pode divergir da empresa ativa.

---

## 10. Prompts, dados e privacidade (técnico preliminar)

**Dados enviados ao provedor (exemplos):**

- Chat: mensagem + system instruction + personalidade.
- Visão: imagem base64 + prompt.
- `analyzeProgress`: `nome`, `objetivo`, `weightHistory` JSON.
- `getAICoachTip`: `nome`, `objetivo`, período do dia.
- Moderação: texto usuário.

**Minimização:** parcial; análise de progresso envia histórico completo serializado.

**Transparência:** UI marca coach IA; BYOK implica dados na Google do titular da chave.

**Retenção:** sem política automatizada no código; conversas assistant em memória de sessão.

**Logs:** `console.log` extensivo em `checkVoiceUsage` / voz com dados de perfil — risco P3 em produção.

---

## 11. Tratamento de erros e UX

| Cenário | Comportamento |
|---------|---------------|
| BYOK ausente | Mensagem configuração (`byokSetupMessage`) |
| Rate limit | Erro amigável AI_RATE_LIMIT |
| Trial expirado aluno | `TrialExpiredPaywall` / mensagens voz |
| Cota RPC | Mensagens FitVoice / academia em `sendMessageToGemini` |
| Proxy indisponível / CORS | Erro genérico falha IA (observado em dev sem deploy) |
| Resposta vazia | `onError` resposta vazia |
| Live voz | Mensagem fixa indisponível BYOK |
| Falha verificação limite chat | Pode ainda chamar proxy (fail-open parcial) |

Diferenciação auth vs limite vs provedor: **boa** no chat quando `AI_ACCESS_DENIED`; **fraca** em rotas sem gate.

---

## 12. Testes existentes e cobertura

| Área | Testes | Resultado (2025-12-06 local) | Lacunas |
|------|--------|------------------------------|---------|
| Gateway cliente | `aiGatewayService.test.ts` | **8/8 pass** (3 suites) | Sem integração Edge real |
| Consumo RPC delegação | `usageConsumptionSecurity.test.ts` | Pass (mocks) | Sem Postgres |
| Rate limit espelho | `aiProxyRateLimits.test.ts` | Pass | |
| `novoAiAccessService` | — | — | Sem suite |
| `aiAccessService` vs novo | — | — | Sem suite |
| `assistantService` bypass | — | — | |
| Multi-tenant company_id | — | — | |
| Fail-open chat/voz | — | — | |
| Autorização 049 snapshot + IA | — | — | |

Comando executado: `npx jest services/__tests__/aiGatewayService.test.ts services/__tests__/usageConsumptionSecurity.test.ts services/__tests__/aiProxyRateLimits.test.ts` — **sem chamadas externas pagas**.

---

## 13. Achados classificados

| ID | Sev | Local | Evidência | Comportamento atual | Risco | Esperado | Recomendação | Dep |
|----|-----|-------|-----------|---------------------|-------|----------|--------------|-----|
| IA-001 | P1 | `assistantService.ts`, `TrainingCoachAssistant` | Sem imports `novoAiAccessService` | IA online sem débito/gate | Custo e abuso | Mesmo pipeline do chatbot | Unificar gate+consume antes de `invokeAiProxy` | Local |
| IA-002 | P1 | `services/geminiService.ts`, `HomePage`, `AnalysisPage` | Sem assert/consume | Dica e análise consomem BYOK sem cota | Bypass comercial | Gate + consume ou desabilitar | Local |
| IA-003 | P1 | `AiAccessGate.tsx` vs `novoAiAccessService` | Gates divergentes | Admin/staff passam UI; aluno vê trial antigo | Incoerência e bypass | Um serviço autoritativo | Local + produto |
| IA-004 | P2 | `chatbot/geminiService.ts` ~L86-100 | catch não nega | Proxy chamado após falha verificação | Uso sem cota | Fail-closed | Local |
| IA-005 | P2 | `chatbot/geminiService.ts` ~L520-524 | Continua se check falhar | Voz pode abrir sem limite | Abuso voz | Bloquear | Local |
| IA-006 | P2 | `useSubscription.ts` L73-75 | loading → true | UI voz permitida carregando | Race UX | Fail-closed | Local |
| IA-007 | P2 | `academiaLimitsService.obterUsoAluno` | UPDATE direto `users` | Reset mensal no cliente | Trigger billing / inconsistência | Só RPC | Local + Hosted |
| IA-008 | P2 | Voz dual | `novoAiAccess` + `checkVoiceUsage` | Dois modelos de limite | Confusão limite | Unificar voz | Local + SQL |
| IA-009 | P3 | `aiMetricsService` | insert `ai_usage` 404 silencioso | Métricas ausentes | Observabilidade | Migration ou remover | Hosted |
| IA-010 | P3 | Logs `checkVoiceUsage` | console PII | Exposição em console | Privacidade | Logger redigido | Local |
| IA-011 | P2 | `generateSpeechFromText` | sem gate | TTS sem cota | Custo | assert+consume | Local |
| IA-012 | P1* | Hosted | RPC 404 relatados em dev | App degrada | Sem limites reais | Aplicar migrations **025**+ | Hosted (*condicional) |

\*IA-012: severidade depende do ambiente; comprovado apenas como risco operacional documentado em conversas/dev, não inspecionado nesta auditoria.

---

## 14. Divergências vs modelo de produto pretendido

1. **Foco treino:** código ainda carrega wellness offline e personalidades não-treino no chatbot.  
2. **B2B academia como contratante:** enforcement RPC existe no repo; UI ainda orientada a trial B2C para alunos.  
3. **Personal trainer tenant:** não há trilha de consumo PT separada na IA.  
4. **Aluno multi-vínculo:** resolução parcial via sessionStorage — OK se usuário troca contexto; risco se não troca.  
5. **BYOK:** alinha custo Google ao usuário; **não** alinha automaticamente receita FitCoach sem RPC aplicada.

---

## 15. Recomendações ordenadas (sem implementação nesta fase)

1. **Unificar autorização IA** num único serviço chamado por todas as entradas (`invokeAiProxy` wrapper obrigatório).  
2. **Fechar bypass** `assistantService`, `getAICoachTip`, `analyzeProgress`, TTS, grounded.  
3. **Alinhar UI** — `AiAccessGate` usar `getNovoAiAccessStatus` ou snapshot + limites.  
4. **Remover fail-open** residual em chat/voz/`useSubscription` loading.  
5. **Eliminar UPDATE cliente** em `obterUsoAluno`; confiar em RPC reset.  
6. **Validar Hosted** — `verificar_limite_antes_uso(4 args)`, `company_monthly_usage`, RLS `ai_usage`, deploy `ai-proxy` CORS.  
7. **Testes** — matriz perfil × recurso × RPC mock + regressão fail-closed.  
8. **Observabilidade** — custo real pós-proxy (tokens) no servidor, não só estimativa cliente.

---

## 16. Plano de fases futuras sugerido

| Fase | Objetivo |
|------|----------|
| **A** | Wrapper único `invokeAiWithPolicy()` (auth + consume + métricas) |
| **B** | Migrar gates UI e remover `aiAccessService` legado ou fundir |
| **C** | Hosted staging: aplicar **025**, testes RLS consumo |
| **D** | Voz unificada (academia mensal OR B2C diário, regra explícita) |
| **E** | Live/TTS hardening na Edge 047.2-B |
| **F** | Dashboard admin consumo por tenant (somente leitura service_role) |

---

## 17. Parecer final (formato A–I)

### A. Como a IA funciona atualmente?

Usuário autenticado com **chave Gemini própria** configurada → frontend chama **`ai-proxy`** → Edge valida JWT, aplica rate limit, chama Gemini. No **chat principal**, antes/depois há RPC de limite/consumo academia+demo. Em **outras telas** (coach layout, home, análise), a chamada pode ir **direto ao proxy** sem débito comercial. Voz ao vivo está **desligada** com mensagem BYOK.

### B. Quem pode utilizar IA?

Qualquer usuário autenticado com BYOK na Edge. **Restrições comerciais** aplicam-se de forma consistente só em parte do chatbot; alunos veem ainda trial na UI; staff não é bloqueado pelo `AiAccessGate`; developers têm bypass de limite no cliente.

### C. Quanto cada perfil pode consumir?

**Comprovado no SQL 025:** demo 3 interações; vinculado — limites `companies` por mês por usuário; voz com `saldo_voz_extra`. **B2C voz:** colunas diárias via `usageLimitService`. Valores numéricos comerciais na página de planos são **marketing**. Hosted deve confirmar RPC.

### D. Como o consumo é contabilizado?

Principalmente **`academy_consume_usage`** após sucesso no chatbot; métricas paralelas opcionais (`ai_usage`, billingTracker). **Sem** contabilização autoritativa de tokens na Edge para billing FitCoach.

### E. Como os custos são controlados?

**Técnico:** rate limit Edge, limites payload. **Comercial:** RPC (se aplicado). **Financeiro Gemini:** conta do dono da chave BYOK. Lacuna: rotas sem consume e estimativa client-side.

### F. A arquitetura está preparada para multi-tenant?

**Parcialmente** — migration **025** modela `company_id` e uso mensal; cliente resolve empresa ativa. Falta alinhar todos os fluxos, PT tenant e métricas.

### G. Riscos de segurança ou privacidade?

**P1** bypass consumo/autorização em rotas secundárias; **P2** fail-open parcial; **P3** logs verbosos; BYOK **reduz** exposição de chave global no bundle (melhoria vs auditoria 047).

### H. O que corrigir primeiro?

IA-001, IA-002, IA-003 (unificação gate + consume em **todas** as chamadas `invokeAiProxy`), depois fail-open IA-004–006.

### I. Próxima fase?

Implementar **Fase A** (wrapper político único) + checklist Hosted **025/ai-proxy** antes de novos recursos Live.

---

## 18. Referências de código (amostra)

- Gateway: `services/aiGatewayService.ts`  
- Proxy: `supabase/functions/ai-proxy/index.ts`  
- Acesso novo: `services/novoAiAccessService.ts`  
- Acesso legado: `services/aiAccessService.ts`, `components/AiAccessGate.tsx`  
- Limites: `services/academiaLimitsService.ts`, `supabase/migrations/025_multi_tenant_usage_and_platform_links.sql`  
- Chat: `chatbot/services/geminiService.ts`  
- Coach layout: `services/assistantService.ts`, `components/chatbot/TrainingCoachAssistant.tsx`  
- Sem gate: `services/geminiService.ts` (`getAICoachTip`, `analyzeProgress`)  
- Política fail-open voz: `services/usageLimitPolicy.ts`  
- Chave vazia no build: `vite.config.ts`  

---

**Fim da auditoria READ-ONLY.** Aguardar autorização explícita para fase de implementação.