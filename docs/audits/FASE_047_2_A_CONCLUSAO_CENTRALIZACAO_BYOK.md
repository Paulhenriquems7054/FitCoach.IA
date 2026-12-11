# FASE 047.2-A — Conclusão da centralização Gemini e auditoria de segurança BYOK

**Data:** 2026-12-04  
**Escopo:** Repositório local — sem apply Hosted, deploy, commit ou push.  
**Veredito:** **Centralização no frontend principal concluída** (sem `@google/genai` em `*.ts`/`*.tsx` da app Vite). **BYOK para produção: não concluído** — faltam migration 030 + Edge no ambiente, testes de isolamento integrados e migração de subsistemas legados.

---

## 1. Inventário de chamadas Gemini

### 1.1 Antes (após 047.1, início 047.2-A)

| Local | Mecanismo | Chave |
|-------|-----------|--------|
| `services/geminiService.ts` | `invokeAiProxy` + `Type` do SDK | BYOK Edge |
| `chatbot/services/geminiService.ts` | `invokeAiProxy` (texto/visão) + **~340 linhas mortas** Live SDK após `return` | Misto / código morto com imports SDK |
| `services/assistantService.ts` | **`GoogleGenAI` / `chatSession`** (sessões legadas) | Risco de chave global / AI Studio |
| Edge `ai-proxy` / `gemini_rest.ts` | REST `generativelanguage.googleapis.com` | BYOK decrypt server-side |
| `openGym-main/api/*` | Provider HTTP próprio | Fora do escopo desta fase (outro pacote) |
| Proxy Vite `VITE_AI_BACKEND_URL` | Legado Railway | Ainda referenciado em `vite.config` / exemplos |

### 1.2 Depois (047.2-A)

| Local | Mecanismo | Chave |
|-------|-----------|--------|
| `services/geminiService.ts` | `invokeAiProxy` apenas; schema JSON literal (sem SDK) | JWT → Edge → credencial do `auth.uid()` |
| `chatbot/services/geminiService.ts` | `invokeAiProxy`; Live/TTS/vídeo/edição **bloqueados**; código morto Live **removido** | Idem |
| `services/assistantService.ts` | `invokeAssistantGateway` → `invokeAiProxy`; histórico em memória; Web Speech local para captura; sem SDK | Idem |
| `services/aiGatewayService.ts` | Único ponto `functions.invoke('ai-proxy')` no cliente | Sem chave no bundle |
| Edge | Inalterado no escopo local (reforços em `ai_proxy_limits`, IV, timeout) | `AI_CREDENTIALS_ENCRYPTION_KEY` |

**Busca estática (app Vite, `*.ts` / `*.tsx`):** sem `GoogleGenAI`, sem `import '@google/genai'`, sem `getGeminiClient` executável no chatbot.  
**`dist/` pós-build:** sem `AIzaSy`, sem `@google/genai`, sem `generativelanguage`.

---

## 2. Arquivos modificados nesta fase (047.2-A)

| Arquivo | Alteração |
|---------|-----------|
| `services/assistantService.ts` | Migração completa para gateway; `ensureApiKeySelected` → RPC/status BYOK |
| `chatbot/services/geminiService.ts` | Remoção SDK e bloco Live morto; `ensureApiKeySelected` BYOK |
| `services/geminiService.ts` | Remoção dependência `Type` do SDK |
| `supabase/functions/_shared/ai_proxy_limits.ts` | Limites prompt/imagem/modelo/timeout *(047.2-A reforço)* |
| `supabase/functions/_shared/byok_credentials.ts` | IV 12 bytes + try/catch decrypt |
| `supabase/functions/_shared/gemini_rest.ts` | `AbortSignal.timeout` |
| `supabase/functions/ai-proxy/index.ts` | Validação modelo/limites |
| `services/__tests__/aiGatewayService.test.ts` | **Novo** — mapeamento `BYOK_NOT_CONFIGURED` |
| `docs/audits/FASE_047_2_B_RECURSOS_PENDENTES_BYOK.md` | Projeto técnico Live/TTS/etc. |

---

## 3. Evidência: `assistantService` usa o gateway

Função interna e pontos de chamada:

```172:187:services/assistantService.ts
async function invokeAssistantGateway(
  message: string,
  useProModelForThinking: boolean,
  personalityKey: string,
): Promise<string | null> {
  const { invokeAiProxy } = await import('./aiGatewayService');
  // ...
    const { text } = await invokeAiProxy({
      feature: 'assistant_chat',
      model: modelToUse,
      prompt,
    });
```

- `sendAssistantMessage` → Ollama (`iaController`) → callback online chama `invokeAssistantGateway` → offline.
- `generateGroundedResponse` / `generateMapsGroundedResponse` → `invokeAiProxy` com `operation` grounded/maps.
- Live Gemini removido; `startAssistantAudioSession` mantém **Web Speech API** apenas.
- `generateSpeechFromText` / `analyzeVideoWithAssistant` → erro documentado (047.2-B).

---

## 4. Testes executados (resultados reais)

| Comando | Resultado |
|---------|-----------|
| `npm test -- services/__tests__/aiGatewayService.test.ts services/__tests__/byokErrors.test.ts services/__tests__/byokRedact.test.ts` | **3 suites, 5 testes PASS** |
| `npm run build` | **PASS** (~1m24s) |
| `rg AIzaSy dist` | **Nenhuma ocorrência** |
| `npx tsc --noEmit` | Dívida histórica do repo (AGENTS.md); execução lenta — não usado como gate desta fase |
| Testes de isolamento usuário A/B no Postgres/Edge | **Não executados** — exigem migration 030 aplicada + Edge deploy (fora das restrições 047.2-A) |

---

## 5. Busca por chaves globais e SDKs diretos

| Padrão | App principal (`*.ts`/`*.tsx` excl. docs) | Observação |
|--------|-------------------------------------------|------------|
| `GoogleGenAI` | **0** | — |
| `@google/genai` import | **0** | `package.json` ainda lista dependência (remoção opcional em 047.3) |
| `VITE_GEMINI_API_KEY` uso runtime | **0** | `vite.config.ts` força string vazia no bundle |
| `DEFAULT_FREE_API_KEY` | `''` em `apiConfig.ts` | Sem hardcode |
| `generativelanguage` no `dist/` | **0** | — |
| `chatbot/package.json` + `chatbot/index.html` | CDN `@google/genai` | Mini-app legado do chatbot; não entra no bundle Vite principal |
| `openGym-main/` | Providers Gemini HTTP | Subprojeto separado — não migrado |
| `services/exemploAtualizacaoChamadasIa.ts` | `fetch .../ai/text` | Arquivo de exemplo; não é caminho de produção BYOK |

---

## 6. Auditoria de segurança BYOK (atualizada)

| Controle | Status | Notas |
|----------|--------|-------|
| Nonce/IV AES-GCM 12 bytes únicos | **OK** | `crypto.getRandomValues` em `encryptSecret`; validação `iv.length !== 12` em `getActiveCredential` |
| Falha de descriptografia | **OK** | Erro genérico `credential_decrypt_failed`; sem vazamento de ciphertext |
| Integridade/autenticação GCM | **OK** | API Web Crypto AES-GCM |
| Chave mestra só no backend | **OK local** | `AI_CREDENTIALS_ENCRYPTION_KEY` — não no repo |
| JWT / titular da credencial | **OK** | `requireAuthenticatedUser`; `user.id` na lookup; body não aceita `userId` arbitrário |
| Isolamento RLS | **OK desenho** | `authenticated` sem GRANT na tabela; só `service_role` + RPC status |
| RPC `get_ai_credential_status` | **OK** | Filtra `auth.uid()`; sem ciphertext |
| Exposição ciphertext ao cliente | **OK desenho** | SELECT só service_role |
| Allowlist de modelos | **OK** | `ai_proxy_limits.normalizeAndValidateModel` |
| Limites prompt/imagem | **OK** | 120k / 8M chars |
| Timeout upstream Gemini | **OK** | 120s `AbortSignal.timeout` |
| Rate limiting por usuário | **Parcial** | Sem contador Edge dedicado; gates comerciais no app (`novoAiAccessService`, etc.) |
| Logs sem PII/chave | **OK** | `sanitizeErrorMessage`, `byokRedact`; log proxy só `user_id`, `operation`, `model` |
| Grounded/Maps/TTS no proxy | **Simplificado v1** | Resposta texto; `note: grounding_tools_simplified_byok_v1` — ver 047.2-B |
| Operação `live` | **Bloqueada** | HTTP 501 `BYOK_LIVE_PENDING` |

**Riscos remanescentes**

1. **Sem teste integrado de isolamento** até staging com 030 + Edge.  
2. **`service_role` na Edge** — comprometimento da função expõe todas as credenciais (mitigação: secrets, deploy mínimo, auditoria).  
3. **Subsistemas legados** (`openGym-main`, proxy Railway `/ai/*`, exemplo `exemploAtualizacaoChamadasIa.ts`).  
4. **Dependência `@google/genai` no `package.json`** — não entra no bundle atual, mas confusão operacional.  
5. **fail-open** em `usageLimitService` (documentado em AGENTS.md) — independe do BYOK mas afeta abuso de voz/texto.

---

## 7. Critérios ainda não atendidos para produção BYOK

- [ ] Aplicar migration `030` em staging + `AI_CREDENTIALS_ENCRYPTION_KEY` no painel  
- [ ] Deploy `ai-proxy` e `ai-byok-credential`  
- [ ] Testes manuais/automáticos A/B (duas contas, chaves distintas)  
- [ ] Remover ou migrar `openGym-main` / backend Railway se ainda ativos em produção  
- [ ] Live Audio / TTS / vídeo / edição imagem (047.2-B)  
- [ ] Rate limit por `user_id` na Edge (recomendado)  
- [ ] Remover dependência morta `@google/genai` do `package.json` principal  

---

## 8. Declaração de conclusão

- **Centralização Gemini no cliente FitCoach (Vite):** concluída — toda IA online passa por `aiGatewayService` / Edge.  
- **BYOK “pronto para produção”:** **não** — pendências acima, em especial isolamento integrado e deploy.

Consulte **FASE_047_2_B** para Gemini Live, TTS, Grounding completo, Maps, vídeo e imagem.