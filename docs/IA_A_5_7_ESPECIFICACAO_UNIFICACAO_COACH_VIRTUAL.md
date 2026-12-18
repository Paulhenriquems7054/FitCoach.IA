# IA-A.5.7 — Especificação técnica definitiva: unificação do Coach Virtual

| Campo | Valor |
|-------|--------|
| **Modo** | Documental / planejamento (sem implementação) |
| **Base** | Auditoria READ-ONLY IA-A.5.6.2 |
| **ADR** | [`docs/adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md`](adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md) |
| **Data** | 2026-12-17 |
| **Revisão** | **IA-A.5.7.3** (fechamento documental pós auditoria 5.7.2; base **5.7.1** C1–C5) |

---

## Resumo

Esta especificação define como unificar **TrainingCoachAssistant**, eventual manutenção de **ChatbotPopup**, e o piloto **getAICoachTip** no **AI Gateway**, com contexto multi-academia via RPC **`resolve_coach_context` (054)**.

**Bloqueio explícito:** implementação (IA-A.5.8+) permanece **proibida** até evidência formal de **054 aplicada e validada** no Supabase Hosted compartilhado.

---

## ETAPA 1 — Revalidação do estado atual (repositório)

Inspeção em 2026-12-17. Caminhos confirmados (correções em relação a nomes genéricos da auditoria):

| Caminho auditado | Existe no repo? |
|------------------|-----------------|
| `services/coach/resolveCoachContextService.ts` | Sim (não `services/resolveCoachContextService.ts` na raiz) |
| `context/ActiveCompanyContext.tsx` | Sim |
| `docs/adr/` | Criado nesta fase (não existia antes) |

### Divergências em relação à IA-A.5.6.2

| Item | 5.6.2 | 5.7 (revalidação) | Evidência |
|------|-------|-------------------|-----------|
| MASTER 059 no Hosted | Não discutido | Apply 055–059 **reportado** pelo responsável; evidência parcial em [`docs/audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md`](audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md) (§4/§6 SQL) | Chat **não** integra gate 059 (só previsto **5.11**) |
| 054 no Hosted | Não aplicada (doc) | **Sem evidência de apply** nesta sessão | `MIGRATIONS_BILLING_ORDER.md` entrada 47 inalterada |
| `ChatAssistant` no Layout | Wrapper órfão | **Confirmado:** só `TrainingCoachAssistant` no `Layout.tsx`; `ChatAssistant` não importado em `App.tsx` principal | `grep` |

Demais achados da 5.6.2 **confirmados**.

### Tabela — componente → destino

| Componente | Responsabilidade atual | Dependências | Problema | Destino proposto |
|------------|------------------------|--------------|----------|------------------|
| `AIGateway.completeAI` | Valida request; delega provider | `validateAICompletionRequest`, registry | Só 1 caller produção | **Entrada única** online pós-fachada |
| `GeminiBYOKProvider` | Contexto RPC + BYOK | `AIContextBuilder`, `invokeAiWithPolicy` | Correto mas subutilizado | **Provider único** online |
| `resolveCoachContextService` | Cliente RPC 054 | Supabase `rpc` | Falha se RPC ausente | Inalterado; chamado só via provider |
| `invokeAiWithPolicy` | Elegibilidade aluno BYOK + proxy | `assert_student_ai_*`, `ai-proxy` | Não cobre staff; não debita academia | Mantido; extensão staff **P1 pendente** |
| `assistantService` | Chat texto/voz TTS; RAM histórico | `iaController`, `invokeAiWithPolicy` | Bypass Gateway; histórico global | **Fachada unificada** → `completeAI` |
| `chatbot/services/geminiService` | Chat rico, live audio | `invokeAiWithPolicy` | Duplicata; sem 054 | Delegar à fachada ou deprecar (5.9) |
| `services/geminiService` | Tips, moderação, análise | `completeAI` / `invokeAiWithPolicy` | `getAICoachTip` scope fixo `student_personal` | Ajustar scope/hints quando academia ativa (5.8+) |
| `iaController` | Ollama antes de BYOK no assistant | `localAIService` | Ollama implícito no fluxo online | **Somente** com opt-in UI explícito |
| `TrainingCoachAssistant` | UI coach principal | `assistantService`, `useSubscription` | Sem `ActiveCompanyContext`; sem 054 | Consumir fachada + seletor contexto |
| `ChatbotPopup` | UI app paralela | `usageLimitService`, chatbot gemini | Duplicata + cotas legado | Unificar ou congelar (5.9) |
| `Layout.tsx` | Gate `hasAiAccess` BYOK aluno | `getStudentAiEligibility` | Staff sem coach | Alinhar com matriz de contexto |
| `AiAccessGate` | Bloqueio aluno BYOK | `invokeAiWithPolicy` | Não cobre institucional | Complementar com erros de contexto RPC |
| `ActiveCompanyContext` | `activeCompanyId` UI | `get_user_company_links` | **Hint apenas** — comentário no código | Fonte de **hint** para `companyIdHint` |
| `novoAiAccessService` | Cotas academia/demo | `academiaLimitsService` | Não no Gateway | Débito pós-sucesso na fachada (**5.11**); fachada **não** chama RPCs de autorização |
| `usageLimitService` | Texto/voz legado popup | Supabase/users | Paralelo a novoAi | Migrar ou mapear (P3) |
| `subscriptionValidationMiddleware` / RPC 059 | Gate operacional academia | `check_company_operational_access` | Fora do IA hoje | **`GeminiBYOKProvider` (5.11)** — não na fachada |
| `databaseService.chatMessages` | IndexedDB mensagens | — | Sem tenant; não usado pelo chat | Não autorizar; evoluir em 5.10 |
| `054_resolve_coach_context.sql` | RPC Postgres | 023, 040, legado opcional | Não aplicada Hosted (doc) | **Pré-requisito bloqueante** |
| Edge `ai-proxy` | Gemini BYOK | Secrets projeto | — | Inalterado |

---

## ETAPA 2 — Arquitetura definitiva

### Diagrama — online (alvo)

```mermaid
flowchart TB
  subgraph ui [Interface]
    TCA[TrainingCoachAssistant]
    CBP[ChatbotPopup opcional]
  end
  subgraph facade [Fachada]
    AS[assistantService]
  end
  subgraph gw [AI Gateway / Provider]
    CAI[completeAI]
    VAL[validateAICompletionRequest]
    REG[AIProviderRegistry]
    GBP[GeminiBYOKProvider]
    RCC[RPC 054 resolve_coach_context]
    OPS[RPC 059 operacional - fase 5.11]
    IAP[invokeAiWithPolicy]
    PROXY[ai-proxy Edge]
  end
  TCA --> AS
  CBP --> AS
  AS --> CAI
  CAI --> VAL --> REG --> GBP
  GBP --> RCC
  GBP -.->|somente 5.11| OPS
  GBP --> IAP --> PROXY
```

**Fluxo de referência (online BYOK):**

```text
UI → assistantService → completeAI → GeminiBYOKProvider
  → RPC 054 (contexto institucional / B2C comprovado)
  → [gate operacional 059 — apenas IA-A.5.11, se companyId resolvido]
  → invokeAiWithPolicy → ai-proxy
```

Até **IA-A.5.10** inclusive, **não** há integração do gate **059** no chat; **IA-A.5.8** não deve anunciar proteção operacional MASTER.

### Diagrama — Ollama (separado)

```mermaid
flowchart LR
  UI[UI opt-in IA local]
  IAC[iaController]
  LOC[localAIService]
  OLL[Ollama]
  UI --> IAC --> LOC --> OLL
```

**Regra:** respostas Ollama **não** incluem `scopeInstruction` derivado de 054; UI deve rotular como “IA local”.

### Responsabilidades por camada

#### Interface

- Renderizar conversa; estados loading/erro/limites.
- Quando RPC retornar `AMBIGUOUS_COMPANY` (via erro mapeado): **seletor de academia** (lista de vínculos já obtida por `getUserCompanyLinks` / `ActiveCompanyContext` — apenas UX).
- Toggle explícito **IA online (BYOK)** vs **IA local (Ollama)** quando disponível.
- Não enviar `companyId` como prova de autorização — apenas como **hint** opcional.

#### `assistantService` (fachada — implementação futura)

- API estável em **IA-A.5.8 (texto-only):** `sendCoachMessage`, `resetCoachConversation`.
- **Voz, TTS, visão e demais modalidades** permanecem **fora** do corte **5.8**; até fase própria, mantêm o comportamento atual. Quando entrarem no escopo, **devem** usar a mesma cadeia `completeAI` → `GeminiBYOKProvider` → **054** → ( **059** somente **5.11** ) → `invokeAiWithPolicy` — **proibido** contornar Gateway/autorização por `invokeAiWithPolicy` direto, SDK Gemini na fachada ou outro atalho.
- Montar `AICompletionRequest` (feature, prompt, scope, conversationId, generation).
- Carregar/anexar histórico do **`conversationId` ativo** dentro do **`contextKey`** (§4).
- Chamar **`completeAI` apenas** para online BYOK.
- **Proibido na fachada:** qualquer `supabase.rpc` (`resolve_coach_context`, `check_company_operational_access`, ou outro gate que dependa de `companyId` ainda não validado pelo Gateway); SDK Gemini; decisão de tenant no cliente; duplicar a cadeia 054/059 fora do provider.

#### `completeAI`

- Validar provider operacional (`gemini_byok` único nesta fase).
- Sem fallback entre providers.

#### `GeminiBYOKProvider`

- `coachContextHintsFromScope(request.scope)` → `resolveAIContextAuthorized` (única chamada à RPC **054** nesta cadeia).
- **IA-A.5.11:** se contexto resolvido trouxer `companyId`, opcionalmente `checkCompanyOperationalAccess(companyId)` **nesta camada** (fail-closed) — **não** antes da 054, **não** na fachada.
- Montar `scopeInstruction` e delegar transporte a `invokeAiWithPolicy`.

#### `resolveCoachContext` / RPC 054

- Autoridade de vínculo; mapear erros para `CoachContextError` (já implementado).

#### `invokeAiWithPolicy`

- Preservar consentimento e elegibilidade aluno BYOK.
- **Pendência P1:** staff institucional pode exigir política adicional antes ou depois da 054.

#### Consumo (conceitual — 5.11)

- Ver §7.

#### Histórico

- Ver §4 (`contextKey` / `conversationId`).

---

## ETAPA 3 — Contrato de contexto e autorização

Tipos existentes: `CoachContextHints`, `ResolvedCoachContext`, `AIContextScope` (`services/coach/resolvedCoachContextTypes.ts`, `services/ai/types.ts`).

### Mapeamento UI → hints → RPC

| Modo UI | `AIContextScope` (request) | `CoachContextHints` | RPC intent |
|---------|---------------------------|---------------------|------------|
| Treino pessoal (sem academia) | `{ kind: 'student_personal' }` | `student_self` (sem hint) | `student_self` |
| Aluno na academia ativa | `{ kind: 'student_academy', companyId }` | `student_company` + hint UUID | `student_company` |
| Staff na academia ativa | **PROPOSTA:** `{ kind: 'student_academy', companyId }` ou novo scope staff | `staff_company` + hint | `staff_company` |
| Personal tenant | `{ kind: 'student_personal_trainer', companyId }` | `personal_client` | **Negado** hoje (`PERSONAL_CLIENT_LINK_NOT_PROVEN`) |

`coachContextHintsFromScope` já mapeia `student_personal_trainer` → `personal_client` (054 nega).

### A. Aluno B2C

- Intent: `student_self` → fallback RPC `context_kind: student_b2c`.
- Elegibilidade: `isEligibleStudentForIndividualAi` + `assertStudentAiIndividualAccessRpc` (via `invokeAiWithPolicy`).
- `companyId`: null no contexto resolvido.
- Histórico: chave sem `companyId`.

### B. Aluno de academia

- Intent: `student_company`; hint = `activeCompanyId` **somente se** `isAuthorizedStudentAt(companyId)`.
- RPC valida licença em `company_licenses`.
- Histórico: chave com `contextKind=student_company` + `companyId`.

### C. Professor / staff

- Intent: `staff_company`; papéis em 054: `owner|admin|instructor|personal_trainer`.
- **Não** usar somente `assertStudentAiPolicyOrThrow` — staff pode falhar `STUDENT_AI_NOT_STUDENT`.
- **Pendente P1:** política BYOK/consentimento staff antes de 5.12.
- `permitted_actions` pode incluir `coach.view_company_students_meta` para owner/admin (054).

### D. Múltiplas academias

- Se RPC `student_self` e N licenças > 1: código `AMBIGUOUS_COMPANY` (054).
- UI: forçar seleção; nova chamada com hint.
- `activeCompanyId` é **indicação inicial**; se usuário trocar academia na UI, **reset de histórico** + novo hint + nova resolução.

### E. Personal trainer

- `personal_client` / `PERSONAL_CLIENT_LINK_NOT_PROVEN` até modelo de vínculo formal no banco.
- Não inferir tenant por `tenantRole` no cliente.

### F. Sem vínculo

- Institucional: negar (`NO_ACTIVE_STUDENT_LICENSE`, etc.).
- B2C: permitir apenas se elegível e RPC resolver `student_b2c`.

### Campos do contexto resolvido (comprovados)

Do tipo `ResolvedCoachContext`: `userId`, `contextKind`, `companyId`, `linkSource`, `membershipRole`, `seatRole`, `linkStatus`, `legacyAcademySubscriptionId`, `permittedActions`.

**PROPOSTA (não no tipo hoje):** `resolvedAt`, `intentUsed` para telemetria — marcar na implementação se necessário.

### Pseudocontrato da fachada (implementação futura)

```typescript
// PROPOSTA — não implementar em 5.7
type CoachContextKey = {
  userId: string;
  contextKind: CoachContextKind | 'local_ollama';
  companyId: string | null;
};
// contextKey = serialização estável dos três campos (isolamento lógico)

type SendCoachMessageInput = {
  message: string;
  mode: 'online_byok' | 'local_ollama';
  scopeRequest: AIContextScope;
  contextKey: CoachContextKey;
  conversationId: string; // UUID de UMA conversa; várias por contextKey
  generation?: { model?: string; useProModel?: boolean };
};
```

---

## ETAPA 4 — Histórico e isolamento

### Identidades (sem ambiguidade)

| Identificador | Definição |
|---------------|-----------|
| **`userId`** | Titular da sessão (`auth.uid()` / perfil consistente). |
| **`contextKey`** | Isolamento lógico: combinação **`userId` + `contextKind` + `companyId|null`**. Separa B2C, academia A, academia B, etc. **Não** identifica uma thread de chat única. |
| **`conversationId`** | UUID de **uma** conversa (thread). **Múltiplas** `conversationId` podem coexistir no mesmo `contextKey` (ex.: “nova conversa” na mesma academia). |

Serialização sugerida do `contextKey`:

```text
contextKey = `${userId}:${contextKind}:${companyId ?? 'personal'}`
```

Metadados por conversa: `createdAt`, `updatedAt`, `conversationId`.

### Escopos de contexto obrigatórios (isolamento)

1. Coach B2C pessoal (`student_b2c`)  
2. Coach academia A — aluno (`student_company` + companyId A)  
3. Coach academia B — aluno  
4. Staff — **somente após IA-A.5.12** (não escopo 5.8)  
5. Personal — somente se política futura autorizar  

### Requisitos

| Evento | Comportamento |
|--------|---------------|
| Troca de **`contextKey`** (ex.: `activeCompanyId`) | Não carregar histórico de outro `contextKey`; conversa ativa pode resetar ou manter lista por contexto na UI |
| Troca de **`userId`** / logout | Limpar mapas em memória; impedir reuso de histórico |
| Nova conversa no mesmo `contextKey` | Novo `conversationId`; histórico anterior permanece no mapa sob outro id |

### Estratégia incremental

| Fase | Escopo histórico |
|------|------------------|
| **5.8** | **Obrigatório:** memória `Map<contextKey, Map<conversationId, Turn[]>>` (ou equivalente); eliminar `conversationHistory` global; isolamento por usuário e contexto. **Sem** persistência IndexedDB obrigatória. |
| **5.10** | Persistência (IndexedDB com `contextKey` + `conversationId`), recuperação, migração do legado `chatMessages`, testes ampliados (T27, etc.). |
| Futura | Supabase — **PROPOSTA**; RLS por `user_id`; sem autorização só pelo cliente |

IndexedDB **não** é fonte de autorização em nenhuma fase.

---

## ETAPA 5 — Limites e acesso operacional

### Três eixos (separados)

**Estado até IA-A.5.10:** eixos 1–2 na cadeia Gateway; eixo **3 (059) ausente** no chat.

```mermaid
sequenceDiagram
  participant UI
  participant Facade as assistantService
  participant GW as completeAI
  participant Prov as GeminiBYOKProvider
  participant C054 as RPC 054
  participant C059 as RPC 059 fase 5.11
  participant IAP as invokeAiWithPolicy
  participant Bill as consumo fase 5.11

  UI->>Facade: sendMessage
  Facade->>GW: completeAI apenas
  GW->>Prov: provider
  Prov->>C054: resolve_coach_context
  Note over Prov,C059: 059 somente a partir de IA-A.5.11
  Prov->>C059: se companyId resolvido
  Prov->>IAP: BYOK + policy aluno
  IAP-->>Prov: resposta proxy
  Prov-->>Facade: AICompletionResponse
  Note over Facade,Bill: débito institucional 5.11 na fachada pós-sucesso
  Facade->>Bill: consumir se 5.11
```

| Eixo | Onde executa | Fase |
|------|----------------|------|
| **1. Elegibilidade IA (BYOK aluno)** | `invokeAiWithPolicy` (dentro do provider) | 5.8+ |
| **2. Contexto institucional / B2C** | RPC **054** via `resolveAIContextAuthorized` — **uma vez** por mensagem | 5.8+ |
| **3. Operacional academia** | RPC **059** `check_company_operational_access` no **provider**, só se `companyId` já validado pela 054 | **5.11 apenas** |

A fachada **não** invoca 054 nem 059.

**Regras:**

- Indisponibilidade RPC (054/059): **negar** mensagem; não fail-open.
- Débito institucional: **após** resposta bem-sucedida do proxy (recomendado); alinhar P2 com produto.
- Não duplicar regras MASTER no frontend.
- Não alterar migrations 055–059 nesta linha.

**Individual vs institucional:**

- B2C BYOK: permanece política individual atual; **sem** `academy_consume_usage`.
- Aluno academia: `novoAiAccessService` + `consumptionCompanyContext` (companyId validado).

---

## ETAPA 6 — Migration 054 como pré-requisito

### O que disponibiliza

- Função `public.resolve_coach_context(p_intent TEXT, p_company_id_hint UUID) RETURNS JSONB`.
- Intents: `student_self`, `student_company`, `staff_company`; negações explícitas.

### Dependências de schema

| Objeto | Migration / origem |
|--------|-------------------|
| `company_licenses` | 023 |
| `company_memberships` | 040 |
| `student_academy_links`, `academy_subscriptions` | 012b–015 legado |
| `auth.uid()` | Supabase Auth |

### Grants (arquivo local)

- `REVOKE ALL` PUBLIC, anon  
- `GRANT EXECUTE` TO **authenticated** (sem service_role no arquivo 054)

### Intents a homologar pós-apply

`student_self` (0/1/N licenças, legado, B2C), `student_company` (hint válido/inválido), `staff_company`, `personal_client` (negado).

### Erros que bloqueiam chat institucional

`NOT_AUTHENTICATED`, `AMBIGUOUS_COMPANY`, `LICENSE_NOT_FOUND`, `NO_ACTIVE_STUDENT_LICENSE`, `MEMBERSHIP_NOT_FOUND`, `STAFF_ROLE_NOT_ALLOWED`, `LEGACY_SUBSCRIPTION_INACTIVE`, `PERSONAL_CLIENT_LINK_NOT_PROVEN`, etc.

### Níveis de evidência de homologação da 054 (bloqueante)

A existência da função (**H1**) **não** basta para homologação nem para desbloquear **IA-A.5.8**. **Ausência de evidência de segurança (H2) ou de permissões (H3) não pode ser tratada como aprovação**, mesmo com H5 ou H1 satisfeitos.

Registrar evidência por nível (significado **idêntico** ao runbook **§18**):

| Nível | O que comprova | Runbook | Suficiente sozinho? |
|-------|----------------|---------|---------------------|
| **H1** | Existência e assinatura (`text, uuid` → `jsonb`) | §5.A POST-054-A | **Não** |
| **H2** | Propriedades de segurança (`SECURITY DEFINER`, `search_path` fixo, postura owner §5.E) | §5.C–E | **Não** |
| **H3** | Permissões EXECUTE (`authenticated` conforme F2; sem `anon`/`PUBLIC` indevidos em F1/F2) | POST-054-F1/F2 | **Não** |
| **H4** | Dependências 023/040 (+ legado se aplicável) | §5.G, pré-requisitos §3 | **Não** |
| **H5** | **Comparação complementar obrigatória** — corpo implantado ≡ `054_resolve_coach_context.sql` (hash Git / commit runbook §11) | Controle de versão | **Não** — obrigatória na **auditoria técnica**; **não** substitui H2/H3; **não** compõe sozinha o desbloqueio |
| **H6** | Comportamento esperado (matriz §6; **T15/T16** obrigatórios) | §6, §9 | **Não** |
| **H7** | PostgREST com sessão **autenticada real** (JWT de usuário de teste; app ou cliente Supabase) | §18 | **Não** — distinto de `set_config` no SQL Editor como superusuário |
| **H8** | Resultado consolidado (critérios §9 + smoke §7 P9b + registro §11 preenchido) | §7, §9, §11 | Pacote final antes de autorizar **5.8** |

**Conjunto mínimo de bloqueio (IA-A.5.8):** H1 + H2 + H3 + H4 + H6 + H7 + H8 **todos satisfeitos**, com **H5** registrado no pacote da auditoria técnica.

Consulta **H1 apenas** (insuficiente):

```sql
SELECT EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context'
) AS function_exists;
```

Runbook: [`docs/audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md`](audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md) — **§18**. **P7 pendente.** **054 não homologada** no Hosted até H1–H8. **Não presumir** apply.

### Bloqueio de implementação

**IA-A.5.8 permanece bloqueada** até aprovação humana desta spec (5.7.3) + registro formal **§18** (mínimo de bloqueio acima + H5 documentado).

---

## ETAPA 7 — Plano de migração gradual

### Escopo IA-A.5.8 (primeira implementação — somente alunos elegíveis)

Inclui **apenas**:

- Aluno **B2C** elegível (`student_b2c` via 054 + política BYOK atual).
- Aluno **institucional** com `student_company` autorizado pela **054** e BYOK válido.

**Exclui explicitamente em 5.8:** staff, professores, administradores, personal trainers — mesmo que a RPC **054** exponha o intent `staff_company`; isso **não** autoriza consumo de IA. Staff fica em **P1** / **IA-A.5.12**.

**5.8 não integra gate operacional 059** (previsto somente **IA-A.5.11** — **não implementado** no chat) nem cotas institucionais completas (**5.11**).

### Escopo modal — IA-A.5.8 (texto-only)

**IA-A.5.8 contempla inicialmente somente o chat textual** do Coach Virtual (mensagens digitadas / fluxo `sendCoachMessage`).

**Fora do escopo inicial de 5.8:** voz, TTS, visão, live audio e outros mecanismos multimodais. Esses recursos **não** podem, em fases futuras, utilizar caminhos alternativos que contornem o **AI Gateway**, a RPC **054** ou a autorização BYOK; deverão passar por avaliação de produto e autorização em **fases próprias** (ex.: 5.9+).

| Fase | Escopo | Pré-requisitos | Arquivos afetados (prev.) | Riscos | Testes | Aceite | Rollback |
|------|--------|----------------|---------------------------|--------|--------|--------|----------|
| **5.7 / 5.7.1 / 5.7.2 / 5.7.3** | Spec + ADR + auditoria + fechamento | 5.6.2 | docs | — | — | Docs para aprovação humana | N/A |
| **5.8** | **Somente chat textual** → Gateway; histórico RAM por `contextKey` + `conversationId` | 054 homologada §18 (mín. H1–H4+H6+H7+H8 + H5); escopo aluno only; aprovação humana 5.7.3 | `assistantService`, `TrainingCoachAssistant`, provider mínimo | Regressão; staff implícito | T01–T05, T19; **sem** T18 (059 = 5.11) | Flag on; **sem** gate 059 | Flag off |
| **5.9** | `ChatbotPopup` | 5.8 estável | `chatbot/*`, `ChatAssistant` | Cotas divergentes | Paridade features | Popup delega ou congelado | Manter legado |
| **5.10** | Persistência histórico, recuperação, migração IDB | 5.8 | `assistantService`, IDB | Vazamento | T10–T12, T27 | Troca contexto isolada | Revert persist |
| **5.11** | Cotas + **gate 059 no provider** | Produto P2/P3 | `GeminiBYOKProvider`, `novoAiAccessService` | Bloqueio indevido | T16–T18 | 059 fail-closed | Desligar ops check |
| **5.12** | Staff coach | P1 política | provider, UI, policy ext. | Acesso indevido | T06–T07 | Staff explícito | Negar staff |
| **Futura** | Ollama como provider | Decisão P6 | `AIProviderRegistry` | Fallback indevido | — | Opt-in only | — |

**Critérios de entrada IA-A.5.8** (alinhados ao runbook **§18**):

1. Aprovação humana final desta especificação (**5.7.3**) e do ADR.
2. **P7** / apply da **054** executado somente com autorização humana (quando aplicável).
3. Pacote de evidências **H1–H8** registrado por escrito, com **conjunto mínimo de bloqueio** satisfeito: **H1, H2, H3, H4, H6, H7, H8** — e **H5** (comparação de corpo) documentado na auditoria técnica.
4. **Proibição explícita:** tratar H1 isolado, H5 isolado ou “função existe” como homologação; **falta de H2 ou H3 ≠ aprovação**.
5. **H8** consolidado (§9 + smoke §7 + §11) sem pendências fail-closed da matriz §6.

Até então, **IA-A.5.8 permanece bloqueada**.

---

## ETAPA 8 — Matriz de testes (arquitetura futura)

Legenda tipo: **U** unitário, **I** integração (mock RPC), **PG** PostgreSQL real, **E2E** UI.

| ID | Pré-condição | Ação | Resultado esperado | Camada | Tipo |
|----|--------------|------|-------------------|--------|------|
| T01 | Aluno licença A | Mensagem modo academia A | `student_company`, histórico chave A | Gateway+054 | I/PG |
| T02 | Aluno licença B | Mensagem modo B | Isolado de A | Histórico | I |
| T03 | Duas licenças, sem hint | Enviar | UI seleção / erro AMBIGUOUS | UI+054 | E2E/PG |
| T04 | B2C elegível BYOK | Mensagem pessoal | `student_b2c`, sem companyId | 054+BYOK | I/PG |
| T05 | B2C inelegível | Enviar | Policy error | invokeAiWithPolicy | U |
| T06 | Staff ativo A | Mensagem staff | `staff_company` ou bloqueio até P1 | 054 | PG |
| T07 | Staff role student | Intent staff | `STAFF_ROLE_NOT_ALLOWED` | 054 | PG |
| T08 | Personal tenant | Intent personal | Negado | 054 | PG |
| T09 | Sem vínculo | Modo institucional | Negado | 054 | PG |
| T10 | Logado A, troca para B | Trocar + enviar | Histórico B vazio | Fachada | U/E2E |
| T11 | Logout | Login outro user | RAM limpa | Fachada | U |
| T12 | Histórico chave A | Ler após modo B | Inacessível | Fachada | U |
| T13 | BYOK OK | Mensagem | Proxy 200 | Edge | I |
| T14 | BYOK ausente | Mensagem | CTA config | BYOK | U |
| T15 | Sem consentimento RPC | Mensagem | Policy deny | BYOK | U |
| T16 | Limite individual | Enviar | Erro novoAi/BYOK | 5.11 | I |
| T17 | Limite institucional | Enviar | academy deny | 5.11 | I/PG |
| T18 | Academia ops bloqueada 059 | Institucional | Negado pós-contexto | 059 | I/PG |
| T19 | RPC 054 ausente | completeAI | CoachContextError | Provider | U |
| T20 | RPC timeout | Enviar | Fail-closed | Provider | I |
| T21 | Intent não autorizado | Tamper hint | LICENSE_NOT_FOUND | 054 | PG |
| T22 | AMBIGUOUS_COMPANY | student_self | UI força escolha | UI | E2E |
| T23 | Gemini 5xx | Enviar | Erro usuário, sem débito | Proxy | I |
| T24 | Ollama down | Opt-in local | Erro local, sem BYOK | iaController | U |
| T25 | Opt-in Ollama | Enviar | Sem chamada 054 | UI | E2E |
| T26 | Forçar fallback BYOK→Ollama | — | **Não permitido** | — | U |
| T27 | Falha gravar IDB | Enviar | Chat OK; log persistência | 5.10 | I |
| T28 | Duas mensagens paralelas | Race | Uma fila por `conversationId` dentro do `contextKey` | Fachada | U |

Cenários 1–20 da 5.6.2 mapeados em T01–T22.

---

## ETAPA 9 — Referência ADR

Ver [`docs/adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md`](adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md).

---

## Critérios de aceite IA-A.5.7 (checklist)

### Documentação (fases concluídas no repositório)

- [x] **IA-A.5.7** — spec + ADR inicial  
- [x] **IA-A.5.7.1** — consistência C1–C5 (fachada vs provider; escopo aluno; H-níveis; MASTER rastreável)  
- [x] **IA-A.5.7.2** — auditoria READ-ONLY (aprovado com ressalvas menores)  
- [x] **IA-A.5.7.3** — fechamento documental (C1–C5 ressalvas; critérios §18; texto-only 5.8)  
- [x] Estado atual revalidado (5.6.2)  
- [x] Diagramas Mermaid; contratos UI → fachada → Gateway → 054  
- [x] Escopo **5.8 texto-only**; multimodal fora + sem contorno de Gateway  
- [x] Gate **059** apenas **5.11** (não apresentado como implementado no chat)  
- [x] Critérios entrada **5.8** = runbook **§18** (H1–H8; mínimo de bloqueio + H5 auditoria)  
- [x] Matriz de testes; plano incremental; ADR vinculado  
- [x] Sem código / migrations / Hosted / deploy nesta linha documental  

### Aprovação e homologação (pendentes — não marcar como concluídas)

- [ ] **Aprovação humana final** spec + ADR  
- [ ] **Homologação técnica RPC 054** no Hosted (H1–H8, runbook §18)  
- [ ] **Autorização explícita** para iniciar **IA-A.5.8**  

---

## Arquivos que **não** foram alterados nesta fase

Código, migrations, Edge Functions, secrets, Cakto/Stripe.

---

## Pendências para aprovação humana

1. **P5 / P7** — Autorizar apply 054 no Hosted.  
2. **P1** — Política IA para staff/professor.  
3. **P2** — Momento do débito de consumo.  
4. **P3** — Destino de `usageLimitService` vs `novoAiAccessService`.  
5. Aprovar spec **5.7.3** e ADR antes de **IA-A.5.8** (implementação continua bloqueada).  
6. Decidir manutenção ou depreciação de `chatbot/App.tsx`.

---

## Anexo C5 — Rastreabilidade MASTER 055–059

| Fonte no repositório | Conteúdo |
|----------------------|----------|
| [`docs/audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md`](audits/MASTER_035_POST_APPLY_HOMOLOGACAO.md) | Apply 055–059 e evidências SQL §4/§6 reportadas |
| [`docs/sql/MASTER_035_HOSTED_READ_ONLY.sql`](sql/MASTER_035_HOSTED_READ_ONLY.sql) | Consultas pós-apply |

O apply no Hosted foi **informado pelo responsável do projeto**; a homologação completa (§1–§5 SQL, smoke app) pode estar **incompleta** no arquivo. **Integração da RPC 059 ao chat de IA não existe** — prevista apenas em **IA-A.5.11**.

---

**FIM IA-A.5.7.3 — aguardar aprovação humana final. Homologação 054 pendente. Não aplicar 054 sem P7. Não iniciar IA-A.5.8.**