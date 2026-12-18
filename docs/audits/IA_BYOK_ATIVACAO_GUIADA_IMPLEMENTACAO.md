# IA BYOK — Ativação guiada do Coach Virtual — Implementação (Prompt 2)

| Campo | Valor |
|-------|--------|
| **Data** | 2026-12-18 |
| **Base** | [IA_BYOK_ATIVACAO_GUIADA_DECISOES_PROMPT_2.md](./IA_BYOK_ATIVACAO_GUIADA_DECISOES_PROMPT_2.md) |
| **Escopo** | Implementação local (código + testes); **sem** Hosted, migrations, Edge, deploy, commit, push |

---

## 1. Resumo da implementação

Foi entregue a experiência **“Ativar meu Coach Virtual”** em `#/minha-ia` / `#/configuracoes/ia`, com wizard de três etapas (obter chave → configurar + consentimento único → teste real via `invokeAiWithPolicy`). O FAB do Coach mantém a lógica de visibilidade e, sem autorização de chat, exibe orientação e um único CTA para `#/minha-ia?wizard=1`. A autorização do chat permanece **`getStudentAiEligibility()` → `hasAiAccess` → `chatAllowed`** no `Layout`, sem bypass.

---

## 2. Arquivos criados

| Arquivo | Função |
|---------|--------|
| `services/coachByokActivationService.ts` | Teste real `byok_connection_test`, classificação de erros UX |
| `services/__tests__/coachByokActivationService.test.ts` | Testes unitários do serviço |
| `components/coach/CoachByokActivationWizard.tsx` | UI wizard 3 etapas + resumo de estados |

---

## 3. Arquivos modificados

| Arquivo | Alteração |
|---------|-----------|
| `pages/AiCredentialsPage.tsx` | Integra wizard; `refreshChatEligibility()` via `getStudentAiEligibility`; deep-link scroll |
| `components/StudentAiPolicyPrompt.tsx` | CTA “Ativar meu Coach Virtual” → `#/minha-ia?wizard=1` |
| `components/chatbot/TrainingCoachAssistant.tsx` | Texto no modal: conexão ≠ autorização de chat (preservado modal/FAB existente) |

---

## 4. Alterações funcionais por arquivo

### `coachByokActivationService.ts`

- `testByokConnectionViaPolicy(model)` chama `invokeAiWithPolicy` com `feature: 'byok_connection_test'`, `operation: 'text'`, prompt mínimo, `temperature: 0`.
- Sem persistência de conversa; sem log de prompt/chave no serviço.
- `classifyConnectionTestError` / `connectionTestUserMessage` para estados amigáveis (incl. hint K4 em `STUDENT_AI_NOT_STUDENT`).

### `CoachByokActivationWizard.tsx`

- Etapas 1–3 conforme briefing; toggle mostrar/ocultar chave; consentimento no mesmo bloco da etapa 2 (sem duplicar serviço).
- Resumo com quatro estados: credencial, conexão testada (sessão UI), consentimento, **autorizado a chat** (prop separada).
- CTA de uso do Coach apenas textual quando `chatEligibilityAllowed`; não abre chat nem altera `Layout`.

### `AiCredentialsPage.tsx`

- Orquestra handlers existentes (`optIn`, `validateAndSaveByokCredential`, revoke, etc.).
- `chatEligibilityAllowed` independente do resultado do teste de conexão na UI.

### FAB / modal

- `StudentAiPolicyPrompt` navega para a mesma página do wizard.
- `Layout.tsx`, `studentAiProfile.ts`: **não alterados nesta entrega** (alterações preexistentes preservadas).

---

## 5. Preservação do working tree

**Git:** o comando `git` não está disponível no PATH do shell do agente (`CommandNotFoundException`). Não foi possível executar `git status` / `git diff` conforme checklist do Prompt 2.

**Arquivos sensíveis (pré-existentes):** leitura confirma que `Layout.tsx` (`showCoachForStudent`, `hasAiAccess`, `getStudentAiEligibility`, `chatAllowed`), `TrainingCoachAssistant.tsx` (FAB + modal policy) e `studentAiProfile.ts` (`isCoachUiVisible`) permanecem com a lógica local descrita na auditoria; esta implementação **não reverteu** esses arquivos (exceto acréscimo de um parágrafo no modal do `TrainingCoachAssistant`).

---

## 6. Fluxo de cadastro e consentimento

1. Etapa 1: orientação + link https://aistudio.google.com/apikey  
2. Etapa 2: checkbox + `optInStudentAiIndividual` (RPC 050, versão existente); depois `validateAndSaveByokCredential` (Edge `ai-byok-credential`); input limpo após save.  
3. Revogação/desativação: `optOut`, `disableStudentAiIndividualFully`, `revokeByokCredentialOnly` (inalterados).

---

## 7. Teste real de conexão

| Item | Valor |
|------|--------|
| Caminho | `invokeAiWithPolicy` → `ai-proxy` → Gemini |
| `feature` | `byok_connection_test` |
| `operation` | `text` |
| Modelo | `status.default_model` ou seleção do aluno (default `gemini-1.5-flash`) |
| Sucesso | `text` não vazio na resposta |
| Não é teste | validação estrutural do `upsert` |

---

## 8. Conexão validada × autorização do chat

| Estado | Fonte |
|--------|--------|
| Credencial cadastrada | `get_ai_credential_status` / status BYOK |
| Conexão testada | estado local do wizard após `testByokConnectionViaPolicy` |
| Consentimento | RPC consent status |
| Chat autorizado | **`getStudentAiEligibility()`** (inalterado) |

O teste bem-sucedido **não** define `chatAllowed` no `Layout`. A página exibe as quatro linhas no card Resumo de forma explícita.

---

## 9. Tratamento de erros (Etapa 3)

Mapeamento em `coachByokActivationService`: chave inválida, rate limit (app + mensagem genérica Google), indisponibilidade/rede, configuração (consent/BYOK/perfil K4), desconhecido. UI usa `Alert` com `type` + `title`.

---

## 10. Testes executados e resultados

Comando: `npm test -- --testPathPattern=coachByokActivationService|studentAiPolicy|studentAiA26|byokRedact"`

| Suíte | Resultado |
|-------|-----------|
| `coachByokActivationService.test.ts` | **PASS** |
| `studentAiPolicy.test.ts` | **PASS** |
| `studentAiA26Regression.test.ts` | **PASS** |
| `byokRedact.test.ts` | **PASS** |
| `aiGateway.test.ts` (no run completo) | **PASS** |

**Falhas preexistentes** no mesmo `npm test` (suite ampla): `promotionalRemoved.test.ts`, `components/ui/__tests__/Button.test.tsx` (flaky/ambiente) — **não introduzidas** por esta entrega.

---

## 11. Build

`npm run build` — **sucesso** (Vite, ~1m46s).

---

## 12. Pendências e limitações

- Homologação depende de Hosted com migrations 030/050/051 e Edges deployadas (fora do escopo).
- Teste de conexão consome slot de **rate limit** da aplicação (`text`).
- **K4:** divergência cliente/SQL permanece; mensagem orientativa no teste quando `STUDENT_AI_NOT_STUDENT`.
- Tutorial longo / vídeo / FAQ (Prompt 4) não incluídos.

---

## 13. Situação K4

Sem alteração de gates ou perfil. Alunos com FAB visível por `get_user_company_links` ou critério cliente ampliado podem falhar no RPC SQL até sincronização de `tenant_role`/`gym_role` — documentado na UI do teste e no resumo de autorização de chat.

---

## 14. Confirmações de escopo operacional

| Item | Alterado? |
|------|-----------|
| Hosted Supabase | **Não** |
| Migrations | **Não** |
| Edge Functions | **Não** |
| Secrets / produção | **Não** |
| RPC 054 / IA-A.5.8 | **Não** |
| Commit / push / deploy | **Não** |

---

## 15. Próximo passo

Revisão humana → **Prompt 3** (hardening) sob autorização separada.

---

**FIM — Prompt 2 implementação local.**