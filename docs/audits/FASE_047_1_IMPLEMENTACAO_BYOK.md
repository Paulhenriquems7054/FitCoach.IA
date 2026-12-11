# FASE 047.1 — Implementação BYOK (relatório)

**Data:** 2026-12-04  
**Escopo:** Repositório local + migrations/Edge **locais** — sem apply Hosted, deploy, commit ou push.

---

## A. Arquitetura implementada

```mermaid
sequenceDiagram
  participant U as Usuário (browser)
  participant F as aiGatewayService / byokCredentialService
  participant E as Edge ai-proxy / ai-byok-credential
  participant DB as user_ai_credentials
  participant G as Gemini API

  U->>F: invoke (JWT Supabase automático)
  F->>E: functions.invoke
  E->>E: requireAuthenticatedUser (JWT)
  E->>DB: service_role + decrypt
  E->>G: x-goog-api-key (servidor)
  G-->>E: resposta
  E-->>F: somente text/metadata
  F-->>U: resultado (sem chave)
```

- **Armazenamento:** AES-256-GCM (`supabase/functions/_shared/byok_crypto.ts`), segredo `AI_CREDENTIALS_ENCRYPTION_KEY` (base64, 32 bytes) só no painel Edge.
- **Identidade:** `requireAuthenticatedUser` — não usa `userId` do body.
- **Live Audio:** bloqueado no cliente com código `BYOK_LIVE_PENDING`; ver § D.

---

## B. Arquivos

| Ação | Caminho | Justificativa |
|------|---------|---------------|
| Criado | `supabase/migrations/030_user_ai_credentials_byok.sql` | Tabela + RPC status |
| Criado | `supabase/functions/_shared/byok_crypto.ts` | Criptografia |
| Criado | `supabase/functions/_shared/byok_credentials.ts` | CRUD service_role |
| Criado | `supabase/functions/_shared/gemini_rest.ts` | REST Gemini |
| Criado | `supabase/functions/ai-byok-credential/index.ts` | Cadastro/revogação |
| Criado | `supabase/functions/ai-proxy/index.ts` | Proxy IA |
| Criado | `services/byokCredentialService.ts` | Cliente BYOK |
| Criado | `services/aiGatewayService.ts` | Camada única IA |
| Criado | `services/byokErrors.ts` | Erros tipados |
| Criado | `utils/byokRedact.ts` | Redação logs |
| Criado | `pages/AiCredentialsPage.tsx` | UI configuração |
| Criado | `services/__tests__/byokRedact.test.ts` | Testes segurança |
| Criado | `services/__tests__/byokErrors.test.ts` | Testes erros |
| Modificado | `services/geminiService.ts` | Só `ai-proxy` |
| Modificado | `chatbot/services/geminiService.ts` | Texto/visão/maps/grounded via gateway; Live bloqueado |
| Modificado | `constants/apiConfig.ts` | Remove hardcoded key |
| Modificado | `pages/SettingsPage.tsx` | Link BYOK; purge legado |
| Modificado | `App.tsx` | Rotas `/configuracoes/ia`, `/minha-ia` |
| Modificado | `vite.config.ts`, `env.example`, `vite-env.d.ts` | Sem chave no bundle |
| Modificado | `services/gymApiKeyService.ts` | `getGymApiKey` descontinuado |
| Modificado | `services/iaController.ts` | Disponibilidade via BYOK |
| Modificado | `pages/AdminDashboardPage.tsx` | Remove exibição env key |

**Concluído em 047.2-A:** `services/assistantService.ts` migrado para `aiGatewayService` (ver `FASE_047_2_A_CONCLUSAO_CENTRALIZACAO_BYOK.md`).

---

## C. Banco de dados

- **Migration:** `030_user_ai_credentials_byok.sql` (após 029).
- **RLS:** tabela sem acesso `authenticated`; status via `get_ai_credential_status()`.
- **Hosted:** aplicar 030 + deploy Edge + secrets **somente com autorização**.

**Validação READ-ONLY sugerida (Hosted):**
```sql
SELECT to_regclass('public.user_ai_credentials') IS NOT NULL;
SELECT proname FROM pg_proc WHERE proname = 'get_ai_credential_status';
```

---

## D. Recursos de IA

| Recurso | Status |
|---------|--------|
| Chat texto (chatbot) | Migrado (`ai-proxy`) |
| Grounded / maps (simplificado) | Migrado v1 sem tools completos |
| Visão (análise imagem) | Migrado |
| Coach tip / análise progresso / moderação | Migrado |
| Wellness / relatório | Offline (sem mudança) |
| Gemini Live Audio | **Pendente** — `BYOK_LIVE_PENDING` |
| TTS áudio base64 | **Pendente** v1 |
| Vídeo / edição imagem | Bloqueado BYOK v1 |
| Backend Railway `/ai/*` | **Não alterado** (fora do repo) — evitar uso duplo |

**Live — solução proposta:** Edge WebSocket relay ou token efêmero Google quando documentado; não expor chave permanente no browser.

---

## E. Segurança

- Bundle: `VITE_GEMINI_API_KEY` define vazio em `vite.config.ts`.
- `DEFAULT_FREE_API_KEY` removido (string vazia + purge localStorage).
- Testes: redação e erros BYOK.
- **Risco remanescente:** `assistantService` com SDK direto se fallback com `API_KEY` legado — mitigar na 047.2.

---

## F. Compatibilidade

- Modo SEM IA: inalterado (treinos, vínculos, assinaturas).
- Gates comerciais (`novoAiAccessService`, etc.): preservados nas chamadas existentes.
- Academia não herda chave de alunos.

---

## G. Validação (executar localmente)

```bash
npm test -- services/__tests__/byokRedact.test.ts services/__tests__/byokErrors.test.ts
npm run build
```

Typecheck global pode manter dívida pré-existente.

---

## H. Pendências humanas

1. Aplicar migration **030** em staging/Hosted.
2. `supabase functions deploy ai-byok-credential ai-proxy` + secrets criptografia.
3. Rotacionar/revogar chave Gemini antiga exposta no bundle.
4. Decisão comercial planos “IA embutida”.
5. Implementar Live Audio seguro (047.2).
6. Migrar `assistantService` totalmente para `aiGatewayService`.
7. Deprecar UI admin `updateGymApiKey` quando produto confirmar.

---

**Veredito 047.1:** Implementação **parcial aceitável** para texto/visão com BYOK Edge; critérios de aceite **10–12** dependem de deploy Hosted + conclusão Live/assistant.