# Modelo A — Fase 1: fachada `checkAiBeforeSend`

**Implementação:** `services/modelA/checkAiBeforeSend.ts`  
**Testes:** `services/__tests__/checkAiBeforeSend.test.ts`

## Garantias desta fase

- Somente consulta; **sem** Gemini, **sem** Edge de geração, **sem** `academy_consume_usage`.
- `canSend === false` para qualquer fluxo **institucional**.
- `company_id` do cliente **não** é parâmetro de entrada; resolução via `resolveValidatedStudentCompanyId(null)` e links RPC.
- RPC **054 não homologada** (`MODEL_A_RPC_054_HOMOLOGATED = false`); multi-academia → `institutional_pending_context_validation`.
- Entitlement padrão: **não confirmado** até fase de catálogo/migration (`readCoachVirtualEntitlement` injetável em testes).

## Integração UI

A fachada está pronta para consumo; o Coach legado (`Layout`, `assistantService`) **não** foi alterado nesta fase.

## Critérios de aceite (Fase 1)

- [x] Fachada única `checkAiBeforeSend`
- [x] Modos `institutional` | `byok` | `local` | `none`
- [x] Institucional sem dependência de chave BYOK
- [x] BYOK não alterado (sem remoção de `invokeAiWithPolicy`)
- [x] Sem `company_id` na entrada
- [x] Fail-closed em pendências/indisponível
- [x] `MODEL_A_RPC_054_HOMOLOGATED = false`
- [x] Sem Gemini, Edge de geração ou consumo
- [x] 21 testes unitários (`services/__tests__/checkAiBeforeSend.test.ts`)
- [x] `npm run build` OK (local)
- [ ] Commit/push/Hosted — **fora do escopo**