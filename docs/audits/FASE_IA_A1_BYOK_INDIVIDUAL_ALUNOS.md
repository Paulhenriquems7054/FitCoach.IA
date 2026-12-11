# FASE IA-A.1 — BYOK individual do aluno (implementação local)

**Data:** 2025-12-06  
**Base:** `FASE_AUDITORIA_LOGICA_USO_IA_FITCOACH.md`  
**Escopo:** Repositório local apenas.

---

## Declarações obrigatórias

- Nenhuma cobrança comercial da academia foi implementada.
- Nenhuma cobrança comercial do personal foi implementada.
- Nenhuma cota compartilhada foi utilizada nas rotas migradas.
- Nenhuma RPC foi alterada.
- Nenhuma migration foi criada ou aplicada.
- Nenhuma alteração no Supabase Hosted foi realizada.
- Nenhuma Edge Function foi modificada.
- Nenhum deploy, commit ou push foi realizado.
- Nenhuma chamada paga ao Gemini foi executada nos testes (apenas mocks).

---

## 1. Arquitetura anterior (resumo)

- Múltiplos caminhos: `invokeAiProxy` direto, `novoAiAccessService` + `academy_consume_usage`, `aiAccessService` + trial, `usageLimitService` (voz B2C).
- `AiAccessGate` liberava não-alunos; desenvolvedor com bypass.
- Coach layout (`assistantService`) sem consumo/gate unificado.

## 2. Arquitetura implementada

**Ponto único:** `services/invokeAiWithPolicy.ts`

Fluxo:

`JWT Supabase → perfil aluno (Supabase) → opt-in sessão → status BYOK (RPC/Edge) → invokeAiProxy → ai-proxy → Gemini`

Módulos auxiliares:

| Arquivo | Função |
|---------|--------|
| `studentAiProfile.ts` | Elegibilidade somente `student` |
| `studentAiOptInSession.ts` | Opt-in explícito por sessão (não permanente) |
| `studentAiPolicyErrors.ts` | Fail-closed + mensagens |
| `studentAiTechnicalMetrics.ts` | Contagem em memória (sem RPC) |
| `StudentAiPolicyPrompt.tsx` / `AiAccessGate.tsx` | UI bloqueio/CTA |
| `AiCredentialsPage.tsx` | Adesão + BYOK + textos legais |

**Não utiliza:** `consumptionCompanyContext`, `consumirUsoAposChamada`, `academy_consume_usage`, `billingTrackerService` nas rotas migradas.

## 3. Etapa A — Contrato BYOK existente (evidências)

| # | Pergunta | Resposta (repo) |
|---|----------|-----------------|
| 1 | Cadastro da chave | `AiCredentialsPage` → `validateAndSaveByokCredential` → Edge `ai-byok-credential` action `upsert` |
| 2 | Armazenamento | Servidor (Edge + Postgres criptografado via `_shared/byok_credentials`); **não** no cliente após salvar |
| 3 | Recuperação | Edge `ai-proxy` → `getActiveCredential(supabase, user.id)` com JWT |
| 4 | Associação | `auth.uid()` na Edge; corpo não aceita `userId` arbitrário (`ai-proxy/index.ts`) |
| 5 | Individual vs compartilhada | BYOK por usuário autenticado; sem chave academia no proxy |
| 6 | Proxy usa chave do usuário? | Sim — JWT + `getActiveCredential` |
| 7 | Usar chave de outro? | Cliente não envia chave na chamada Gemini; troca de sessão auth define credencial — **isolamento final depende de RLS/Edge no Hosted** |
| 8 | Chave no navegador? | Só transientemente no input ao salvar; não persiste em localStorage (legado purgado) |
| 9 | Exposição bundle/logs | `vite.config` zera `VITE_GEMINI_API_KEY`; logs usam `redactGeminiSecrets` no gateway |
| 10 | Revogação | `revokeByokCredential` → Edge `revoke` |
| 11 | Chave inválida | `BYOK_INVALID_KEY` / proxy 403 `BYOK_NOT_CONFIGURED` |
| 12 | Teste sem consumo | `validateByokCredentialOnly` (validate action); política exige BYOK configurado antes de `invokeAiWithPolicy` |

## 4. Fluxo BYOK individual

```mermaid
sequenceDiagram
  participant Aluno
  participant UI as AiCredentialsPage
  participant Policy as invokeAiWithPolicy
  participant GW as aiGatewayService
  participant Edge as ai-proxy
  participant Google as Gemini API

  Aluno->>UI: Opt-in sessão + cadastra chave
  UI->>Edge: ai-byok-credential upsert
  Aluno->>Policy: invokeAiWithPolicy (chat/tip/etc.)
  Policy->>Policy: auth + aluno + opt-in + BYOK status
  Policy->>GW: invokeAiProxy
  GW->>Edge: JWT + prompt
  Edge->>Edge: getActiveCredential(uid)
  Edge->>Google: REST Gemini
  Google-->>Aluno: resposta
```

## 5. Propriedade da chave

- Credencial resolvida **somente** por `user.id` do JWT na Edge (inspecionado, não alterado).
- Cliente não passa API key em `invokeAiProxy`.
- `expectedUserId` opcional impede componente usar identidade divergente da sessão.

## 6. Adesão individual

- **Sem coluna Hosted** nesta fase.
- Opt-in: `sessionStorage` chave `fitcoach.student_ai_opt_in.session.v1:{userId}` — válido **apenas na sessão do navegador**; requer confirmação explícita na UI.
- **Dependência futura:** persistir `student_ai_opt_in` no Postgres com RLS + prova de consentimento.

Autoridade fail-closed: perfil via `authService.getCurrentUserProfile()` + `auth.getUser()`; **não** IndexedDB.

## 7. Pontos de entrada migrados

| Consumidor | Status |
|------------|--------|
| `chatbot/services/geminiService.ts` (chat, visão, maps, grounded, TTS) | `invokeAiWithPolicy` |
| `services/assistantService.ts` | `invokeAiWithPolicy` |
| `services/geminiService.ts` (tip, análise, moderação*) | `invokeAiWithPolicy` |
| `components/layout/Layout.tsx` (coach) | Elegibilidade via política |
| `AiAccessGate` / `LiveConversation` | Política aluno; removido trial comercial voz |
| Voz Live | Mantido **bloqueado** (501 / mensagem BYOK) após checagem de política |

\* `moderateContent` exige `User` — sem call site em pages no grep prévio.

**Bloqueados para não-alunos:** coach flutuante, chat gates, página Minha IA (mensagem informativa).

**Legado não removido (inativo nas rotas migradas):** `novoAiAccessService`, `aiAccessService`, `AiTrialCounter` (ainda no bundle para paywall legado global).

## 8. Perfis autorizados e bloqueados

| Perfil | IA via FitCoach |
|--------|-----------------|
| Aluno + opt-in + BYOK | Permitido |
| Aluno sem opt-in/BYOK | Bloqueado (treinos OK) |
| Admin academia, personal, professor, recepcionista | Bloqueado |
| Developer / Super Admin sem perfil aluno | Bloqueado (sem bypass) |

## 9. Custos e consumo

- Cobrança comercial Google: conta do aluno titular da chave BYOK.
- FitCoach **não debita** RPC academia/B2C nos fluxos migrados.
- Métricas: `studentAiTechnicalMetrics` (memória, dev/teste).
- Removidos das rotas migradas: `consumirUsoAposChamada`, `trackBillingOperation`, `trackAiUsage` no chatbot.

## 10. Testes executados

```
npx jest services/__tests__/studentAiPolicy.test.ts
  services/__tests__/aiGatewayService.test.ts
  services/__tests__/usageConsumptionSecurity.test.ts
  services/__tests__/aiProxyRateLimits.test.ts
→ 4 suites, 17 testes, todos passando
npm run build → sucesso
```

Cobertura principal: autenticação, não-aluno, opt-in, BYOK ausente, sucesso sem RPC, mismatch de userId, gateway não chamado após falha.

## 11. Arquivos criados

- `services/invokeAiWithPolicy.ts`
- `services/studentAiPolicyErrors.ts`
- `services/studentAiOptInSession.ts`
- `services/studentAiProfile.ts`
- `services/studentAiTechnicalMetrics.ts`
- `components/StudentAiPolicyPrompt.tsx`
- `services/__tests__/studentAiPolicy.test.ts`
- `docs/audits/FASE_IA_A1_BYOK_INDIVIDUAL_ALUNOS.md`

## 12. Arquivos modificados (principais)

- `services/geminiService.ts`, `services/assistantService.ts`, `chatbot/services/geminiService.ts`
- `services/aiGatewayService.ts` (comentário uso interno)
- `components/AiAccessGate.tsx`, `components/layout/Layout.tsx`, `components/LiveConversation.tsx`
- `pages/AiCredentialsPage.tsx`

## 13. Riscos e limitações

1. **Opt-in só na sessão** — recarregar o browser exige nova confirmação até Hosted persistir.
2. **Validação Hosted** — BYOK, `get_ai_credential_status`, CORS `ai-proxy` não verificados nesta fase.
3. **Código legado** — `novoAiAccessService` / paywalls antigos ainda no repositório; não devem ser reintroduzidos em novos call sites.
4. **`StudentAiPlansPage`** — marketing B2C antigo; não enforcement da política IA-A.1.
5. **Isolamento de credencial** — depende da implementação Edge/RLS já existente (Fase 047).

## 14. Dependências Hosted (próximas, fora IA-A.1)

- Coluna ou tabela `student_ai_opt_in` com RLS.
- RPC `set_student_ai_opt_in` / leitura no snapshot de autorização (049/051).
- Opcional: desativar grants legados de consumo academia para IA se não forem mais usados.
- Validar em staging: aluno A não aciona credencial de aluno B.

## 15. Próximas fases recomendadas

| Fase | Conteúdo |
|------|----------|
| IA-A.2 | Persistência Hosted do opt-in + auditoria RLS credenciais |
| IA-A.3 | Remover/aposentar `aiAccessService`, `novoAiAccessService` em UI |
| IA-A.4 | Live/TTS com relay seguro (047.2-B) sob mesma política |
| IA-A.5 | Testes e2e staging com Edge real (sem custo em CI — mock ou sandbox Google) |

---

**Status:** CONCLUÍDA LOCALMENTE (critérios 1–11 do escopo IA-A.1). **Não** declarada pronta para produção sem validação Hosted.