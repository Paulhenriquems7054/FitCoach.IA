# FASE 047.2-B — Auditoria e implementação (rate limit, recursos BYOK)

**Data:** 2026-12-04  
**Escopo:** Repositório local — sem Hosted/deploy/commit.

---

## 1. Auditoria da documentação 047.2-B prévia

O documento `FASE_047_2_B_RECURSOS_PENDENTES_BYOK.md` permanece válido como **visão geral**. Esta fase **implementou** rate limiting persistente, parsing REST de grounding/TTS, maps com lat/lng, edição de imagem via proxy e endureceu fail-open de voz no cliente. **Não implementou** Live Audio WebSocket (arquitetura abaixo). **Vídeo** permanece **501** explícito.

---

## 2. Matriz recurso × situação (após 047.2-B)

| Recurso | App principal | Situação atual | Arquitetura | Riscos | Esforço restante |
|---------|---------------|----------------|-------------|--------|------------------|
| Chat texto | `chatbot`, `geminiService`, assistant | **Concluído** BYOK + rate limit Edge | HTTP `ai-proxy` | Chave Google do usuário | Baixo (deploy) |
| Visão | Chatbot popup | **Concluído** | HTTP + limites imagem | Payload grande | Baixo |
| Moderação | `services/geminiService` | **Concluído** | JSON schema REST | — | Baixo |
| Grounded Search | Chatbot / assistant | **Melhorado** — tools `googleSearch` + parse `groundingMetadata`; pode retornar `grounding_status: partial_no_chunks` | HTTP | API/chave sem Search; resultado parcial | Médio (validar em staging) |
| Google Maps | Chatbot / assistant | **Melhorado** — tool `googleMaps` + `toolConfig.latLng` | HTTP | Mesmo que acima | Médio |
| TTS | Chatbot / assistant | **Implementado** — `audioBase64` se modelo retornar áudio; senão **502** honesto | HTTP `responseModalities: AUDIO` | Modelo TTS nem sempre na chave AI Studio | Médio |
| Edição imagem | Chatbot (`editing`) | **Implementado** — `operation: image_edit`; falha se sem `inlineData` imagem | HTTP | Custo/modelo | Médio |
| Vídeo | Chatbot | **Bloqueado** `BYOK_VIDEO_PENDING` 501 | Requer política payload/Storage | Custo | Alto |
| Live Audio | `TrainingCoachAssistant`, `LiveConversation`, chatbot | **Bloqueado** `BYOK_LIVE_PENDING` | WebSocket relay Edge (proposta §4) | Chave no browser se mal implementado | Alto |
| Rate limit técnico | Edge `ai-proxy` | **Implementado** migration **031** + RPC Postgres | Buckets/min + inflight=3 | RPC ausente → **503 fail-closed** | Deploy 031 |
| Fail-open comercial voz | `usageLimitService` | **Endurecido** default fail-closed; relaxado só `DEV` + `VITE_USAGE_LIMIT_RELAXED=true` | Cliente | UX offline sem login | Baixo |
| Backend Railway | `vite.config` proxy, `aiUsageService`, exemplo | **Legado** — não rota BYOK atual | HTTP externo | Bypass se reativado | Médio (desligar/documentar) |
| `openGym-main/` | Subprojeto | **Fora** do app Vite | Provider próprio | Superfície separada | Projeto à parte |

---

## 3. Rate limiting na Edge (implementado)

- **Migration:** `supabase/migrations/031_ai_proxy_rate_limiting.sql`
- **Tabelas:** `ai_proxy_rate_buckets`, `ai_proxy_inflight` — somente `service_role`
- **RPC:** `ai_proxy_rate_limit_consume(user_id, operation)`, `ai_proxy_rate_limit_release(user_id)`
- **Limites** embutidos na função SQL (não editáveis pelo cliente)
- **Concorrência:** máx. 3 requisições em voo/usuário; stale reset 5 min
- **Resposta:** HTTP **429** + `Retry-After`; indisponibilidade RPC → **503**
- **Código Edge:** `_shared/ai_proxy_rate.ts`, integrado em `ai-proxy/index.ts` com `finally` e flag `rateSlotAcquired`

---

## 4. Fail-open (`usageLimitService`) — estratégia

| Cenário | Antes | Depois (default) |
|---------|--------|------------------|
| Sem usuário resolvido | Voz ilimitada (fail-open) | `canUse: false` |
| Erro técnico Supabase | Voz ilimitada | `canUse: false` |
| Dev local relaxado | — | `VITE_USAGE_LIMIT_RELAXED=true` + `import.meta.env.DEV` restaura fail-open legado |

**Texto:** já fail-closed no `catch` de `checkTextUsage`.

**Importante:** rate limit **031** é independente e no servidor; não substitui cotas comerciais (`novoAiAccessService`, RPC consumo).

---

## 5. Gemini Live Audio — arquitetura proposta (não implementada)

```mermaid
sequenceDiagram
  participant B as Browser
  participant L as Edge ai-live-proxy (WS)
  participant DB as Postgres BYOK
  participant G as Gemini Live API

  B->>L: WebSocket + JWT (curta validade)
  L->>L: requireAuthenticatedUser
  L->>DB: decrypt credencial user_id
  L->>G: sessão Live com x-goog-api-key (servidor)
  G-->>L: áudio/eventos
  L-->>B: áudio/eventos (sem chave)
  B->>L: logout / close
  L->>L: release inflight + consumo voz RPC
```

**Decisão:** manter bloqueio até existir `ai-live-proxy` com testes de isolamento e consumo de voz no servidor. **Tokens efêmeros Google:** monitorar documentação; usar se/when oficial para reduzir carga WS na Edge.

---

## 6. Arquivos modificados (047.2-B)

| Arquivo | Mudança |
|---------|---------|
| `supabase/migrations/031_ai_proxy_rate_limiting.sql` | Novo |
| `supabase/functions/_shared/ai_proxy_rate.ts` | Novo |
| `supabase/functions/_shared/gemini_rest.ts` | Tools grounding/maps, TTS, parse metadata |
| `supabase/functions/_shared/ai_proxy_limits.ts` | TTS/vídeo + constantes rate |
| `supabase/functions/ai-proxy/index.ts` | Rate limit, TTS/grounding/maps/image_edit |
| `services/aiGatewayService.ts` | lat/lng, áudio, rate errors |
| `services/usageLimitPolicy.ts` | Novo |
| `services/usageLimitService.ts` | Fail-closed voz |
| `services/aiProxyRateLimits.ts` | Espelho limites (testes) |
| `services/byokErrors.ts` | `AI_RATE_LIMIT` |
| `chatbot/services/geminiService.ts` | TTS, maps, image_edit |
| `services/assistantService.ts` | TTS, maps coords |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Entrada 031 |
| Testes `aiProxyRateLimits`, `usageLimitPolicy` | Novos |

---

## 7. Testes executados

| Comando | Resultado |
|---------|-----------|
| `npm test` (5 suítes BYOK/rate/policy) | **7 testes PASS** |
| `npm run build` | **PASS** (~1m33s) |
| Testes integrados isolamento A/B + RPC 031 no Postgres | **Não executados** (sem Supabase local/Hosted) |
| `npx tsc --noEmit` global | Não usado como gate (dívida histórica do repo) |

**Nota:** testes de rate limit **em produção** exigem migration 031 aplicada; sem ela o proxy responde **503** `AI_RATE_LIMIT_UNAVAILABLE` (fail-closed).

---

## 8. Pendências Hosted / externas

- Aplicar migrations **030** e **031** em staging
- Deploy `ai-proxy` / `ai-byok-credential` com `AI_CREDENTIALS_ENCRYPTION_KEY`
- Testes integrados isolamento A/B + rate limit 429
- Validar TTS/grounding com chaves reais AI Studio
- Implementar `ai-live-proxy` ou equivalente
- Revisar/desativar proxy Railway se não for mais usado

---

## 9. Riscos remanescentes

- Grounding pode vir vazio (`partial_no_chunks`) conforme modelo/chave — **não declarar “completo”** sem evidência em staging
- TTS depende de modelo preview e permissões Google
- Sem 031 aplicado, proxy retorna 503 em toda chamada (fail-closed rate limit)
- Live Audio ainda bloqueado — usuários podem esperar voz Gemini
- `openGym-main` e Railway não auditados nesta fase

---

## 10. Matriz estado final

| Estado | Recursos |
|--------|----------|
| **Concluído (código local)** | Texto, visão, moderação, rate limit Edge+SQL, TTS/grounding/maps/image_edit (HTTP) |
| **Bloqueado** | Live Audio, vídeo |
| **Parcial / validação staging** | Qualidade grounding/maps/TTS por chave |
| **Produção BYOK** | **Não pronto** — sem testes integrados isolamento + deploy |