# IA BYOK — Ativação guiada do Coach Virtual — Auditoria READ-ONLY (Prompt 1)

| Campo | Valor |
|-------|--------|
| **Data** | 2026-12-18 |
| **Fase** | Prompt 1 — somente leitura e planejamento |
| **Repositório** | FitCoach.IA (local) |
| **Escopo comercial alinhado** | Academia contrata plataforma; IA Coach **opcional**; BYOK aluno; **sem** cobrança institucional de tokens nesta etapa |

**Declaração:** Nenhum arquivo de código, migration, Edge ou Hosted foi alterado **para produzir este relatório**. Alterações locais preexistentes no working tree (ex.: `Layout.tsx`, `TrainingCoachAssistant.tsx`, `studentAiProfile.ts`) são citadas como **estado observado**, não como entrega desta fase.

---

## A. Arquitetura atual identificada

### A.1 Visão em camadas

```mermaid
flowchart TB
  subgraph UI
    TCA[TrainingCoachAssistant]
    ACP[AiCredentialsPage /minha-ia]
    AAG[AiAccessGate]
    CBP[ChatbotPopup]
    TIP[getAICoachTip / Home]
  end
  subgraph ClientServices
    AS[assistantService]
    IIWP[invokeAiWithPolicy]
    BCS[byokCredentialService]
    SCS[studentAiConsentService]
    RCS[resolveCoachContextService]
  end
  subgraph Gateway
    CAI[completeAI / AIGateway]
    GBP[GeminiBYOKProvider]
    ACB[AIContextBuilder]
  end
  subgraph Edge
    APROXY[ai-proxy]
    ACRED[ai-byok-credential]
  end
  subgraph Postgres
    UAC[user_ai_credentials]
    CONSENT[student_ai_individual_consent]
    RPC050[assert_student_ai_individual_access]
    RPC054[resolve_coach_context]
  end
  subgraph External
    GEMINI[Google Gemini API]
  end
  TCA --> AS --> IIWP --> APROXY
  CBP --> chatbot/geminiService --> IIWP
  ACP --> BCS --> ACRED
  ACP --> SCS --> CONSENT
  TIP --> CAI --> GBP --> ACB --> RCS --> RPC054
  GBP --> IIWP
  IIWP --> RPC050
  ACRED --> UAC
  APROXY --> RPC050
  APROXY --> UAC
  APROXY --> GEMINI
```

### A.2 Dois eixos de IA (não unificados)

| Eixo | Autoridade / custo | Caminho principal | Usa BYOK aluno? | Usa RPC 054? |
|------|-------------------|-------------------|---------------|--------------|
| **IA individual aluno (IA-A.1 / 050)** | Opt-in + chave própria; proxy Edge | `invokeAiWithPolicy` → `ai-proxy` | **Sim** | **Não** no coach layout atual |
| **IA institucional academia (legado / novo)** | Cotas `companies` / `novoAiAccessService` | Vários fluxos antigos; **não** migrados para o coach flutuante | Não (modelo diferente) | N/A nesta etapa |
| **Piloto Gateway (IA-A.5.3)** | BYOK + política | `completeAI` → `GeminiBYOKProvider` | **Sim** (via mesmo `invokeAiWithPolicy`) | **Sim** (`resolveAIContextAuthorized`) |

**Conclusão:** A ativação guiada BYOK deve **reutilizar o eixo individual** (`invokeAiWithPolicy` + Edge). Não criar segundo gateway. A **unificação 054 + chat layout** permanece fase **IA-A.5.8** (fora do Prompt 2 se mantiver escopo estrito de “ativação”).

### A.3 Fluxo nominal BYOK (estado alvo já parcialmente implementado)

1. Aluno elegível abre **Minha IA** (`#/minha-ia` / `#/configuracoes/ia`).
2. **Consentimento** persistente: RPC `set_student_ai_individual_consent` / `get_student_ai_individual_consent_status`.
3. Cadastro da chave: browser → Edge `ai-byok-credential` (`upsert`) → criptografia → `user_ai_credentials`.
4. Uso: browser → Edge `ai-proxy` com JWT → `assert_student_ai_individual_access(require_byok)` → descriptografa chave → `gemini_rest` → Google.
5. Chave **não** fica armazenada no cliente após salvar (apenas trânsito HTTPS no POST de cadastro).

---

## B. Arquivos e serviços envolvidos

### B.1 Credenciais e política

| Artefato | Papel |
|----------|--------|
| `services/byokCredentialService.ts` | `fetchByokCredentialStatus`, `validateAndSaveByokCredential`, `validateByokCredentialOnly`, `revokeByokCredential` |
| `services/studentAiConsentService.ts` | Opt-in/out RPC; revogação BYOK; `disableStudentAiIndividualFully` |
| `services/studentAiProfile.ts` | Elegibilidade cliente (espelho parcial do gate SQL 050/051) |
| `services/invokeAiWithPolicy.ts` | **Ponto único** autorizado para chamadas Gemini no app TS |
| `services/studentAiPolicyErrors.ts` / `services/byokErrors.ts` | Códigos e mensagens |
| `services/studentAiConsentConstants.ts` | Versão dos termos (`fitcoach-ia-individual-byok-v1`) |
| `utils/byokRedact.ts` | Redação `AIza…` em logs |
| `constants/apiConfig.ts` | Legado; `purgeLegacyApiKeysFromLocalStorage` |

### B.2 Gateway e providers

| Artefato | Papel |
|----------|--------|
| `services/ai/AIGateway.ts` | `completeAI` |
| `services/ai/providers/GeminiBYOKProvider.ts` | Adapter → `resolveAIContextAuthorized` + `invokeAiWithPolicy` |
| `services/ai/AIProviderRegistry.ts` | Registro `gemini_byok` |
| `services/ai/context/AIContextBuilder.ts` | RPC `resolve_coach_context` |
| `services/coach/resolveCoachContextService.ts` | Cliente RPC 054 |
| `services/aiGatewayService.ts` | `invokeAiProxy` → Edge `ai-proxy` |

### B.3 UI Coach e configuração

| Artefato | Papel |
|----------|--------|
| `pages/AiCredentialsPage.tsx` | Tela principal BYOK + consentimento |
| `components/AiAccessGate.tsx` | Gate genérico (chat/voice/plan) |
| `components/StudentAiPolicyPrompt.tsx` | CTA “Configurar Minha IA” |
| `components/layout/Layout.tsx` | FAB `TrainingCoachAssistant` + `getStudentAiEligibility` |
| `components/chatbot/TrainingCoachAssistant.tsx` | Chat texto/voz (via `assistantService`) |
| `components/ChatAssistant.tsx` | Wrapper `ChatbotPopup` |
| `chatbot/components/ChatbotPopup.tsx` | Chat alternativo com `AiAccessGate` |
| `services/assistantService.ts` | `sendAssistantMessage` → `invokeAiWithPolicy` |
| `chatbot/services/geminiService.ts` | Texto via proxy; live audio **501** BYOK |
| `services/geminiService.ts` | `getAICoachTip` → `completeAI` / Gateway |

### B.4 Backend (repo — deploy separado)

| Artefato | Papel |
|----------|--------|
| `supabase/functions/ai-byok-credential/index.ts` | upsert / revoke / status / validate |
| `supabase/functions/ai-proxy/index.ts` | Chamadas Gemini com credencial do JWT |
| `supabase/functions/_shared/byok_credentials.ts` | CRUD cifrado `user_ai_credentials` |
| `supabase/functions/_shared/byok_crypto.ts` | AES-256-GCM (`AI_CREDENTIALS_ENCRYPTION_KEY`) |
| `supabase/functions/_shared/student_ai_gate.ts` | Wrappers RPC 050 |
| `supabase/functions/_shared/gemini_rest.ts` | HTTP para `generativelanguage.googleapis.com` |
| `supabase/migrations/030_user_ai_credentials_byok.sql` | Tabela + `get_ai_credential_status` |
| `supabase/migrations/050_student_ai_individual_consent.sql` | Consent + `assert_student_ai_individual_access` |
| `supabase/migrations/051_ia_a26_byok_rate_profile_gate_fix.sql` | Gate perfil + rate BYOK |
| `supabase/migrations/054_resolve_coach_context.sql` | Contexto multi-vínculo (Gateway, não coach layout) |

### B.5 Documentação legada útil

- `docs/audits/FASE_047_AUDITORIA_ARQUITETURA_BYOK_IA.md`
- `docs/audits/FASE_IA_A1_BYOK_INDIVIDUAL_ALUNOS.md`
- `docs/audits/FASE_IA_A5_2_ESPECIFICACAO_ARQUITETURA_PROVEDORES_IA.md`
- `docs/adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md`

### B.6 Testes de referência

- `services/__tests__/studentAiPolicy.test.ts`
- `services/__tests__/studentAiA26Regression.test.ts`
- `services/__tests__/byokRedact.test.ts`
- `services/ai/__tests__/aiGateway.test.ts`
- `services/coach/__tests__/resolveCoachContext*.test.ts`

---

## C. Fluxo atual da chave (cadastro → Gemini)

| Etapa | Onde | Detalhe |
|-------|------|---------|
| C1 | `AiCredentialsPage` | Input `type="password"`; valor em **state React** apenas até submit |
| C2 | `validateAndSaveByokCredential` | `functions.invoke('ai-byok-credential', { action: 'upsert', apiKey })` |
| C3 | Edge `ai-byok-credential` | `assertStudentAiIndividualAccess(requireByok: false)`; rate `byok_upsert`; validação **estrutural** (`validateGeminiApiKeyStructural`) |
| C4 | `upsertUserCredential` | AES-GCM → `user_ai_credentials` (`key_ciphertext`, `key_iv`, `credential_hint`) |
| C5 | Status | RPC `get_ai_credential_status` (hint, model, timestamps — **sem** segredo) |
| C6 | Uso | `invokeAiWithPolicy` → `ai-proxy` → `assertStudentAiIndividualAccess(requireByok: true)` → `getActiveCredential` → `geminiGenerateContent` |

**Trânsito:** A chave passa **uma vez** no body HTTPS do POST para a Edge no cadastro; **não** é persistida em `localStorage` após migração 047 (legado removido em `purgeLegacyApiKeysFromLocalStorage`).

**VITE_GEMINI_API_KEY:** Marcada deprecated em `vite-env.d.ts`; `resolveActiveApiKey` retorna `undefined`. Não é o caminho BYOK aprovado.

---

## D. Diagnóstico de segurança

### D.1 Respostas às 12 perguntas obrigatórias

| # | Pergunta | Achado |
|---|----------|--------|
| 1 | Onde cadastra | `AiCredentialsPage` + Edge `upsert` |
| 2 | Onde armazena | Postgres `user_ai_credentials` (BYTEA cifrado); **não** IndexedDB para BYOK ativo |
| 3 | Mecanismo | Servidor cifrado; cliente só hint |
| 4 | Estado React / global | Sim **durante digitação**; limpo após save bem-sucedido (`setApiKeyInput('')`) |
| 5 | Browser → Google direto? | **Não** no fluxo proxy (`ai-proxy` chama Google). Chat texto não usa SDK no browser (047.2-A) |
| 6 | Backend / Edge? | **Sim** — caminho oficial |
| 7 | Logs / erros | `redactGeminiSecrets` em `aiGatewayService`; Edge `sanitizeErrorMessage`. Risco residual se novo código logar `body` bruto |
| 8 | Outro usuário acessa chave? | Cliente não lê ciphertext; isolamento = **RLS (sem GRANT authenticated em `user_ai_credentials`) + service_role na Edge + JWT**. Titular só vê hint via RPC |
| 9 | Isolamento tenant org | Credencial **por `user_id`**, não por `company_id`. Academia não recebe chave via API atual |
| 10 | Substituir / remover | Upsert substitui; `revoke` / `disableStudentAiIndividualFully` / `revokeByokCredentialOnly` |
| 11 | Teste real de conexão? | **Parcial:** `action: validate` e `upsert` fazem só validação **estrutural** — **não** chamam Gemini. Teste real só ao usar `ai-proxy` (ex.: primeira mensagem no chat) |
| 12 | Gateway + contexto aluno | `GeminiBYOKProvider` usa 054; **`assistantService` / coach layout não** chama 054 hoje |

### D.2 Classificação do armazenamento

| Camada | Proteção | Nota |
|--------|-----------|------|
| Repouso (Postgres) | Criptografia AES-GCM + segredo Edge | Forte **se** `AI_CREDENTIALS_ENCRYPTION_KEY` bem gerida no painel Supabase |
| Trânsito (cadastro) | TLS | Chave exposta ao processo Edge/memória transitória — aceitável para BYOK server-side |
| Cliente pós-save | Sem segredo | Correto |
| Memória browser na digitação | Acessível ao usuário e extensões | Inerente; minimizar tempo e evitar log |

**Não** confundir: ofuscar hint `••••1234` ≠ proteger chave; o desenho correto é **nunca devolver plaintext ao cliente após save** (atendido).

---

## E. Riscos encontrados (criticidade)

| ID | Criticidade | Risco | Mitigação proposta (Prompt 2+) |
|----|-------------|-------|--------------------------------|
| R1 | **Média** | “Testar conexão” do briefing **não existe** como chamada Gemini real; aluno pode achar que validou sem uso real | Botão “Testar” via `invokeAiProxy` com `feature: 'byok_health_check'` e prompt mínimo; ou estender Edge `validate` com ping Gemini (custo/latência; rate limit) |
| R2 | **Média** | Coach layout **não** usa RPC 054; contexto multi-tenant não entra no prompt do `TrainingCoachAssistant` | Fora escopo BYOK guiado; manter no roadmap 5.8 ou documentar limitação explícita na UI |
| R3 | **Média** | Divergência cliente vs SQL gate: `isEligibleStudentForIndividualAi` ampliado no working tree pode divergir de `_student_ai_individual_profile_gate` (exige `tenant_role`/`gym_role` student) | Alinhar perfil pós-join code; ou ajustar gate SQL em migration futura **com staging** |
| R4 | **Baixa** | Legado `studentAiOptInSession.ts` coexiste com consent RPC 050 — risco de confusão | Confirmar morto; remover em refactor autorizado |
| R5 | **Baixa** | `databaseService` ainda migra chaves antigas `nutria.api.*` do localStorage — purge na página IA ajuda mas não apaga todo IndexedDB legado | Manter purge; não reintroduzir leitura |
| R6 | **Informativa** | Gemini Live / voz: `BYOK_LIVE_PENDING` (501) | Tutorial deve declarar limitação de voz |
| R7 | **Informativa** | `novoAiAccessService` (cota academia) paralelo ao BYOK | Não misturar na UI de ativação guiada; evitar prometer “IA inclusa academia” neste fluxo |
| R8 | **Alta** (se Hosted desatualizado) | Migrations 030/050/051 ou Edges não deployadas → opt-in/BYOK falha | Checklist Hosted (runbook IA-A.6); **não** aplicar nesta fase sem autorização |

Nenhuma vulnerabilidade **crítica** identificada no desenho **server-side BYOK** do repositório, desde que Hosted corresponda ao código e secrets estejam configurados.

---

## F. Diferenças B2B, B2C e profissionais

| Perfil | Treinos sem BYOK | Vê FAB / Coach UI | Opt-in + BYOK | Gate SQL 050 | RPC 054 (Gateway) |
|--------|------------------|-------------------|---------------|--------------|-------------------|
| **Aluno B2C** (`role: user`, sem staff) | Sim | Sim (regra UX ampliada no tree local) | Sim, se gate passar | Exige perfil “student” no SQL | `student_self` / B2C |
| **Aluno academia** (licença / `tenant_role` student) | Sim | Sim | Mesmo fluxo BYOK | Mesmo | `student_company` / legado via 054 |
| **Staff academia** (admin, trainer, recepção) | Sim | **Não** (bloqueado `studentAiProfile`) | **Não** | `STUDENT_PROFILE_REQUIRED` | `staff_company` só no Gateway, não no FAB atual |
| **Admin academia / personal** | Sim | Não | Não | Bloqueado | N/A |
| **Platform dev/super-admin** | Sim | Bloqueado no perfil | Não | Bloqueado | N/A |

**Alinhamento com regras de negócio do briefing:** Academia contrata plataforma; aluno **pode** treinar sem IA; ativação **voluntária**; custo Gemini na conta Google do aluno — **coerente** com `AiCredentialsPage` e `invokeAiWithPolicy`.

**Não** implementar nesta linha: debitar tokens na academia (`novoAiAccessService` / `academy_consume_usage` no coach BYOK).

---

## G. Proposta de arquitetura (ativação guiada)

### G.1 Princípios

1. **Um** pipeline Gemini: `invokeAiWithPolicy` → `ai-proxy` (sem SDK no browser).
2. **Um** armazenamento: Edge + `user_ai_credentials` (não duplicar).
3. Consentimento: manter RPC 050 (`student_ai_individual_consent`).
4. Teste de conexão: **preferir** proxy autenticado pós-save (reutiliza gates reais), não `fetch` direto do browser ao Google.
5. Não acoplar ativação BYOK a `resolve_coach_context` até decisão de produto 5.8; opcionalmente link “contexto validado” só no piloto Gateway.

### G.2 Componentes sugeridos (Prompt 2)

| Componente | Responsabilidade |
|------------|------------------|
| `CoachByokActivationWizard` (ou evolução de `AiCredentialsPage`) | Wizard 3 etapas do briefing |
| `coachByokActivationService.ts` (fino) | Orquestra consent + save + test proxy + mensagens amigáveis |
| Reuso | `byokCredentialService`, `studentAiConsentService`, `invokeAiWithPolicy` |

### G.3 Teste de conexão (recomendado)

```text
invokeAiWithPolicy({
  feature: 'byok_connection_test',
  operation: 'text',
  model: <default_model>,
  prompt: 'Responda apenas: OK',
})
```

Mapear erros para UX: `BYOK_NOT_CONFIGURED`, `BYOK_INVALID_KEY` / 403 Google, `AI_RATE_LIMIT`, 503, rede.

**Alternativa:** estender Edge `validate` com chamada Gemini real (duplicar lógica de `gemini_rest`).

---

## H. Proposta de interface e experiência

### H.1 Onde colocar

| Opção | Prós | Contras |
|-------|------|---------|
| **A — Evoluir `AiCredentialsPage`** (`#/minha-ia`) | Já tem consentimento, save, textos legais | Rota pouco descoberta |
| **B — Wizard modal** a partir do FAB (`TrainingCoachAssistant` policy modal) | Alta conversão pós-clique no coach | Duplicar se não compartilhar core |
| **C — Híbrido (recomendado)** | FAB → modal resumo + link “Ativar em 3 passos” → mesma página wizard / query `?wizard=1` | Um pouco mais navegação |

Título do briefing: **“Ativar meu Coach Virtual”** — pode ser `h1` da página ou do wizard, mantendo “Minha IA (opcional)” como subtítulo legal.

### H.2 Conteúdo por etapa (mapeamento ao existente)

| Etapa briefing | Já existe? | Gap |
|----------------|------------|-----|
| 1 — Obter chave (link AI Studio) | Parcial em `AiCredentialsPage` | Passos numerados, screenshots futuras (Prompt 4) |
| 2 — Configurar chave | Sim (`input password`, model select) | Toggle “mostrar chave”; cancelar explícito |
| 3 — Testar conexão | **Não** | Implementar (R1) |
| Pós-ativação — abrir coach | Parcial (`Layout` + FAB) | CTA “Ir para o Coach” quando `hasAiAccess` |
| Desativar | Sim (`handleRevoke`, `handleDisableAiOnly`) | Reforçar que treinos permanecem |

### H.3 Rotas

- `#/minha-ia` e `#/configuracoes/ia` → `AiCredentialsPage` (`routeConfig.ts`).
- FAB global em `Layout.tsx`.

---

## I. Arquivos a criar ou modificar (Prompt 2 — estimativa)

### Criar (sugestão)

| Arquivo | Motivo |
|---------|--------|
| `components/coach/CoachByokActivationWizard.tsx` | UI 3 etapas |
| `services/coachByokActivationService.ts` | Orquestração + mapa de erros UX |
| `services/__tests__/coachByokActivationService.test.ts` | Mocks Edge/proxy |
| `docs/audits/IA_BYOK_ATIVACAO_GUIADA_IMPLEMENTACAO.md` | Entrega Prompt 2 (opcional) |

### Modificar (sugestão)

| Arquivo | Mudança |
|---------|---------|
| `pages/AiCredentialsPage.tsx` | Incorporar wizard ou redirecionar |
| `components/StudentAiPolicyPrompt.tsx` | CTA “Ativar meu Coach Virtual” |
| `components/chatbot/TrainingCoachAssistant.tsx` | Link para wizard (já tem modal policy) |
| `services/byokCredentialService.ts` | Opcional: `testByokConnectionViaProxy()` |
| `services/studentAiPolicyErrors.ts` | Mensagens amigáveis para teste |

**Não modificar nesta fase (Prompt 1):** conforme restrições.

### Explicitamente fora de escopo Prompt 2

- Migrations novas / alterar 050–054
- `novoAiAccessService` / cobrança academia
- Unificar `assistantService` com `completeAI` + 054 (5.8)
- Gemini Live / relay WebSocket

---

## J. Plano de testes (Prompt 2 e 3)

### J.1 Unitários

- Mapa de erros do wizard (códigos → strings aluno).
- `coachByokActivationService` com mocks `supabase.functions.invoke` e `invokeAiWithPolicy`.
- Regressão: `studentAiPolicy.test.ts`, `byokRedact.test.ts`.

### J.2 Integração (local / staging)

- Fluxo completo: opt-in → save → test proxy → FAB abre chat.
- Chave inválida estrutural → mensagem clara.
- Sessão expirada → “Faça login”.
- Revoke → `get_ai_credential_status.configured === false`; chat bloqueado; treinos acessíveis.

### J.3 Isolamento (Prompt 3)

- Usuário A não vê hint/chave de B (só RPC própria).
- Professor / admin sem EXECUTE destrutivo em credencial alheia (verificar RLS Hosted).

### J.4 Regressão

- `npm test -- services/__tests__/studentAi*` 
- `npm test -- services/ai/__tests__/aiGateway.test.ts`
- `npm run build` (se alteração estrutural UI)

---

## K. Pendências — decisão humana

| ID | Tema | Opções |
|----|------|--------|
| K1 | Teste de conexão | Estrutural apenas vs ping Gemini real via proxy |
| K2 | Localização UX | Só `/minha-ia` vs wizard no FAB |
| K3 | Aluno academia sem BYOK | Manter só BYOK vs futura IA inclusa academia (outro projeto) |
| K4 | Sincronização perfil pós-join | Refresh forçado `UserContext` após `redeem_company_join_code` |
| K5 | Conteúdo jurídico | Aprovar texto final além de `STUDENT_AI_INDIVIDUAL_TERMS_VERSION` |
| K6 | Hosted | Confirmar deploy 030/050/051 + Edges + secret criptografia |
| K7 | Escopo 5.8 | Se ativação guiada deve exigir 054 homologado antes de abrir chat institucional |
| K8 | Voz | Comunicar Live indisponível no tutorial (R6) |

---

## L. Recomendação — possibilidade de implementação

**Recomendação: IMPLEMENTÁVEL** no repositório local, **reutilizando** a arquitetura BYOK existente (Edge + Postgres cifrado + `invokeAiWithPolicy`), **sem** segundo gateway e **sem** cobrança institucional.

**Condições:**

1. Prompt 2 deve ser **incremental** (wizard + teste proxy + UX), não reescrever BYOK.
2. Comunicar claramente que **validação atual ao salvar é estrutural** até implementar R1.
3. Não prometer paridade “como antes” com chave no `.env` / VITE.
4. Confirmar Hosted alinhado (K6) antes de homologação com alunos reais.
5. Manter treinos desacoplados (já refletido em `handleDisableAiOnly` e gates).

**Próximo passo:** revisão humana deste relatório → autorização explícita para **Prompt 2** (implementação local).

---

## Anexo — Checklist de conformidade com o briefing (Prompt 1)

| Regra briefing | Status auditoria |
|----------------|------------------|
| Academia contrata plataforma; aluno treina sem IA | **Atendido** (sem gate BYOK em treinos IndexedDB) |
| Ativação voluntária | **Atendido** (consent RPC) |
| BYOK aluno | **Atendido** (arquitetura 030/047) |
| Sem custo automático academia/FitCoach | **Atendido** no desenho BYOK atual |
| Sem cobrança institucional tokens nesta etapa | **Atendido** (não propor `novoAiAccess` no wizard) |
| Tutorial / vídeo / FAQ | **Planejar** Prompt 4 |
| Não duplicar Gateway | **Atendido** |
| Não contornar 054 onde Gateway exige | **Atendido** no provider; coach layout **exceção documentada** (R2) |

---

**FIM — Prompt 1 READ-ONLY — aguardando revisão humana antes do Prompt 2.**