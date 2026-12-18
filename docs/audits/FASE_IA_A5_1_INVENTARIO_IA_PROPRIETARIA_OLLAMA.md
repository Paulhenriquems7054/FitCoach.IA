# FASE IA-A.5.1 — Inventário técnico: IA proprietária, Ollama e BYOK

**Projeto:** FitCoach.IA  
**Modo:** READ-ONLY (repositório + inventário local leve).  
**Data:** 2025-12-14  
**Nota de numeração:** Esta fase é o inventário **IA proprietária/Ollama**. O pacote Hosted BYOK documentado em `FASE_IA_A5_*` / `FASE_IA_A6_*` é trilha paralela já executada em produção (migrations + Edges, evidência `FASE_IA_A6_EVIDENCIA_APPLY.md`).

**Não** foram alterados código, migrations, Hosted, Ollama ou dependências nesta auditoria.

---

## 1. Resumo executivo

| Área | Situação |
|------|----------|
| **Gemini BYOK (nuvem)** | **IMPLEMENTADO** no repo; **IMPLEMENTADO, NÃO VALIDADO** em produção (falta smoke formal no app). Caminho único: `invokeAiWithPolicy` → `ai-proxy` → Postgres + Edge. |
| **Ollama (local)** | **PARCIALMENTE IMPLEMENTADO**: `localAIService.ts` + `iaController.ts`; uso **real** limitado a `sendAssistantMessage` (`assistantService.ts`). **Sem** política multi-tenant, **sem** gateway, **sem** env Vite; URL fixa `localhost:11434`. |
| **Legado comercial IA** | **IMPLEMENTADO, NÃO VALIDADO** no Hosted: `usageLimitService`, `ChatbotPopup` (cotas antes do Gemini), `novoAiAccessService`, `verificar_limite_antes_uso` (R14 Hosted). |
| **Dados de contexto** | **Misto**: muito em **IndexedDB** (`databaseService.ts`); treinos cloud em `preconfigured_workouts` (tipos em `supabaseService.ts`); GIFs/biblioteca estática (`exerciseGifService.ts`). **Sem** pipeline RAG. |
| **Autorização multi-tenant** | **IMPLEMENTADO** para rotas UI (`auth/permissionDefinitions.ts`, `userCompanyLinksService.ts`); **NECESSITA INVESTIGAÇÃO** para IA com aluno com vínculos academia + personal simultâneos (vários hats, um `activeHat`). |
| **Hardware dev (esta máquina)** | i7-4790S, ~32 GB RAM, GPU integrada Intel HD 4600; **Ollama não encontrado no PATH**; CUDA **não** aplicável. |
| **Aptidão para próxima fase (IA-A.5.2 desenho Ollama)** | **Sim, com ressalvas**: arquitetura BYOK não deve ser fundida com Ollama; construir camada de provedores reutilizando `invokeAiWithPolicy` / `aiGatewayService` como referência, não duplicar. |

---

## 2. Estrutura atual dos serviços de IA

### 2.1 Camada BYOK / Gemini (nuvem)

| Componente | Caminho | Classificação |
|------------|---------|---------------|
| Política cliente | `services/invokeAiWithPolicy.ts` | IMPLEMENTADO E VALIDADO (testes `services/__tests__/studentAiPolicy.test.ts`) |
| Transporte Edge | `services/aiGatewayService.ts` → `supabase/functions/ai-proxy/index.ts` | IMPLEMENTADO; Hosted deploy 2025-12-14 |
| Credencial BYOK | `services/*byok*`, `pages/AiCredentialsPage.tsx`, Edge `ai-byok-credential` | IMPLEMENTADO, NÃO VALIDADO E2E |
| Consentimento | `services/studentAiConsentService.ts`, RPCs migration 050–052 | IMPLEMENTADO no Hosted (R0-B 14/14) |
| Gemini app principal | `services/geminiService.ts` | IMPLEMENTADO — chama `invokeAiWithPolicy` |
| Gemini chatbot embutido | `chatbot/services/geminiService.ts` | IMPLEMENTADO — `invokeAiWithPolicy` (+ áudio/live paths especiais) |
| Assistant grounded / gateway | `services/assistantService.ts` (`invokeAssistantGateway`, `generateGroundedResponse`) | IMPLEMENTADO — BYOK via policy |
| UI gate | `components/AiAccessGate.tsx`, `Layout.tsx` (`getStudentAiEligibility`) | IMPLEMENTADO |

**Evidência de centralização:** exports de texto/visão no app passam por `invokeAiWithPolicy` (grep em `services/geminiService.ts`, `chatbot/services/geminiService.ts`, `assistantService.ts`, `LiveConversation.tsx`).

### 2.2 Camada Ollama / local

| Componente | Caminho | Classificação |
|------------|---------|---------------|
| HTTP Ollama | `services/localAIService.ts` — `OLLAMA_BASE_URL = http://localhost:11434`, modelos `phi3:mini` + fallbacks | IMPLEMENTADO, NÃO VALIDADO em CI |
| Preferência localStorage | `services/iaController.ts` — `nutria.useLocalAI`, default **true** | IMPLEMENTADO |
| Fallback Local → BYOK | `iaController.generateResponse` → callback (em `assistantService` chama `invokeAssistantGateway`) | PARCIALMENTE IMPLEMENTADO — **sem** `invokeAiWithPolicy` no ramo Ollama |
| Consumidor | `services/assistantService.ts` `sendAssistantMessage` | IMPLEMENTADO |
| `TrainingCoachAssistant` | `components/chatbot/TrainingCoachAssistant.tsx` → `sendAssistantMessage` | IMPLEMENTADO |
| `geminiService.ts` + Ollama | — | **NÃO IMPLEMENTADO** (doc `docs/IA_LOCAL_README.md` desatualizado) |
| `ChatbotPopup` | `chatbot/components/ChatbotPopup.tsx` | **NÃO** usa Ollama — só Gemini + cotas legado |
| UI Settings IA Local | `pages/SettingsPage.tsx` | **NÃO IMPLEMENTADO** (só purge legacy keys); README cita seção inexistente |
| Scripts | `local-server/*` | IMPLEMENTADO (auxiliar; NECESSITA validação operacional) |

### 2.3 Legado comercial / cotas

| Componente | Evidência | Classificação |
|------------|-----------|---------------|
| `usageLimitService` | `chatbot/components/ChatbotPopup.tsx` L117–132 | IMPLEMENTADO, NÃO VALIDADO pós-BYOK |
| `novoAiAccessService` | `services/novoAiAccessService.ts` | IMPLEMENTADO |
| `aiAccessService` | `services/aiAccessService.ts` | IMPLEMENTADO (legado) |
| Flags `canConsumeAi` staff | `auth/permissionDefinitions.ts` L107–127 | IMPLEMENTADO — **não** alinhado à política BYOK só-aluno |
| Hosted `verificar_limite_antes_uso` | IA-A.5 coleta | IMPLEMENTADO no PG |

---

## 3. Situação Gemini BYOK

- **Política:** consent + perfil aluno formal (`studentAiProfile.ts`) + RPC `assert_student_ai_individual_access`; developer/super-admin excluídos em `invokeAiWithPolicy.ts` L88–105.
- **Segredos:** ciphertext em `user_ai_credentials`; decrypt na Edge (`_shared/byok_crypto.ts`); secret `AI_CREDENTIALS_ENCRYPTION_KEY`.
- **Hosted (2025-12-14):** pacote SQL + Edges aplicados — ver `FASE_IA_A6_EVIDENCIA_APPLY.md`.
- **Gap produto:** B2C elegível vs gate SQL (planejado IA-A.8); landing B2B ainda vende IA inclusa (`pages/B2BPage.tsx`).

**Classificação:** IMPLEMENTADO; produção **NÃO VALIDADA** por smoke automatizado.

---

## 4. Situação integração Ollama

- Integração **existe** e chama `GET /api/tags`, `POST /api/chat` (`localAIService.ts`).
- **Isolamento:** nenhum — qualquer sessão browser com Ollama local responde; não consulta `assertStudentAiPolicyOrThrow`.
- **Fallback:** Ollama indisponível → tenta BYOK sem passar por policy no primeiro ramo do controller (policy só no callback gateway).
- **Produção Vercel:** chamadas a `localhost:11434` **falham** para usuários finais (só faz sentido em dev ou app desktop futuro).
- **Ollama nesta máquina:** `ollama` **não** no PATH (auditoria 2025-12-14).

**Classificação:** PARCIALMENTE IMPLEMENTADO; **não** é infraestrutura proprietária multi-tenant.

---

## 5. Mapa de interface

| Superfície | Arquivo | Provedor | Classificação |
|----------|---------|----------|---------------|
| Coach flutuante | `components/chatbot/TrainingCoachAssistant.tsx` | Ollama→BYOK→offline | IMPLEMENTADO |
| Chatbot rico | `chatbot/components/ChatbotPopup.tsx` | Gemini BYOK + cotas | IMPLEMENTADO |
| Minha IA | `pages/AiCredentialsPage.tsx` | BYOK setup | IMPLEMENTADO |
| Planos IA comercial | `pages/StudentAiPlansPage.tsx` | Cakto legado | IMPLEMENTADO (desalinhado produto) |
| Venda B2B | `pages/B2BPage.tsx` | marketing IA inclusa | IMPLEMENTADO (copy legado) |
| Voz ao vivo | `components/LiveConversation.tsx` | eligibilidade BYOK | IMPLEMENTADO, NÃO VALIDADO |
| Indicadores limite | `usageLimitService`, banners trial | legado | PARCIALMENTE IMPLEMENTADO |

**Seleção de provedor na UI:** não existe toggle unificado; apenas `nutria.useLocalAI` (localStorage) sem tela ativa em Settings.

---

## 6. Mapa backend e integrações

| Tipo | Itens IA-relevantes |
|------|---------------------|
| **Edge Functions** | `ai-proxy`, `ai-byok-credential` (+ billing/webhook não-IA) |
| **Express** | `server/gym-server.js` — sem proxy IA central |
| **Supabase RPC** | consent/assert/rate limit 030–052; legado `verificar_limite_antes_uso`, `consume_b2c_*` (ausentes em parte no Hosted) |
| **Cliente direto PG** | Revogado para BYOK tables (service_role + Edge) |

**Não existe** hoje: API Route Vercel dedicada a IA; **não existe** `AIGateway` backend próprio.

---

## 7. Autenticação e permissões

### 7.1 Fluxo

1. **Supabase Auth** — `authService.getCurrentUserProfile()` (`services/supabaseService.ts`).
2. **Contexto plataforma** — RPC `get_platform_authorization_context` (via `platformAuthorizationService`).
3. **Vínculos** — RPC `get_user_company_links` → `UserCompanyLink[]` (`userCompanyLinksService.ts`): `student_license` + `membership`.
4. **Hats** — `deriveAvailableHats` (`auth/roleDefinitions.ts`); **um** `activeHat` por sessão (`auth/homeResolver.ts`, precedência em `auth/hatPrecedence.ts`).
5. **Flags** — `computeNormalizedFlags` (`auth/permissionDefinitions.ts`): `canAccessStudentArea`, `canConsumeAi`, etc.

### 7.2 Papéis vs IA

| Hat / papel | Área UI | `canConsumeAi` (flag) | BYOK `invokeAiWithPolicy` |
|-------------|---------|----------------------|---------------------------|
| `student_*` | aluno | false | aluno elegível (formal) |
| `gym_admin`, trainer | staff | true (flag) | **negado** (not student) |
| `personal` | personal | true | **negado** |
| platform_* | interno | true | **negado** |

### 7.3 Aluno academia + personal

- Um usuário pode ter **vários** `UserCompanyLink` (várias empresas, licença aluno + membership staff em teorias distintas).
- **NECESSITA INVESTIGAÇÃO:** regra de qual `companyId` alimenta contexto de treino quando há vínculo com academia e com personal; `activeHat` único não combina permissões de dois tenants para IA.
- **Não presumir** que RLS em uma empresa libera dados de outra.

**Classificação:** IMPLEMENTADO para UI; **PARCIAL** para contexto IA multi-vínculo.

---

## 8. Tabelas / RLS / dados (mapa resumido)

| Fonte | Onde | Tipo | Uso IA futuro |
|-------|------|------|----------------|
| Perfil | `public.users` + RLS | Estruturada | Contexto básico (nome, objetivo) — já em `trainingContextService.ts` |
| Vínculos | `company_memberships`, `company_licenses`, RPC links | Estruturada | **AIPermissionService** |
| Treinos cloud | `preconfigured_workouts` (tipos `supabaseService.ts`) | Estruturada | SQL autorizado + RLS |
| Plano/wellness | IndexedDB `wellnessPlans`, localStorage legado | Local | Context builder cliente (limitado) |
| Chat | IndexedDB `chatMessages`; RAM `conversationHistory` em `assistantService.ts` | Histórico | Conversation service |
| Biblioteca exercícios | Assets + `exerciseGifService.ts` | Documental/estático | RAG candidato |
| Billing IA | `users` colunas uso_*, `ai_usage*` (legado) | Operacional | Não enviar ao modelo; desacoplar |

**RLS:** não auditadas linha a linha nesta fase (restrição READ-ONLY SQL write). Evidência de policies em backup/repo para `preconfigured_workouts`.

---

## 9. Inventário hardware local (2025-12-14, máquina dev)

| Item | Valor |
|------|--------|
| SO | Windows (win32 10.0.26100) |
| CPU | Intel Core i7-4790S @ 3.20 GHz — 4 núcleos / 7 lógicos |
| RAM | ~32 GB |
| GPU | Intel HD Graphics 4600 (integrada; VRAM dedicada desprezível para LLM) |
| CUDA | **Não** identificado |
| Disco livre | C: ~115 GB; D: ~55 GB (repo); E/F: ~172 / ~285 GB |
| Ollama instalado | **Não** no PATH |

**Implicação:** modelos 7B+ em CPU são lentos; `phi3:mini` em doc é razoável para testes; produção servidor dedicado futuro recomendado.

---

## 10. Arquitetura futura recomendada (reuso vs novo)

| Conceito solicitado | Equivalente atual | Recomendação |
|--------------------|--------------------|--------------|
| **AIGateway** | `invokeAiWithPolicy` + `aiGatewayService` | **Estender**, não substituir BYOK; adicionar ramo `provider: 'ollama' \| 'gemini_byok'` |
| **AIProvider** | — | **Criar** interface; `GeminiByokProvider`, `OllamaProvider` |
| **OllamaProvider** | `localAIService.ts` | **Refatorar** para implementar contrato; URL configurável (env) |
| **GeminiProvider** | Edge `ai-proxy` | **Manter** |
| **AIContextBuilder** | `trainingContextService.ts` (mínimo) | **Expandir** com serviços autorizados por tenant |
| **AIPermissionService** | `invokeAiWithPolicy` + auth flags | **Unificar** Ollama + BYOK; remover `canConsumeAi` legado para inferência |
| **AIConversationService** | `assistantService` history in-memory | **Persistir** com regras de retenção |
| **AIToolGateway** | — | **NÃO IMPLEMENTADO** — wrappers sobre `services/*`, nunca SQL direto ao modelo |
| **AIKnowledgeRetrieval** | — | **NÃO IMPLEMENTADO** — RAG sobre exercícios/docs |
| **AIAuditService** | `studentAiTechnicalMetrics.ts` | **PARCIAL** — expandir logs sem PII |

**Backend separado do Vercel:** viável para Ollama (servidor com GPU/CPU); cliente Vercel chama HTTPS interno; BYOK pode permanecer Supabase Edge.

**Migração Ollama local → servidor:** abstrair `OLLAMA_BASE_URL` + auth mTLS/JWT no provider.

---

## 11. Diagrama de comunicação (alvo)

```mermaid
flowchart TB
  subgraph UI [Frontend React]
    TCA[TrainingCoachAssistant]
    CP[ChatbotPopup]
    MIC[AiCredentialsPage]
  end

  subgraph AppLayer [Camada aplicacao - alvo]
    GW[AIGateway / invokeAiWithPolicy estendido]
    PERM[AIPermissionService]
    CTX[AIContextBuilder]
    CONV[AIConversationService]
    TOOL[AIToolGateway]
  end

  subgraph Providers [Provedores]
    OLL[OllamaProvider]
    GEM[GeminiByokProvider]
  end

  subgraph Runtime [Runtime]
    OLLAMA[(Ollama host)]
    EDGE[Supabase Edge ai-proxy]
    PG[(Postgres RLS)]
  end

  TCA --> GW
  CP --> GW
  MIC --> PG
  GW --> PERM
  PERM --> PG
  GW --> CTX
  CTX --> TOOL
  TOOL --> PG
  GW --> CONV
  GW --> OLL
  GW --> GEM
  OLL --> OLLAMA
  GEM --> EDGE
  EDGE --> PG
  EDGE --> Google[Google Gemini API]
```

**Estado atual (simplificado):** `ChatbotPopup` → Gemini BYOK **e** cotas legado; `TrainingCoachAssistant` → Ollama/BYOK **sem** PERM unificado.

---

## 12. Riscos e mitigação

| Risco | Criticidade | Mitigação proposta |
|-------|-------------|-------------------|
| Prompt injection | Alta | System prompts fixos; tools com allowlist; sem exec SQL pelo modelo |
| Vazamento multi-tenant | Alta | `AIPermissionService` + `companyId` explícito; testes dual-link |
| Ollama sem policy | Alta | Proibir produção até paridade com BYOK |
| Fallback indevido Local→Gemini | Média | Falha Ollama não chama BYOK sem consent |
| Exposição BYOK | Alta | Manter Edge-only decrypt; auditoria R06/R10 |
| Excesso de contexto PII | Alta | Context builder com campos allowlist; minimização |
| Legado cotas bloqueia BYOK | Média | IA-A.9 desacoplamento `ChatbotPopup` |
| `canConsumeAi` staff | Média | Separar “acesso comercial” de “provedor inferência” |
| Histórico só RAM | Média | Persistência + retenção LGPD |
| Doc IA_LOCAL desatualizado | Baixa | Atualizar na fase doc |

---

## 13. Dependências e pré-requisitos

1. Smoke BYOK pós-IA-A.6 no app.
2. Decisão produto: Ollama só dev / desktop / servidor academy.
3. Hardware ou VPS para Ollama em produção.
4. Política de contexto por `activeHat` + `activeCompanyId`.
5. Desacoplamento legado IA (`usageLimitService`, B2BPage copy).
6. Opcional: backend gateway Node se Edge não hospedar Ollama.

---

## 14. Plano das próximas sete fases (proposta)

| Fase | Conteúdo | Depende de |
|------|----------|------------|
| **IA-A.5.2** | Especificação `AIProvider` + `AIGateway`; matriz permissões Ollama/BYOK; sem código prod | Este inventário |
| **IA-A.5.3** | `OllamaProvider` + config; policy service; remover default `useLocalAI=true` em produção | 5.2 |
| **IA-A.5.4** | `AIContextBuilder` + `AIToolGateway` (treinos, perfil, links) | 5.3, auth |
| **IA-A.5.5** | Unificar `TrainingCoachAssistant` e rotas chat; desligar fallback cego | 5.3–5.4 |
| **IA-A.5.6** | Deploy Ollama servidor (ou sidecar); URL segura; opcional API gateway | Infra |
| **IA-A.5.7** | RAG piloto biblioteca exercícios | 5.4 |
| **IA-A.5.8** | Testes segurança, auditoria, piloto academia | 5.5–5.7 |

**BYOK paralelo:** manter trilha IA-A.8 (elegibilidade B2C) e IA-A.9 (legado comercial) conforme planejamento anterior.

---

## 15. Critério de encerramento IA-A.5.1

| Pergunta | Resposta |
|----------|----------|
| O que já existe? | BYOK completo no código + Hosted; Ollama mínimo local; legado comercial ativo |
| O que funciona? | BYOK path em testes unitários; Edges deployadas; Ollama **se** daemon local |
| O que corrigir? | Policy Ollama; cotas Chatbot; copy B2B; docs IA_LOCAL; dual-tenant context |
| O que construir? | Provider layer, context/tools, RAG opcional, gateway servidor |
| Bloqueadores | Smoke BYOK; regra contexto multi-vínculo; desacoplamento legado |
| Aptos para **IA-A.5.2** (desenho Ollama)? | **Sim** — aguardar autorização explícita |

---

## 16. Índice de evidências (amostra)

| Descoberta | Evidência |
|------------|-----------|
| Policy BYOK | `services/invokeAiWithPolicy.ts` |
| Ollama HTTP | `services/localAIService.ts` L13–14 |
| Único uso iaController | `services/assistantService.ts` L270 |
| Chatbot cotas | `chatbot/components/ChatbotPopup.tsx` L117–132 |
| IndexedDB stores | `services/databaseService.ts` L5–13, L19–20 |
| Hats / flags | `auth/roleDefinitions.ts`, `auth/permissionDefinitions.ts` |
| Links multi-empresa | `services/userCompanyLinksService.ts` |
| Edge IA | `supabase/functions/ai-proxy/index.ts`, `ai-byok-credential/index.ts` |

---

*Fim do relatório IA-A.5.1. Não iniciar IA-A.5.2 sem autorização.*