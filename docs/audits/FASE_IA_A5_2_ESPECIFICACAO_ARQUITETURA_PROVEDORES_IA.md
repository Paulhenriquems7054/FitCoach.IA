# FASE IA-A.5.2 — Especificação da arquitetura de provedores de IA

**Projeto:** FitCoach.IA — evolução para Coach Virtual de Musculação  
**Base:** inventário [`FASE_IA_A5_1_INVENTARIO_IA_PROPRIETARIA_OLLAMA.md`](./FASE_IA_A5_1_INVENTARIO_IA_PROPRIETARIA_OLLAMA.md)  
**Modo:** investigação, especificação e planejamento **somente** (sem implementação)  
**Data:** 2025-12-14  

**Nota:** o arquivo `FASE_IA_A5_2_RECONCILIACAO_HOSTED_BYOK.md` trata da reconciliação SQL Hosted; este documento é a **especificação de arquitetura de provedores** (Ollama + BYOK + nuvem futura).

---

## 0. Decisão estratégica (A / B / C)

| Opção | Descrição | Decisão |
|-------|-----------|---------|
| **A — Nuvem** | Provedor gerenciado (hoje: **Gemini BYOK** por aluno; futuro: credencial **plataforma** no backend) | **Principal no curto prazo** para experiência completa (visão, voz, grounding) |
| **B — Open source (Ollama)** | Modelos locais/VPS, sem API comercial por token do aluno | **Provedor alternativo** e **futuro self-hosted**; não substitui BYOK |
| **C — Híbrida** | Camada de aplicação seleciona provedor por política, não pelo modelo | **Arquitetura alvo** |

**Requisitos inegociáveis:**

1. **Gemini BYOK permanece independente** (`invokeAiWithPolicy` + `ai-proxy` + credencial individual).  
2. **Políticas de autorização não são fundidas** entre BYOK, Ollama e (futuro) nuvem da plataforma.  
3. O modelo **nunca** acessa o banco diretamente; ferramentas passam por serviços com RLS/RPC.

---

## 1. Arquitetura atual

### 1.1 Visão em camadas (como está hoje)

```text
┌─────────────────────────────────────────────────────────────────┐
│ UI: TrainingCoachAssistant │ ChatbotPopup │ páginas (Wellness…)   │
└─────────────┬──────────────────────────┬────────────────────────┘
              │                          │
    assistantService.sendAssistantMessage│  chatbot/geminiService + cotas
              │ iaController → Ollama    │  usageLimitService (legado)
              │ fallback → invokeAiWithPolicy          │
              ▼                          ▼
┌─────────────────────┐    ┌──────────────────────────────────────┐
│ localAIService      │    │ invokeAiWithPolicy (BYOK policy)      │
│ localhost:11434     │    │  → aiGatewayService.invokeAiProxy     │
│ sem auth tenant     │    │  → Edge ai-proxy + assertStudent…     │
└─────────────────────┘    │  → Gemini API (chave usuário)         │
                           └──────────────────────────────────────┘
```

**Problemas arquiteturais já evidenciados (IA-A.5.1):**

- Dois pipelines de chat (**Coach** vs **ChatbotPopup**) com regras diferentes.  
- Fallback **Ollama → Gemini BYOK** sem aviso de mudança de política de processamento.  
- `iaController` default `nutria.useLocalAI = true` (`services/iaController.ts` L14–15).  
- Comentários em `localAIService.ts` / `iaController.ts` citam integração em `geminiService.ts` que **não existe**.  
- Contexto de tenant/hat **não** entra no prompt do coach além de `User` em `trainingContextService.ts`.

### 1.2 Inventário de componentes existentes (reuso)

Legenda de estado: **IV** = implementado e validado (testes ou gate duplo); **INU** = implementado, não validado E2E; **P** = parcial; **NI** = não implementado.

| Componente | Função atual | Dependências principais | Chamadores (amostra) | Estado | Reutilização | Risco de regressão |
|------------|--------------|-------------------------|----------------------|--------|--------------|-------------------|
| **`invokeAiWithPolicy`** | Gate cliente + métrica técnica + `invokeAiProxy`; **não** debita cotas legado (`L133–136`) | `studentAiConsentService`, `studentAiProfile`, `aiGatewayService`, `platformAuthorizationService` | `geminiService.ts`, `chatbot/services/geminiService.ts`, `assistantService` (gateway/grounded), `LiveConversation`, `Layout`, `AiAccessGate` | **IV** (`studentAiPolicy.test.ts`) | **Núcleo do `GeminiBYOKProvider`** — encapsular, não reescrever policy | Alto se alterar assinatura pública |
| **`aiGatewayService.invokeAiProxy`** | Transporte Supabase Functions, mapeamento erros BYOK/rate limit | `getSupabaseClient`, `byokErrors`, `byokRedact` | Apenas `invokeAiWithPolicy` + testes | **IV** (contrato estável) | **Transporte do BYOK** dentro do registry | Médio |
| **Edge `ai-proxy`** | JWT, `assertStudentAiIndividualAccess`, rate limit, decrypt BYOK, REST Gemini | `_shared/student_ai_gate`, `byok_credentials`, `ai_proxy_rate`, `gemini_rest` | Cliente via `functions.invoke` | **INU** (deploy OK; smoke app pendente) | **Manter como runtime BYOK** | Alto (contrato externo Gemini) |
| **Edge `ai-byok-credential`** | upsert/revoke/status/validate BYOK; ignora `userId` no body | `byok_credentials`, `student_ai_gate` | `byokCredentialService`, `AiCredentialsPage` | **INU** | **Manter** | Alto (criptografia) |
| **`localAIService`** | HTTP Ollama tags/chat; modelos default `phi3:mini` + fallbacks | `fetch` browser → `localhost:11434` | `iaController` | **P** | Extrair para **`OllamaProvider`** atrás de backend | Baixo se só movido |
| **`iaController`** | Preferência localStorage; fallback genérico | `localAIService`, BYOK status | `sendAssistantMessage` (único fluxo produtivo confirmado) | **P** | **Substituir** por `AIGateway` + política explícita; não estender fallback silencioso | **Alto** (comportamento default true) |
| **`assistantService`** | Histórico RAM, personalidades, grounded/maps BYOK, coach message | `iaController`, `invokeAiWithPolicy`, IndexedDB `getUser` | `TrainingCoachAssistant.tsx` | **P** | **`AIConversationService`** + entrada única do gateway | Alto |
| **`ChatbotPopup`** | Chat rico (busca, imagem, voz); **cotas antes** de Gemini | `usageLimitService`, `chatbot/geminiService` | `ChatAssistant.tsx`, Layout | **P** | Unificar entrada no gateway; **remover** gate legado em fase posterior (IA-A.9) | **Alto** (monetização legado) |
| **`B2BPage`** | Marketing B2B: “IA inclusa”, “3 interações”, recargas | estático | rota hash | **INU** (copy desalinhado produto BYOK) | **Somente conteúdo** (fase produto); sem impacto técnico gateway | Baixo técnico / alto comercial |
| **`services/geminiService`** | Moderação, wellness, dicas — tudo BYOK | `invokeAiWithPolicy` | `HomePage`, `WellnessPlanPage`, `AnalysisPage`, `ReportsPage` | **IV** | `GeminiBYOKProvider` delega aqui | Médio |
| **`chatbot/services/geminiService`** | Chat, visão, TTS, live (parcial) | `invokeAiWithPolicy` | `ChatbotPopup`, `TrainingCoachAssistant` (voz) | **P** (live 501 na Edge) | Mesmo provider | Médio |
| **`trainingContextService`** | System prompt com `User` | `types/User` | Potencial consumidores futuros | **P** | Base do **`AIContextBuilder`** | Baixo |
| **`novoAiAccessService`** | Limite academia + demo 3 usos | `academiaLimitsService`, `consumptionCompanyContext` | Vários (não no `invokeAiWithPolicy`) | **P** | **AIUsageService (legado)** separado de BYOK | Alto se misturado |
| **`usageLimitService`** | B2C `consume_b2c_*`, `checkTextUsage` | Supabase RPC | `ChatbotPopup`, voz | **P** | Canal **comercial legado** | Alto |
| **`studentAiTechnicalMetrics`** | Telemetria leve requests BYOK | — | `invokeAiWithPolicy` | **P** | Evoluir para **`AIAuditService`** | Baixo |

**Justificativa:** não substituir `invokeAiWithPolicy` + Edges BYOK — são o único caminho **fail-closed** já testado. A evolução é **adicionar** `AIGateway` que **roteia** para provedores com políticas paralelas, mantendo BYOK como implementação interna do provedor Gemini.

---

## 2. Arquitetura proposta

### 2.1 Princípios

1. **Um contrato** `AICompletionRequest` / `AICompletionResponse` para todos os provedores.  
2. **Três políticas** independentes: `ByokPolicy`, `PlatformCloudPolicy` (futuro), `OllamaPolicy`.  
3. **Seleção explícita** de provedor (config usuário/plataforma + disponibilidade); proibido “escolha automática” que cruze classes de privacidade.  
4. **Ollama só via backend** em produção (VPS gateway); browser **não** chama `11434` diretamente.  
5. **Ferramentas** (`AIToolGateway`): o LLM recebe resultados já filtrados; chamadas originadas do servidor com `userId` + `scope` + `companyId`.

### 2.2 Componentes conceituais e equivalentes

| Conceito | Equivalente hoje | Ação IA-A.5.3+ |
|----------|-------------------|----------------|
| **AIGateway** | `invokeAiWithPolicy` (só BYOK) + `iaController` (Ollama informal) | Nova fachada unificada; BYOK permanece sub-rota |
| **AIProvider** | — | Interface TypeScript |
| **CloudAIProvider** | — | **NI** — stub + spec (credencial plataforma Supabase secret) |
| **GeminiBYOKProvider** | `invokeAiWithPolicy` + `aiGatewayService` | Adapter fino |
| **OllamaProvider** | `localAIService` | Mover HTTP para Edge/backend |
| **AIProviderRegistry** | — | Mapa `providerId → factory` + config |
| **AIContextBuilder** | `trainingContextService`, `buildPromptWithHistory` em `assistantService` | Escopo hat/company + dados autorizados |
| **AIConversationService** | `conversationHistory` em `assistantService` | Persistência + retenção |
| **AIUsageService** | `novoAiAccessService`, `usageLimitService`, `studentAiTechnicalMetrics`, rate limit Edge | **Separar canais** (ver §8) |

### 2.3 Localização do runtime (fases)

| Fase | Onde roda `AIGateway` | Onde roda Ollama |
|------|------------------------|------------------|
| **5.3 (dev)** | Módulos `services/ai/*` no cliente + **nova** Edge `ai-ollama-proxy` (ou Express local) | Dev: máquina; prod browser: **bloqueado** |
| **5.6+** | **VPS** `fitcoach-ai-gateway` (Node/Bun) + JWT Supabase | VPS mesma rede privada |
| **BYOK** | Inalterado: continua **Supabase Edge `ai-proxy`** | N/A |

---

## 3. Diagrama Mermaid (alvo)

```mermaid
flowchart TB
  subgraph Client [React - Vercel]
    UI[Assistentes e paginas IA]
    GWClient[AIGateway facade]
  end

  subgraph Policies [Politicas independentes]
    PBYOK[ByokPolicy]
    POLL[OllamaPolicy]
    PPLAT[PlatformCloudPolicy futuro]
  end

  subgraph Registry [AIProviderRegistry]
    RBYOK[GeminiBYOKProvider]
    ROLL[OllamaProvider]
    RCLOUD[CloudAIProvider]
  end

  subgraph Backend [Backend controlado]
    EdgeBYOK[Supabase Edge ai-proxy]
    EdgeOLL[ai-ollama-proxy ou VPS Gateway]
    Tools[AIToolGateway + servicos RLS]
  end

  subgraph External [Externos]
    Gemini[Google Gemini]
    Ollama[(Ollama)]
    PG[(Supabase PG)]
  end

  UI --> GWClient
  GWClient --> Policies
  Policies --> PG
  GWClient --> Registry
  RBYOK --> EdgeBYOK
  ROLL --> EdgeOLL
  RCLOUD --> EdgeBYOK
  EdgeBYOK --> Gemini
  EdgeOLL --> Ollama
  GWClient --> CTX[AIContextBuilder]
  CTX --> Tools
  Tools --> PG
```

---

## 4. Comparação de provedores

| Critério | Gemini BYOK (atual) | Ollama (alvo) | Nuvem plataforma (futuro) |
|----------|---------------------|---------------|---------------------------|
| **Quem paga API** | Aluno (chave própria) | Infra FitCoach / academia | FitCoach |
| **Policy** | `assert_student_ai_individual_access` ×2 (cliente+Edge) | **Nova** `assert_ollama_access` (a definir) | Tenant + custo + DPA |
| **Privacidade** | Dados processados Google (conta aluno) | Dados no host Ollama | Dados no provedor escolhido |
| **Multimodal** | Texto, visão, TTS, grounded (live pendente) | Inicialmente **texto**; visão depende do modelo | Depende do contrato |
| **Onde executa** | Edge Supabase | **Não** no browser em prod | Edge ou VPS |
| **Limites** | `ai_proxy_rate` (Edge) | Quotas VPS + fila | Orçamento tenant |
| **Estado** | **Implementado** | **Parcial** | **NI** |
| **Papel estratégico** | **Principal** curto prazo | Alternativo / self-host | Escala sem BYOK (opt-in academia) |

---

## 5. Estratégia do AI Gateway

### 5.1 Responsabilidades

| # | Responsabilidade | Implementação proposta |
|---|------------------|-------------------------|
| 1 | Receber solicitação do assistente | `AIGateway.complete(request)` |
| 2 | Identificar usuário | Supabase session (como hoje em `resolveAuthenticatedProfile`) |
| 3 | Validar permissões | Policy do **provedor selecionado**, não misturada |
| 4 | Contexto conversa | `AIConversationService` + `AIContextBuilder` |
| 5 | Selecionar provedor | `AIProviderRegistry.resolve(selection)` |
| 6 | Encaminhar | Adapter chama Edge/VPS |
| 7 | Resposta | Normalizar `text`, `usage`, `providerId` |
| 8 | Limites | BYOK: Edge rate; Ollama: fila/VPS; legado: **fora** do gateway BYOK |
| 9 | Registro | `AIAuditService` (sem prompt completo por padrão) |
| 10 | Indisponibilidade | Erro tipado; **sem** fallback cross-policy silencioso |

### 5.2 Contrato sugerido (especificação, não código)

```typescript
// Especificação conceitual — não implementar nesta fase

type AIProviderId = 'gemini_byok' | 'ollama' | 'platform_cloud';

type AIContextScope =
  | { kind: 'student_personal' }
  | { kind: 'student_academy'; companyId: string }
  | { kind: 'student_personal_trainer'; companyId: string }
  | { kind: 'staff'; hat: ActiveHat; companyId?: string };

type AICompletionRequest = {
  feature: string;
  prompt: string;
  systemInstruction?: string;
  operation?: 'text' | 'vision' | 'grounded' | 'tts';
  conversationId?: string;
  scope: AIContextScope;
  providerId: AIProviderId; // obrigatório — sem auto-escolha entre classes
  metadata?: Record<string, string>;
};

type AICompletionResponse = {
  text: string;
  providerId: AIProviderId;
  model?: string;
  usage?: { inputTokens?: number; outputTokens?: number };
};
```

### 5.3 Migração incremental (sem big-bang)

1. **IA-A.5.3:** introduzir `AIGateway` com **único** provider `gemini_byok` delegando a `invokeAiWithPolicy`.  
2. **IA-A.5.4:** `AIContextBuilder` + escopo hat/company.  
3. **IA-A.5.5:** `OllamaProvider` + Edge/backend; desligar `iaController` fallback silencioso.  
4. **IA-A.5.6+:** VPS gateway; unificar `ChatbotPopup` e `TrainingCoachAssistant` na mesma fachada.

---

## 6. Estratégia de contexto (activeHat e vínculos)

### 6.1 Problema

- `AuthorizationContext.switchHat` (`context/AuthorizationContext.tsx` L37–51) persiste **um** hat por sessão.  
- `resolveValidatedStudentCompanyId` (`services/consumptionCompanyContext.ts`) escolhe academia para **consumo legado**, não para prompt IA.  
- Aluno com **academia + personal** pode ter vários `UserCompanyLink`, mas o contexto IA hoje usa só `User` (`trainingContextService.ts` L11–22).

### 6.2 Regras de escopo (sem alterar modelo de dados)

| Escopo | Quando | Dados permitidos no contexto (via tools) |
|--------|--------|------------------------------------------|
| **`student_personal`** | Hat `student_b2c` ou conversa marcada “pessoal” | Perfil próprio, planos IndexedDB, histórico próprio |
| **`student_academy`** | Hat `student_academy` + `companyId` validado em links | Treinos atribuídos **daquela** academia, evolução autorizada, biblioteca tenant |
| **`student_personal_trainer`** | Hat `personal` **do aluno** não existe — aluno atendido por PT via vínculo empresa tipo personal | **NECESSITA INVESTIGAÇÃO:** mapear `companyId` do personal no link; **nunca** mesclar com academia |
| **`staff` (professor/admin)** | Hats `gym_*` | Dados de alunos **somente** com permissão staff + `companyId` |

**Regra de ouro:** cada tool call carrega `(authUserId, scope.companyId?, scope.kind)` e o serviço valida com `userHasCompanyAccess` / RPC existentes — **igual consumo**, não inferir do prompt.

### 6.3 Hat vs vínculos simultâneos

- UI já força troca de hat; IA deve **ler** `activeHat` + `fitcoach.active_company_id` (session) **no momento da mensagem**.  
- Se o usuário tem dois vínculos de aluno (academia A e personal B), **duas conversas** ou **escopo explícito** na UI — não fundir contextos.  
- Professor vendo aluno: escopo `staff` com `studentId` alvo validado por serviço de gestão (fora desta fase).

### 6.4 AIContextBuilder (conteúdo)

1. System base musculação (anti-nutrição já em `trainingContextService`).  
2. Fatos estruturados allowlist (nome, objetivo, limitações autorizadas).  
3. Resumo de sessão (últimos N turnos da `AIConversationService`).  
4. **Não** injetar JSON bruto de IndexedDB inteiro — sob demanda via tools.

---

## 7. Política de fallback e seleção de provedor

### 7.1 Situação atual (anti-padrão)

`iaController.generateResponse` (`services/iaController.ts` L66–98):

1. Se `useLocalAI` (default **true**) e Ollama OK → responde **sem** policy BYOK.  
2. Se falhar → `fallbackFunction` → `invokeAssistantGateway` → **Gemini BYOK** (policy aplicada).

Isso viola: privacidade (local → nuvem), consentimento e transparência.

### 7.2 Política alvo

| Regra | Detalhe |
|-------|---------|
| **F1** | Provedor é escolhido **antes** da chamada (`providerId` obrigatório). |
| **F2** | Fallback **dentro** da mesma classe (ex.: modelo Ollama A → B) permitido. |
| **F3** | Fallback **entre** classes (Ollama → BYOK) **proibido** sem ação explícita do usuário e registro de auditoria. |
| **F4** | Se BYOK indisponível → erro `BYOK_NOT_CONFIGURED`; **não** acionar Ollama automaticamente. |
| **F5** | Em produção web, `ollama` só se usuário/platform habilitou e backend autorizou. |
| **F6** | UI mostra badge: “Processado localmente (Ollama)” vs “Sua chave Gemini (Google)”. |

### 7.3 Matriz de decisão

| Config usuário | Ollama up | BYOK ok | Resultado |
|----------------|-----------|---------|-----------|
| `gemini_byok` | * | sim | BYOK |
| `gemini_byok` | * | não | Erro configurar chave |
| `ollama` | sim | * | Ollama via backend |
| `ollama` | não | * | Erro indisponível (opcional: mensagem offline template) |
| `platform_cloud` (futuro) | * | * | Policy plataforma + tenant |

---

## 8. Estratégia de cotas e monetização

### 8.1 Divergências atuais

| Sistema | O que mede | Onde | Relação com BYOK |
|---------|------------|------|------------------|
| **BYOK** | Rate limit técnico | Edge `consumeAiProxyRateLimit` | **Independente** — aluno paga Google |
| **`invokeAiWithPolicy`** | Comentário: não debita academia/B2C | Cliente | Correto para BYOK |
| **`ChatbotPopup`** | `checkTextUsage` + `incrementTextMessageCount` | Antes de Gemini | **Conflito** com BYOK-only |
| **`novoAiAccessService`** | Limites academia + demo 3 | `academiaLimitsService` | Modelo “IA inclusa” |
| **`B2BPage`** | Promete IA inclusa | Marketing | **Conflito** produto |

### 8.2 Separação proposta (sem mudar regras nesta fase)

| Canal | Objeto | Gateway |
|-------|--------|---------|
| **Limites comerciais plano B2B** | Licenças, features plataforma | Billing/subscription (fora inferência) |
| **Uso IA plataforma (futuro)** | Tokens/minutos por tenant | `AIUsageService` + Postgres |
| **Uso BYOK** | Métricas técnicas, abuse rate | Edge + `studentAiTechnicalMetrics` |
| **Uso Ollama** | CPU/minutos VPS | Métricas gateway + opcional quota tenant |
| **Legado demo 3 / academia** | `verificar_limite_antes_uso` | **Deprecar** para inferência; manter até IA-A.9 |

**Princípio:** `AIGateway` para BYOK **não** chama `checkTextUsage`. Unificação do `ChatbotPopup` remove o gate legado numa fase dedicada com aprovação comercial.

---

## 9. Políticas independentes por provedor

### 9.1 Gemini BYOK

- Preservar: credencial individual, RPC + Edge gate, proxy, sem chave no frontend (`geminiService.getApiKey` retorna null — `services/geminiService.ts` L27–29).  
- **Não modificar** nesta fase (restrição IA-A.5.2).

### 9.2 IA nuvem da plataforma (futuro)

- Credencial em secret Supabase / Vault VPS.  
- Limites por `companyId` e orçamento mensal.  
- Retenção: prompts **não** logados em produção; opt-out tenant.  
- **CloudAIProvider** inicialmente **NI** — apenas desenho.

### 9.3 Ollama

- **Autorização própria** (RPC ou regra gateway): papéis permitidos (ex.: dev, tenant com flag, nunca visitante).  
- **Não herdar** `assert_student_ai_individual_access`.  
- Browser **não** acessa Ollama; JWT curto para Edge/VPS.  
- Tools: lista fechada; cada tool valida tenant.  
- Expor Ollama na internet: **proibido** (firewall + auth).

---

## 10. Avaliação de modelos locais (sem benchmarks)

**Hardware de referência (auditoria):** i7-4790S, 32 GB RAM, sem CUDA útil; inferência **CPU**.

### 10.1 Critérios de seleção

| Critério | Peso |
|----------|------|
| RAM em CPU (Q4) | Alto |
| Qualidade PT-BR (instrução) | Alto |
| Seguir system prompt (coach) | Alto |
| Tool/function calling | Médio (fase posterior) |
| Licença comercial SaaS | Obrigatório |
| Tamanho disco | Médio |

### 10.2 Candidatos (não medidos — lista para IA-A.5.3+ piloto)

| Modelo (família) | Ordem grandeza RAM (Q4 CPU) | Licença típica | Notas |
|------------------|------------------------------|----------------|-------|
| **Phi-3 mini** | ~4–8 GB | MIT | Já default em `localAIService.ts` |
| **Llama 3.2 3B** | ~4–6 GB | Llama Community | BOM candidato PT |
| **Qwen2.5 3B/7B** | 3B menor / 7B ~8–12 GB | Apache-2.0 | Instrução forte; 7B pesado em CPU |
| **Gemma 2 2B** | ~3–5 GB | Gemma ToU | Verificar ToU comercial |
| **Mistral 7B** | ~10–14 GB | Apache-2.0 | Só com RAM disponível; lento em CPU |
| **Llama 3.1 8B** | listado como fallback | Llama Community | **Provável lento** em i7-4790S |

**Recomendação especificação:** piloto dev com **Phi-3 mini** ou **Llama 3.2 3B**; evitar 7B+ como default em CPU; produção VPS com GPU futura.

**Proibido nesta fase:** download, install Ollama, benchmarks.

---

## 11. Arquitetura de desenvolvimento

| Item | Configuração |
|------|----------------|
| Frontend | Vite → Vercel (atual) |
| Auth | Supabase JWT (atual) |
| BYOK | Edge local via `supabase functions serve` ou Hosted |
| Ollama | **Máquina dev** + **Edge `ai-ollama-proxy`** apontando `OLLAMA_HOST` (env Edge) |
| Gateway modules | `services/ai/` (planejado) importados só pelo app |
| Testes | Unit: policies; integração: mock Ollama HTTP |
| Feature flags | `VITE_AI_PROVIDER_DEFAULT=gemini_byok` em prod preview |

**Autenticação serviço-a-serviço (Ollama path):**

- Cliente envia JWT Supabase para Edge/VPS.  
- Edge valida usuário + `OllamaPolicy`.  
- Edge chama Ollama em rede privada (`127.0.0.1` ou docker).

---

## 12. Arquitetura de produção (futura)

```text
                    Internet
                        │
          ┌─────────────┴─────────────┐
          │   Vercel (SPA React)      │
          └─────────────┬─────────────┘
                        │ HTTPS + JWT
          ┌─────────────┴─────────────┐
          │ Supabase (Auth + PG)      │
          │  - ai-proxy (BYOK)        │
          │  - ai-byok-credential     │
          │  - ai-ollama-proxy (opc.) │
          └─────────────┬─────────────┘
                        │ rede privada
          ┌─────────────┴─────────────┐
          │ VPS fitcoach-ai-gateway   │
          │  - Ollama :11434          │
          │  - fila / rate limit      │
          └───────────────────────────┘
```

**Migração local → VPS:** alterar apenas `OLLAMA_BASE_URL` no provider server-side; contrato `AIGateway` inalterado.

**Segredos:** BYOK ciphertext em PG; plataforma cloud em Supabase Secrets; VPS com Ollama sem API key pública.

---

## 13. Segurança (controles especificados)

| Ameaça | Criticidade | Mitigação |
|--------|-------------|-----------|
| Vazamento entre tenants | Alta | Scope + tools com `companyId` validado |
| Prompt injection | Alta | System fixo; tools allowlist; sanitizar saídas UI |
| BYOK no frontend | Alta | Manter arquitetura atual |
| Ollama público | Alta | Firewall, auth JWT, não bind 0.0.0.0 |
| Troca indevida de provedor | Alta | Política §7 |
| Abuso consumo | Média | Rate limit BYOK; quota Ollama VPS |
| Excesso PII no prompt | Alta | Context builder minimização |
| Tools sem auth | Alta | `AIToolGateway` server-side |
| Retenção conversas | Média | Política LGPD por tenant; TTL |

---

## 14. Riscos de implementação

| Risco | Prob. | Impacto | Mitigação |
|-------|-------|---------|-----------|
| Regressão BYOK ao unificar gateway | Média | Alto | Fase 5.3 só delega `invokeAiWithPolicy` |
| ChatbotPopup ainda com cotas | Alta | Médio | IA-A.9 explícita |
| Performance Ollama CPU | Alta | Médio | Escopo texto; VPS GPU depois |
| Dual vínculo aluno mal especificado | Média | Alto | Investigação produto + testes links |
| Duplicar `geminiService` chatbot/app | Média | Médio | Provider único, dois entrypoints temporários |

---

## 15. Plano de implementação IA-A.5.3 (próxima fase autorizada)

**Escopo IA-A.5.3** (quando aprovado — **não iniciar agora**):

1. Criar `services/ai/types.ts` — contratos `AICompletionRequest/Response`, `AIProviderId`.  
2. Criar `services/ai/providers/GeminiBYOKProvider.ts` — delegação 1:1 a `invokeAiWithPolicy`.  
3. Criar `services/ai/AIGateway.ts` — roteamento sem fallback cross-provider.  
4. Criar `services/ai/policies/ByokPolicy.ts` — wrapper `assertStudentAiPolicyOrThrow`.  
5. Testes: gateway rejeita `providerId` inconsistente; BYOK path igual snapshots atuais.  
6. **Não** remover `iaController` ainda; **não** deploy Ollama prod.  
7. Documentar flag desligar default `useLocalAI` em build produção (tarefa 5.5).

**Fora de 5.3:** Edge Ollama, VPS, RAG, mudança ChatbotPopup, SQL, BYOK.

---

## 16. Critérios de aceitação (IA-A.5.2)

| # | Critério | Atendido |
|---|----------|----------|
| 1 | Arquitetura atual documentada com evidências | Sim (§1, tabela §1.2) |
| 2 | Arquitetura proposta híbrida C com BYOK independente | Sim (§0, §2) |
| 3 | Diagrama Mermaid | Sim (§3) |
| 4 | Comparação de provedores | Sim (§4) |
| 5 | Estratégia AI Gateway | Sim (§5) |
| 6 | Estratégia de contexto multi-vínculo | Sim (§6) |
| 7 | Política de fallback explícita | Sim (§7) |
| 8 | Estratégia de cotas separada | Sim (§8) |
| 9 | Modelos locais + critérios (sem benchmark) | Sim (§10) |
| 10 | Dev vs prod | Sim (§11–12) |
| 11 | Riscos e segurança | Sim (§13–14) |
| 12 | Plano IA-A.5.3 | Sim (§15) |
| 13 | Nenhum código/SQL/Hosted alterado | Sim |

---

## 17. Encerramento

| Pergunta | Resposta |
|----------|----------|
| Pronto para **IA-A.5.3** (implementação contratos + BYOK adapter)? | **Sim**, após **aprovação explícita** desta especificação |
| Bloqueadores | Smoke BYOK E2E; decisão produto B2B/copy; regra escopo aluno+personal |
| Não fazer agora | Implementação, Ollama install, migrations, alteração BYOK/cotas |

**Aguardar autorização para iniciar IA-A.5.3.**