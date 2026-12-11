# FASE 047 — Auditoria da Arquitetura de IA e Preparação para BYOK

**Projeto:** FitCoach.IA  
**Tipo:** Auditoria técnica READ-ONLY  
**Data:** 2026-12-04  
**Escopo:** Repositório local + `env.example`; **sem** leitura de `.env.local` / secrets reais; **sem** SQL no Supabase Hosted nesta fase.

**Legenda de classificação:** CRÍTICO | ALTO | MÉDIO | BAIXO | INFORMATIVO  

**Fontes de evidência:**
- **R** = repositório (arquivo/função/linha citados).
- **E** = exemplo / documentação local (`env.example`, `docs/*`).
- **H** = depende de confirmação no Supabase Hosted ou infra externa (backend Railway/Nest não versionado neste repo).

---

## 1. Resumo executivo

O FitCoach.IA concentra o uso de **Google Gemini** (`@google/genai`) no **navegador** e em um **backend HTTP opcional** (`VITE_AI_BACKEND_URL` / proxy Vite `/api` → `/ai/*`). A chave **compartilhada da plataforma** entra no bundle via **`VITE_GEMINI_API_KEY`** (obrigatória em `env.example` e injetada em build em `vite.config.ts`). Há **segundo canal legado** de chaves no cliente (`constants/apiConfig.ts` + `SettingsPage.tsx` → IndexedDB/localStorage), **parcialmente desconectado** dos serviços Gemini principais (`getApiKey` em `services/geminiService.ts` ignora Settings e só lê `VITE_GEMINI_API_KEY`).

O controle de **acesso comercial** à IA (trial, academia, recargas FitVoice, limites texto/imagem/voz) está em camadas sobrepostas: `aiAccessService.ts`, `novoAiAccessService.ts` + `academiaLimitsService.ts`, e `usageLimitService.ts` (B2C voz/texto via RPC `consume_b2c_*`). Isso **não substitui** o fato de que, tecnicamente, quem tem chave no browser **pode chamar o provedor** fora dos gates.

Existem chaves **por academia** em `gyms.gemini_api_key` (`supabase/add_gym_api_columns.sql`, `gymApiKeyService.ts`), com função `getGymApiKey` capaz de **devolver o segredo ao cliente** — porém **nenhum call site** no código chama `getGymApiKey` para montar requisições (caminho morto para resolução de chave, mas **persiste risco de RLS** se SELECT for permitido).

**Modo sem IA:** planos comerciais “SEM IA”, trial de cadastro sem IA (`teste_sem_ia_inicio`), relatórios/planos wellness **offline** (`offlineService`), biblioteca/treinos/calendário **não dependem** de Gemini. **Modo com IA:** assistente global (`TrainingCoachAssistant`), voz (`LiveConversation` / Live API), análise de progresso, dicas no home, chat/visão no chatbot — com gates mistos.

**Recomendação BYOK:** **Alternativa B** — chamadas intermediadas por **Edge Function ou backend** com credencial **por usuário** criptografada em repouso, RLS estrita, nunca SELECT da chave pelo cliente; rate limiting **técnico** na borda. Remover dependência de `VITE_GEMINI_API_KEY` em produção. **Alternativa A** (browser direto) aceitável apenas como modo avançado com aviso explícito de exposição, sem herança academia→aluno.

**Veredito técnico:** **APROVADO COM RESSALVAS** — viável planejar BYOK, desde que se resolvam: chave no bundle, duplicidade de gates, exposição `gyms.gemini_api_key`, backend externo não auditado aqui, e alinhamento Hosted (migrations 016/025 vs estado reportado em auditorias 039–040).

---

## 2. Arquitetura atual (visão lógica)

```mermaid
flowchart TB
  subgraph UI [Frontend React / Vite]
    L[Layout + TrainingCoachAssistant]
    LC[LiveConversation]
    P[Pages: Home, Analysis, Wellness, Settings]
    SET[SettingsPage - chaves IndexedDB]
  end

  subgraph Gates [Controle de acesso comercial]
    AI1[aiAccessService - trial/assinatura]
    AI2[novoAiAccessService - academia/demo]
    UL[usageLimitService - voz/texto B2C]
    AL[academiaLimitsService - RPC limites]
  end

  subgraph IA [Execução IA]
    GS[services/geminiService]
    AS[services/assistantService]
    CGS[chatbot/services/geminiService]
    IAC[iaController + localAIService Ollama]
    BE[Backend HTTP /ai/* opcional]
    GEM[Google Gemini API]
  end

  subgraph Data [Supabase + local]
    IDB[(IndexedDB databaseService)]
    SB[(Postgres: users, gyms, company_monthly_usage, RPCs)]
  end

  L --> CGS
  L --> AS
  LC --> CGS
  P --> GS
  CGS --> AI2
  CGS --> UL
  AS --> IAC
  AS --> GEM
  CGS --> BE
  CGS --> GEM
  GS --> BE
  GS --> GEM
  AI2 --> AL
  AL --> SB
  UL --> SB
  SET --> IDB
  UI --> AI1
```

**Evidência R:** `components/layout/Layout.tsx` L130–137 (`TrainingCoachAssistant` condicionado a `hasAiAccess`); `chatbot/services/geminiService.ts` L152–168 (`/ai/text`); L96–106 (cliente direto Gemini); `vite.config.ts` L84–117 (proxy `/api`).

---

## 3. Inventário de chamadas de IA

### 3.1 Provedores identificados

| Provedor | Uso | Evidência R |
|----------|-----|-------------|
| **Google Gemini** (`@google/genai`) | Chat, visão, Live Audio, TTS, moderação | `package.json`; `services/geminiService.ts`; `services/assistantService.ts`; `chatbot/services/geminiService.ts` |
| **Backend proxy** (implementação **fora** deste repo; docs Railway/Nest) | `/ai/text`, `/ai/grounded`, `/ai/maps`, `/ai/tts` | `chatbot/services/geminiService.ts` L93–94, L158+; `services/geminiService.ts` L7, L128+; `docs/CONFIGURACAO_INFRA_BACKEND.md` |
| **Ollama** (localhost) | Fallback offline / `iaController` | `services/localAIService.ts` L13–14; `services/iaController.ts` L10+ |
| **Web Speech API** (navegador) | STT antes de Gemini Live | `services/assistantService.ts` (~L616+) |
| **openGym-main/** (subpasta) | Stack própria Anthropic/OpenAI/Gemini/BYOK | `openGym-main/api/coach/adapters/*` — **INFORMATIVO**, não é runtime do app principal |

Nenhuma referência ativa a OpenAI/Anthropic no **app FitCoach** principal (fora `openGym-main`).

### 3.2 Tabela consolidada (pontos de execução)

| Arquivo | Função / fluxo | Provedor | Modelo (quando citado) | Origem da chave | Consumidor | Auth | Persistência resultado | Controle de uso | Risco |
|---------|----------------|----------|------------------------|-----------------|------------|------|------------------------|-----------------|-------|
| `services/geminiService.ts` | `getApiKey`, `getGeminiClient` | Gemini | — | `VITE_GEMINI_API_KEY` (build) | Sistema | N/A | N/A | N/A | **CRÍTICO** — chave no cliente |
| `services/geminiService.ts` | `moderateContent` | Gemini | `gemini-1.5-flash` | `getApiKey` → env | Comunidade (se usado) | Não ligado a user na função | JSON moderação | Não | **ALTO** — sem gate; função **sem call site** em pages (R) |
| `services/geminiService.ts` | `getAICoachTip` | Backend → Gemini | `gemini-1.5-flash` | Backend (**H** chave servidor) | Aluno/B2C | `user.id` no body | Dica em UI | Fallback offline | **MÉDIO** — custo no backend plataforma |
| `services/geminiService.ts` | `analyzeProgress` | Backend → Gemini | `gemini-1.5-flash` | Backend | Usuário logado | `user.id` | JSON análise | Requer online | **MÉDIO** |
| `services/geminiService.ts` | `generateWeeklyReport`, `generateWellnessPlan` | **Nenhum** (offline) | — | — | Todos | User local | IndexedDB / memória | `usageLimitsService` relatórios | **BAIXO** |
| `chatbot/services/geminiService.ts` | `sendMessageToGemini` | Backend `/ai/text` | `FLASH_MODEL` / `PRO_MODEL` | Backend + env p/ outros | Chat | `assertNovoAiAccessOrThrow`; `userId: 'chatbot'` no body | Histórico chat UI | `consumirUsoAposChamada` | **CRÍTICO** — userId fixo no backend; chave env p/ live |
| `chatbot/services/geminiService.ts` | `generateGroundedResponse`, maps, tts | Backend | flash / tts models | Backend | Chat | Parcial | UI | Parcial | **ALTO** |
| `chatbot/services/geminiService.ts` | Live Audio, visão | Gemini direto | `LIVE_AUDIO_MODEL`, `IMAGE_EDIT_MODEL` | `VITE_GEMINI_API_KEY` | Voz/visão | `checkVoiceUsage`, `assertNovoAiAccess` | Streaming | `consumirUsoAposChamada` voz | **CRÍTICO** |
| `services/assistantService.ts` | Chat, live, vídeo | Gemini + Ollama | Mesmos modelos chatbot | `VITE_GEMINI_API_KEY`, dummy em DEV | Assistente layout | Sessão local / user | localStorage prompt | Parcial | **CRÍTICO** |
| `services/localAIService.ts` | `generateLocalResponse` | Ollama | `phi3:mini` etc. | Sem chave cloud | Fallback | Local | N/A | N/A | **BAIXO** |
| `services/iaController.ts` | `generateResponse` | Ollama → Gemini | — | env + localStorage | assistant | Local | N/A | N/A | **MÉDIO** — default local AI true |
| `components/LiveConversation.tsx` | Sessão voz | Via chatbot gemini | Live | env | Aluno/prof | `checkVoiceUsage` | N/A | `usageLimitService` | **ALTO** |
| `components/chatbot/TrainingCoachAssistant.tsx` | UI coach | assistant + chatbot | — | env | Maioria perfis | Layout gate | Chat state | novoAi + usage | **ALTO** |
| `pages/HomePage.tsx` | Dica coach | `getAICoachTip` | flash | Backend/env | Logado | User | Volátil | Fallback | **MÉDIO** |
| `pages/AnalysisPage.tsx` | Análise progresso | `analyzeProgress` | flash | Backend | Logado | User | UI | Bloqueio offline | **MÉDIO** |
| `pages/WellnessPlanPage.tsx` | Plano wellness | `generateWellnessPlan` | offline | — | Todos | User | IndexedDB | N/A | **INFORMATIVO** |
| `pages/SettingsPage.tsx` | Salvar chaves API | Não conectado a `getApiKey` | — | IndexedDB/localStorage | Admin usuário | User | `saveAppSetting` | N/A | **ALTO** — credencial local legado |
| `services/gymApiKeyService.ts` | `getGymApiKey`, `updateGymApiKey` | Gemini | — | `gyms.gemini_api_key` | Admin academia | Supabase auth + `platformAuthorizationService` | Postgres | `gemini_api_usage_count` | **CRÍTICO** — SELECT chave no cliente |
| `services/billingTrackerService.ts` | `trackBillingOperation` | N/A | N/A | — | Métricas | `auth.users` | `spending_logs`, `usage_tracking` | Estimativa custo | **MÉDIO** — tabelas **H** no Hosted |
| `services/aiMetricsService.ts` | Métricas B2B2C | N/A | — | — | Sistema | user id | **H** | N/A | **INFORMATIVO** |
| `pages/AdminDashboardPage.tsx` | Exibir máscara chave global | N/A | — | `import.meta.env.VITE_GEMINI_API_KEY` | Super admin | Role | N/A | N/A | **ALTO** — prova de chave no bundle |

**Edge Functions Supabase:** **nenhuma** invoca Gemini (R: listagem `supabase/functions/*` — apenas billing/e-mail).

---

## 4. Inventário de variáveis e credenciais (sem valores)

| Variável / chave | Onde | Finalidade | Classificação |
|------------------|------|------------|---------------|
| `VITE_GEMINI_API_KEY` | `env.example` L13; `vite-env.d.ts`; `vite.config.ts` L318–323 (define compile-time) | Chave Gemini no **cliente** | **CRÍTICO** |
| `VITE_AI_BACKEND_URL` | `env.example` L30; `vite.config.ts` proxy | URL backend `/ai/*` | **MÉDIO** — servidor pode centralizar chave (**H**) |
| `GEMINI_API_KEY` / `API_KEY` | `vite.config.ts` aliases `process.env` | Compat legado bundles | **CRÍTICO** |
| `VITE_GEMINI_MASTER_API_KEY` | Comentada em `gymApiKeyService.ts` L367 | Geração automática chave academia | **ALTO** se ativada no cliente |
| `PAID_API_KEY_STORAGE_KEY`, `FREE_API_KEY_STORAGE_KEY` | `constants/apiConfig.ts` L11–12 | Chaves usuário local | **ALTO** |
| `DEFAULT_FREE_API_KEY` | `constants/apiConfig.ts` L15 | Fallback embutido no **código-fonte** | **CRÍTICO** — chave literal no repo |
| `nutria.useLocalAI` | `iaController.ts` L14 | Preferência Ollama | **BAIXO** |
| `fitcoach.assistant.customPrompt` | `assistantService.ts` L117 | Prompt usuário | **BAIXO** |
| Coluna `gyms.gemini_api_key` | `supabase/add_gym_api_columns.sql` | Chave por tenant academia | **CRÍTICO** se legível no client |
| Campos `users`: `uso_texto`, `modo_demo`, `voice_*`, `text_msg_*` | migrations 016, 022; `academiaLimitsService.ts` | Limites comerciais, não chave | **MÉDIO** |

**E (exemplo):** `env.example` documenta deploy Vercel com `VITE_GEMINI_API_KEY` — reforça modelo “chave de plataforma no front”.

**H:** Secrets do backend Nest/Railway não estão no repo; custo Gemini da plataforma pode continuar lá mesmo removendo `VITE_*` do front.

---

## 5. Modos COM IA e SEM IA

### 5.1 Onde o usuário escolhe

| Momento | Mecanismo | Escopo | Persistência | Evidência R |
|---------|-----------|--------|--------------|---------------|
| Cadastro B2C (sem código academia) | Botões **COM IA** / **SEM IA** | Individual (signup) | COM IA → `modo_demo` via `deveAtivarModoDemo`; SEM IA → `users.teste_sem_ia_inicio` | `LoginPage.tsx` L61–62, L574–604 |
| Comercial | Planos COM vs SEM IA | Por oferta Cakto/Stripe | Assinatura/webhook | `PremiumPage.tsx` L719–977 |
| Settings | Modo paid/free API + chaves | Por dispositivo/navegador | IndexedDB + localStorage | `SettingsPage.tsx` L392–406; **não** altera `getApiKey` principal |
| IA Local | `nutria.useLocalAI` | Por navegador | localStorage | `iaController.ts` |

Não há flag global única “BYOK”; coexistem **trial plataforma**, **trial IA aluno**, **modo demo 3 interações**, e **planos sem IA**.

### 5.2 Respostas objetivas (checklist Fase 047)

1. **Escolha modo:** cadastro (`LoginPage`), compra de plano (`PremiumPage`), implicitamente por não configurar IA.  
2. **Escopo:** principalmente **individual** no signup; academias compram pacote **COM IA embutida** (produto) vs manual sem IA.  
3. **Persistência:** `modo_demo`, `interacoes_demo_usadas`, `teste_sem_ia_inicio` em `users` (R: `academiaLimitsService.ts`, `LoginPage.tsx`); assinatura em `users` / `subscriptions`.  
4. **Perfis:** `Layout.tsx` oculta assistente para `USER_PERSONAL`; alunos passam por `aiAccessService`; staff usa `subscriptionService`.  
5. **Sem IA sem externo?** **Sim** para treinos, wellness offline, relatório offline, grande parte da navegação.  
6. **Obrigatório IA?** `analyzeProgress` exige rede/IA; assistente e voz são opcionais (gated). Home dica tem fallback texto fixo.  
7. **Chave ausente/inválida:** erros em `getGeminiClient`; DEV usa `dummy-key` em `assistantService.ts` L151–154; backend 503 → fallback em `getAICoachTip`.  
8. **Fallback:** Ollama (`iaController`), offline (`offlineService`), Web Speech sem Gemini, mensagens estáticas.  
9. **UI com IA desativada:** paywalls (`TrialExpiredPaywall`, `AiAccessGate`), contador trial; Premium ainda **mostra** planos COM IA.  
10. **Serviços ignoram preferência?** `generateWellnessPlan` sempre offline (ignora “COM IA”); gates **duplicados** — chatbot usa `novoAiAccessService`, `AiAccessGate` usa `aiAccessService` (**ALTO** inconsistência).

### 5.3 Fluxo simplificado atual

```
Signup → (COM IA?) → modo_demo / teste_sem_ia_inicio
Login → UserContext sync → Layout hasAiAccess (aiAccessService | subscription)
Abrir coach → TrainingCoachAssistant → assertNovoAiAccess (chatbot) + VITE_GEMINI /backend
Pós-sucesso → consumirUsoAposChamada → academiaLimitsService / consume_b2c_*
```

---

## 6. Arquitetura atual das chaves (síntese)

| Pergunta | Achado | Classificação |
|----------|--------|---------------|
| Chave no frontend? | **Sim** — `VITE_GEMINI_API_KEY` injetada no build | **CRÍTICO** |
| Chamadas diretas no browser? | **Sim** — Live, visão, `moderateContent`, parte `assistantService` | **CRÍTICO** |
| Passa por backend? | Texto/grounded/maps/tts via `/ai/*` | **MÉDIO** |
| Chave compartilhada plataforma? | **Sim** (env + `DEFAULT_FREE_API_KEY` legado) | **CRÍTICO** |
| Chave individual usuário? | Settings/IndexedDB — **não ligada** aos serviços principais | **ALTO** |
| Chave por academia? | `gyms.gemini_api_key`; admin grava via client | **CRÍTICO** |
| Criptografia? | **Não** encontrada para API keys | **CRÍTICO** |
| Logs expõem chave? | `AdminDashboardPage` mascara parcialmente; risco em erros HTTP com body | **MÉDIO** |

---

## 7. Riscos de segurança, privacidade, custo

| ID | Descrição | Classificação | Evidência |
|----|-----------|---------------|-----------|
| SEC-01 | Chave Gemini embutida no bundle (`VITE_*`) | **CRÍTICO** | R: `vite.config.ts` L318–323 |
| SEC-02 | Chave default hardcoded em `DEFAULT_FREE_API_KEY` | **CRÍTICO** | R: `constants/apiConfig.ts` L15 |
| SEC-03 | `getGymApiKey` retorna segredo ao browser | **CRÍTICO** | R: `gymApiKeyService.ts` L117–135 |
| SEC-04 | Qualquer usuário com chave pode bypass gates Postgres | **ALTO** | R: gates só no app; Gemini chamado do browser |
| SEC-05 | `checkVoiceUsage` fail-open sem usuário | **ALTO** | R: `usageLimitService.ts` L80–93 |
| SEC-06 | Payload `userId: 'chatbot'` no backend | **ALTO** | R: `chatbot/services/geminiService.ts` L162 |
| SEC-07 | Duplicidade `aiAccessService` vs `novoAiAccessService` | **MÉDIO** | R: `AiAccessGate.tsx` vs chatbot |
| SEC-08 | Backend IA não versionado — chave e logs **H** | **MÉDIO** | E: `docs/CONFIGURACAO_INFRA_BACKEND.md` |
| PRIV-01 | Prompts enviam dados de treino/peso (`analyzeProgress`) ao provedor | **MÉDIO** | R: `geminiService.ts` L164–167 |
| COST-01 | Plataforma paga Gemini via env + backend + trial/demo | **CRÍTICO** | R + E |
| COST-02 | Academia trial usa “chave global” documentada em código | **ALTO** | R: `gymApiKeyService.ts` L270–278 |

---

## 8. Alternativas BYOK

### 8.1 Credencial individual (requisitos produto)

- Titular = `auth.users.id`; sem herança automática academia→aluno; sem leitura cruzada; rotação pelo titular.  
- Compatível com multi-tenant **desde que** consumo de **credencial** seja separado do consumo **comercial** legado (a descontinuar para BYOK).

### 8.2 Provedores

Modelo lógico sugerido (implementação futura): `provider` + `encrypted_secret` + `default_model` + `generation_config` JSON + preferências UI — **Gemini primeiro**, interface estável para outros.

### 8.3 Armazenamento (comparativo)

| Opção | Segurança | Multi-dispositivo | Risco exposição | UX | Nota |
|-------|-----------|-------------------|-----------------|-----|------|
| Só sessão (memória) | Média | Não | Média | Ruim | OK para kiosk |
| localStorage/IDB | **Baixa** | Não sync | **Alta** | Boa | **Não recomendado** como único |
| Postgres criptografado + RPC | **Alta** | Sim | Baixa se sem SELECT | Boa | **Recomendado** |
| Cofre (KMS/Vault) | Muito alta | Sim | Baixa | Média | Escala enterprise |

### 8.4 Chamadas: A vs B

| | **A — Browser direto** | **B — Backend/Edge** |
|--|------------------------|----------------------|
| Prós | Menor latência; SDK atual funciona | Chave nunca no bundle; auditoria; BYOK real |
| Contras | Chave visível; BYOK “de mentira” no DevTools | Custo infra; migrar Live/visão |
| SDK hoje | `@google/genai` já no client | Mesmo SDK no Deno/Node na Edge |

**Recomendação:** **B** como caminho principal; **A** opcional “modo desenvolvedor” com termo de responsabilidade, sem armazenar na plataforma.

---

## 9. Matriz de permissões (proposta BYOK)

| Perfil | Configurar chave própria? | Usar IA | Ver chave de outro? |
|--------|---------------------------|---------|---------------------|
| Super Admin | Sim (conta pessoal) | Se configurada | **Não** |
| Proprietário / admin academia | Sim (conta pessoal) | Se configurada; não herda aos alunos | **Não** |
| Professor / personal | Sim (individual) | Se autorizado pelo produto + chave própria | **Não** |
| Aluno | Sim (individual) | Se configurada | **Não** |
| Staff plataforma | Sem acesso a secrets de usuários | N/A | **Não** (só métricas agregadas) |

Assinatura FitCoach **desacoplada** do faturamento Gemini do usuário.

---

## 10. Impactos por funcionalidade

| Funcionalidade | BYOK viável? | Sem chave | Alternativa sem IA | Adaptação |
|----------------|--------------|-----------|-------------------|-----------|
| Biblioteca / treinos / calendário | N/A | OK | Nativa | Nenhuma |
| Wellness / relatório semanal | Sim | OK | `offlineService` | Remover expectativa “IA” na UI |
| Análise progresso (`AnalysisPage`) | Sim | Indisponível ou manual | Gráficos sem narrativa IA | Gate BYOK + mensagem |
| Dica home (`getAICoachTip`) | Sim | Fallback estático (já existe) | Texto fixo | Apontar para chave usuário |
| Chat coach (`TrainingCoachAssistant`) | Sim | Ocultar/desabilitar | FAQ estático | Unificar gates |
| Voz Live (`LiveConversation`) | Sim | Desabilitar | — | Edge proxy Live |
| Visão / imagem | Sim | Desabilitar | — | Edge |
| Moderação comunidade | Sim | Fila manual / heurística | — | Backend |
| Planos IA Cakto (`StudentAiPlansPage`) | Produto | Revisar oferta | Plano plataforma sem IA | **Comercial** separar |
| Admin chaves academia (`gymApiKeyService`) | **Substituir** | — | — | Deprecar coluna |

**Nutrição:** não reintroduzir módulos removidos (R: auditorias Fase 031–032).

---

## 11. Supabase, RLS e multi-tenant

### 11.1 Objetos relacionados a IA (R)

| Objeto | Papel | Migration / script |
|--------|-------|---------------------|
| `users.modo_demo`, `interacoes_demo_usadas`, `teste_sem_ia_inicio`, `uso_*`, `voice_*` | Limites comerciais | 003/016/022 |
| `company_monthly_usage` | Uso mensal por `company_id` | **025** |
| `academy_consume_usage`, `verificar_limite_antes_uso` | Débito academia | 016, 025/025b |
| `consume_b2c_voice_seconds`, `consume_b2c_text_message` | B2C | **016** |
| `gyms.gemini_api_*` | Chave + contador academia | `add_gym_api_columns.sql` |
| `spending_logs`, `usage_tracking` | Métricas custo | docs billing (**H** aplicado) |
| `gemini_input_tokens` em billing | Tokens | `001_create_billing_system.sql` |

### 11.2 Edge Functions

Sem Gemini. BYOK futuro: nova função tipo `ai-proxy` com service role + vault.

### 11.3 Proposta de schema (somente documentação — **sem migration**)

```sql
-- PROPOSTA FASE 047 — não aplicar nesta fase
CREATE TABLE public.user_ai_credentials (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider TEXT NOT NULL DEFAULT 'google_gemini',
  key_ciphertext BYTEA NOT NULL,
  key_version SMALLINT NOT NULL DEFAULT 1,
  default_model TEXT,
  generation_config JSONB NOT NULL DEFAULT '{}',
  label TEXT,
  revoked_at TIMESTAMPTZ,
  last_used_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_user_ai_credentials_active UNIQUE (user_id, provider)
);

ALTER TABLE public.user_ai_credentials ENABLE ROW LEVEL SECURITY;
-- Políticas: INSERT/UPDATE/DELETE apenas auth.uid() = user_id
-- SELECT: negar ciphertext para authenticated; RPC security definer devolve apenas has_configured boolean
```

Criptografia: chave simétrica em **secret** Supabase (`AI_CREDENTIALS_ENCRYPTION_KEY`), nunca no client.

### 11.4 Hosted (**H**)

Auditorias **039–040** indicam ausência de `company_monthly_usage` / `academy_consume_usage` no Hosted na época da evidência. Conversa operacional recente: **026 aplicada**; **027–029** locais. **Consumo IA academia no Hosted permanece PENDENTE DE EVIDÊNCIA** atualizada.

---

## 12. Custos e responsabilidade financeira

**Hoje (R):**

- Chave plataforma no Vercel (`env.example` L50–56).  
- Trial demo 3 interações e voz/texto limitados debitados em Postgres (**cota comercial**, não token billing preciso).  
- Recargas Cakto FitVoice / turbo (`011`, webhooks) ligadas a `voice_balance_*`.  
- `billingTrackerService` estima custo USD em tabelas locais.  
- Planos “COM IA embutida” (academia/aluno) implicam **subsídio** se a chave for da plataforma.

**Separação proposta BYOK:**

1. **FitCoach.IA** — assinatura plataforma (treinos, gestão, sem tokens).  
2. **Provedor** — cobrança direta na conta Google (ou outro) do usuário.

Contadores internos podem permanecer **opcionais** só para UX (“você configurou IA”), não para cobrança.

---

## 13. Plano de implementação (etapas — não executar nesta fase)

| Fase | Entrega |
|------|---------|
| **047.1** | Decisão produto + remover `VITE_GEMINI_API_KEY` obrigatória do deploy; feature flag `BYOK_REQUIRED` |
| **047.2** | Schema `user_ai_credentials` + RPC `upsert_ai_credential`, `get_ai_credential_status` (sem leak) |
| **047.3** | Edge `ai-complete` (texto) com rate limit por `auth.uid()` |
| **047.4** | Migrar `chatbot/services/geminiService` Live/visão para Edge ou sessão efêmera |
| **047.5** | UI Settings BYOK; deprecar `SettingsPage` paid/free legado e `DEFAULT_FREE_API_KEY` |
| **047.6** | Deprecar `gyms.gemini_api_key` + `getGymApiKey`; REVOKE SELECT em ciphertext |
| **047.7** | Unificar gates em um serviço (`aiCapabilityService`: hasPlatformAccess ∧ hasUserCredential) |
| **047.8** | Desligar contagem comercial de tokens; manter logs técnicos mínimos |
| **047.9** | Revisar planos Cakto “IA embutida”; documentação BYOK |

**Arquivos tocados (futuro):** `vite.config.ts`, `env.example`, `services/geminiService.ts`, `services/assistantService.ts`, `chatbot/services/geminiService.ts`, `constants/apiConfig.ts`, `pages/SettingsPage.tsx`, `services/gymApiKeyService.ts`, `pages/AdminDashboardPage.tsx`, `components/layout/Layout.tsx`, `novoAiAccessService.ts`, `usageLimitService.ts`, `supabase/functions/*`, migrations novas.

---

## 14. Plano de testes (BYOK)

| ID | Cenário | Tipo |
|----|---------|------|
| T-BYOK-01 | Usuário A não lê ciphertext de B (API + RLS) | Integração |
| T-BYOK-02 | Professor não lê chave aluno | Integração |
| T-BYOK-03 | Academia admin não lê chave professor | Integração |
| T-BYOK-04 | Revogar chave → IA desliga, treinos OK | E2E |
| T-BYOK-05 | Sem chave → modo sem IA completo | E2E |
| T-BYOK-06 | Chave inválida → erro genérico, sem leak | E2E |
| T-BYOK-07 | Logout → sem chave em localStorage novo fluxo | E2E |
| T-BYOK-08 | Logs servidor sem padrão `AIza*` | Segurança |
| T-BYOK-09 | Build produção sem `VITE_GEMINI_API_KEY` | CI |
| T-BYOK-10 | Falha Gemini → app estável | E2E |
| T-BYOK-11 | `grep` bundle dist sem chaves | CI |

Não executar contra Hosted sem staging.

---

## 15. Pendências — confirmação humana

| # | Pergunta | Fonte |
|---|----------|-------|
| P-01 | `VITE_GEMINI_API_KEY` ainda definida em produção Vercel? | Painel Vercel |
| P-02 | Backend Railway usa qual conta Gemini? | Infra |
| P-03 | RLS em `gyms` permite SELECT de `gemini_api_key` a `authenticated`? | SQL Hosted |
| P-04 | Migrations 016/025 aplicadas após 026? | Supabase |
| P-05 | `spending_logs` / `usage_tracking` existem e estão expostos? | Hosted |
| P-06 | `vercel.json` sem rewrite `/api/ai` — proxy só em dev? | R: `vercel.json` atual |
| P-07 | Produto descontinua “IA embutida” em planos B2B? | Produto |

---

## 16. Critério de conclusão (respostas diretas)

| # | Pergunta | Resposta |
|---|----------|----------|
| 1 | Chave compartilhada Gemini? | **Sim** — `VITE_GEMINI_API_KEY` + `DEFAULT_FREE_API_KEY` legado (**CRÍTICO**) |
| 2 | Onde usada? | Build Vite, `geminiService`, `assistantService`, `chatbot/geminiService` (Live/visão), possível backend externo `/ai/*` (**H**) |
| 3 | Chaves individuais? | **Parcial** — Settings/IDB e coluna `gyms.gemini_api_key`; **não** integradas ao fluxo principal de resolução |
| 4 | Funcionalidades dependem de IA? | Coach chat/voz, análise progresso, dicas home (opcional), visão/TTS/grounded no chatbot; wellness/relatório **não** |
| 5 | Modo sem IA? | Planos sem IA, trial sem IA 3 dias, offline services, UI sem assistente quando gated |
| 6 | Melhor arquitetura BYOK? | **Backend/Edge (B)** + credencial criptografada por usuário + eliminar `VITE_GEMINI_*` |
| 7 | Impedir acesso à chave alheia? | RLS + sem SELECT ciphertext + RPC proxy; revogar `getGymApiKey` client |
| 8 | Eliminar custo plataforma IA? | Remover chave global, desacoplar planos “IA embutida”, BYOK obrigatório para features IA |
| 9 | O que alterar depois? | Ver §13; migrations BYOK; Edge proxy; serviços Gemini; deprecar gym keys; unificar gates |
| 10 | Riscos pré-implementação? | SEC-01–06; backend opaco; Hosted desalinhado; duplicidade gates; fail-open voz |

---

## 17. Veredito técnico

**APROVADO COM RESSALVAS** para planejamento da implementação BYOK.

**Ressalvas bloqueantes para produção BYOK:**

1. Remoção comprovada da chave do bundle e de `DEFAULT_FREE_API_KEY` no repositório.  
2. Confirmação **H** sobre RLS de `gyms.gemini_api_key` e inventário do backend `/ai/*`.  
3. Unificação dos gates de acesso e revisão comercial dos planos “COM IA embutida”.  
4. Estratégia para Gemini Live (hoje 100% browser + `VITE_GEMINI_API_KEY`).

---

*Documento gerado na Fase 047 — somente auditoria; nenhuma alteração de código, migration ou Hosted foi realizada.*