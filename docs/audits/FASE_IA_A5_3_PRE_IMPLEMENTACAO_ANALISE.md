# FASE IA-A.5.3 — Análise pré-implementação (Etapa 1)

**Data:** 2025-12-14

## Chamadores de `invokeAiWithPolicy`

| Área | Arquivo |
|------|---------|
| App Gemini | `services/geminiService.ts` |
| Chatbot | `chatbot/services/geminiService.ts` |
| Assistant | `services/assistantService.ts` (`invokeAssistantGateway`, grounded, maps, etc.) |
| UI elegibilidade | `components/layout/Layout.tsx`, `components/AiAccessGate.tsx`, `components/LiveConversation.tsx` |
| Testes | `services/__tests__/studentAiPolicy.test.ts` |

## Fluxo BYOK

1. Cliente: `invokeAiWithPolicy` → `assertStudentAiPolicyOrThrow` → `assertStudentAiIndividualAccessRpc` → `invokeAiProxy`.
2. Edge: `ai-proxy` → `requireAuthenticatedUser` + `assertStudentAiIndividualAccess` + decrypt BYOK + Gemini REST.

## Ponto de introdução do gateway

- **Piloto:** `getAICoachTip` em `services/geminiService.ts` (feature isolada, já com `expectedUserId`).
- Demais chamadores permanecem em `invokeAiWithPolicy` até fases posteriores.

## Incompatibilidades spec × código

- Spec prevê `staff` em `AIContextScope` — **adiado** (escopo não suportado retorna `AI_CONTEXT_UNSUPPORTED` se estendido sem implementação).
- Diferenciação academia vs personal no mesmo `companyId` não existe no modelo de links — **um companyId por solicitação**, validado via `userHasCompanyAccess`.