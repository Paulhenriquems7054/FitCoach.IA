# FASE IA-A.5.3 — Implementação do AI Gateway e Gemini BYOK

**Data:** 2025-12-14  
**Referência:** [`FASE_IA_A5_2_ESPECIFICACAO_ARQUITETURA_PROVEDORES_IA.md`](./FASE_IA_A5_2_ESPECIFICACAO_ARQUITETURA_PROVEDORES_IA.md)

---

## 1. Resumo executivo

Foi implementada a **fundação** do AI Gateway no frontend (`services/ai/`): contratos tipados, registry com único provider operacional **`gemini_byok`**, `GeminiBYOKProvider` delegando **integralmente** a `invokeAiWithPolicy`, e `completeAI` como entrada central.

**Fluxo piloto migrado:** `getAICoachTip` (`services/geminiService.ts`) — demais chamadores continuam no caminho direto BYOK.

**Não realizado (conforme escopo):** Ollama operacional, migração massiva, SQL/Edge/deploy, commit/push.

---

## 2. Arquitetura implementada

```text
getAICoachTip (piloto)
    → completeAI (AIGateway)
        → validateAICompletionRequest
        → resolveAIProvider('gemini_byok')
        → GeminiBYOKProvider.complete
            → resolveAIContext (valida scope / instrução mínima)
            → invokeAiWithPolicy (inalterado)
                → ai-proxy (inalterado)
```

---

## 3. Diagrama do fluxo de solicitação

```mermaid
sequenceDiagram
  participant UI as HomePage getAICoachTip
  participant GW as completeAI
  participant VAL as validateAICompletionRequest
  participant REG as AIProviderRegistry
  participant P as GeminiBYOKProvider
  participant CTX as resolveAIContext
  participant POL as invokeAiWithPolicy
  participant EDGE as ai-proxy

  UI->>GW: AICompletionRequest
  GW->>VAL: validar
  GW->>REG: resolve gemini_byok
  REG->>P: complete
  P->>CTX: validateAIContextScope
  P->>POL: AiTextRequest mapeado
  POL->>EDGE: invokeAiProxy
  EDGE-->>POL: AiTextResponse
  POL-->>P: texto
  P-->>GW: AICompletionResponse
  GW-->>UI: text
```

---

## 4. Arquivos criados

| Arquivo |
|---------|
| `services/ai/types.ts` |
| `services/ai/errors.ts` |
| `services/ai/AIProvider.ts` |
| `services/ai/validateAICompletionRequest.ts` |
| `services/ai/AIGateway.ts` |
| `services/ai/AIProviderRegistry.ts` |
| `services/ai/providers/GeminiBYOKProvider.ts` |
| `services/ai/context/validateAIContextScope.ts` |
| `services/ai/context/AIContextBuilder.ts` |
| `services/ai/index.ts` |
| `services/ai/__tests__/aiGateway.test.ts` |
| `services/ai/__tests__/validateAICompletionRequest.test.ts` |
| `docs/audits/FASE_IA_A5_3_PRE_IMPLEMENTACAO_ANALISE.md` |
| `docs/audits/FASE_IA_A5_3_IMPLEMENTACAO_AI_GATEWAY.md` (este) |

---

## 5. Arquivos modificados

| Arquivo | Alteração |
|---------|-----------|
| `services/geminiService.ts` | `getAICoachTip` usa `completeAI` (piloto) |

**Não modificados:** `invokeAiWithPolicy`, Edges, `localAIService`, `iaController`, `ChatbotPopup`, cotas.

---

## 6. Contratos implementados

- `AIProviderId`: `gemini_byok` | `ollama` | `platform_cloud` (somente primeiro operacional).
- `AIContextScope`: `student_personal` | `student_academy` | `student_personal_trainer` (+ `companyId` validado).
- `AICompletionRequest` / `AICompletionResponse` / `AIGenerationOptions`.
- `AIProvider` interface.
- `AIProviderError` + códigos (`AI_INVALID_REQUEST`, `AI_PROVIDER_NOT_FOUND`, etc.).

Sem campos de API key nos contratos públicos.

---

## 7. Registry

- Bootstrap registra apenas `geminiBYOKProvider` habilitado.
- `resolveAIProvider` → erro `AI_PROVIDER_NOT_FOUND` ou `AI_PROVIDER_NOT_ENABLED`.
- `validateAICompletionRequest.assertOperationalProviderId` rejeita `ollama` e `platform_cloud` nesta fase.
- **Sem fallback** entre providers.

---

## 8. GeminiBYOKProvider

- Única chamada externa de inferência: `invokeAiWithPolicy` (`services/ai/providers/GeminiBYOKProvider.ts`).
- Mapeia `generation.*` → campos `AiTextRequest`.
- Anexa `scopeInstruction` ao `systemInstruction` (metadado textual, sem dados de terceiros).
- Erros `StudentAiPolicyError` e `ByokError` **propagados** sem tradução que os enfraqueça.

---

## 9. AIGateway (`completeAI`)

- Valida request → resolve provider → `provider.complete`.
- Não acessa Supabase nem credenciais.
- Não implementa cotas nem fallback.

---

## 10. Estratégia de contexto

- `validateAIContextScope`: confirma `companyId` com `get_user_company_links` + `userHasCompanyAccess` (`validateAIContextScope.ts`).
- `student_personal`: sem validação de tenant.
- **activeHat não é usado como autorização** — apenas links RPC.
- **Pendência:** distinguir papel “academia” vs “personal” além do rótulo `kind` quando ambos usam `student_license` no mesmo `companyId` (improvável); escopos exigem **um** `companyId` por mensagem.
- Sem tools nem leitura de histórico de treinos nesta fase.

---

## 11. Segurança e autorização

| Controle | Status |
|----------|--------|
| BYOK via política existente | Preservado |
| companyId arbitrário | Rejeitado (`AI_CONTEXT_UNAUTHORIZED`) |
| Provider não habilitado | Rejeitado |
| Fallback silencioso | Ausente |
| Credenciais no frontend | Ausente nos novos módulos |
| Ollama no browser | Não registrado como operacional |

---

## 12. Testes executados e resultados

| Comando | Resultado |
|---------|-----------|
| `npm test -- services/ai/__tests__/aiGateway.test.ts services/__tests__/studentAiPolicy.test.ts` | **23 passed** |
| `npm test -- --testPathPattern=services/ai` (completo) | `validateAICompletionRequest` + `aiGateway` **PASS** |
| `npm run build` | **SUCCESS** |
| `npx tsc --noEmit` | **Falhas pré-existentes** no repo (ex.: `App.tsx`, `chatbot/services/geminiService.ts` imports) — **nenhuma** atribuída aos novos arquivos `services/ai/*` |

Cobertura dos testes novos: request inválida, ollama bloqueado, delegação BYOK, registry, contexto companyId fake vs válido, propagação de erros policy/BYOK.

---

## 13. Comparação com comportamento anterior (piloto)

| Aspecto | Antes | Depois (piloto) |
|---------|-------|------------------|
| Policy | `invokeAiWithPolicy` | Igual (via provider) |
| Payload Gemini | `feature`, `model`, `prompt` | Igual + `systemInstruction` com linha de escopo |
| `expectedUserId` | Passado | Passado |
| Fallback provider | N/A | N/A |
| Erros | Policy/BYOK | Propagados iguais |

Demais features continuam chamando `invokeAiWithPolicy` diretamente — comportamento **idêntico** ao anterior.

---

## 14. Problemas encontrados

1. Teste de contexto precisou `mockReset` entre describes (contagem de chamadas).
2. `git` indisponível no PATH do shell do operador — lista de arquivos montada manualmente.
3. Typecheck global do projeto continua vermelho (dívida antiga).

---

## 15. Pendências

- Migrar `ChatbotPopup`, `assistantService`, demais métodos `geminiService` para `completeAI`.
- Edge `ai-ollama-proxy` + `OllamaProvider` (IA-A.5.5+).
- Escopo `staff` e enriquecimento de contexto com tools autorizados.
- Smoke E2E BYOK no Hosted pós-gateway piloto.
- Diferenciação produto academia vs personal no link (se necessário RPC futura).

---

## 16. Critérios de aceitação

| Critério | Evidência |
|----------|-----------|
| Contratos tipados | `services/ai/types.ts` |
| Registry funcional | `AIProviderRegistry.ts` + testes |
| GeminiBYOKProvider delega | `GeminiBYOKProvider.ts` L33–50 |
| AIGateway encaminha | `AIGateway.ts` + testes |
| Política BYOK não duplicada | Sem nova RPC; só `invokeAiWithPolicy` |
| Sem fallback silencioso | `validateAICompletionRequest` + testes |
| Sem acesso modelo→Supabase | Gateway/provider sem `getSupabaseClient` |
| Contexto não amplia permissões | `validateAIContextScope` + teste fake companyId |
| Regressão BYOK | `studentAiPolicy.test.ts` **PASS** |
| Build | `npm run build` OK |
| Typecheck | Projeto com erros legados; build Vite OK |
| Sem alteração remota | Nenhuma operação Hosted |
| Sem commit/push | Não executado |

---

## 17. Próxima fase recomendada

**IA-A.5.4** — Expandir `AIContextBuilder` (dados autorizados por escopo) e migrar um segundo fluxo (ex.: `invokeAssistantGateway`) para `completeAI`, ainda **sem** Ollama operacional.

**Aguardar autorização explícita antes de IA-A.5.4 ou integração Ollama.**