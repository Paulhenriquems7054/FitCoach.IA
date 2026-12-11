# FASE 047.2-B — Projeto técnico: recursos avançados BYOK (pendentes)

**Data:** 2026-12-04  
**Relacionado:** FASE 047.1, 047.2-A  
**Escopo:** Planejamento — **sem implementação** nesta etapa.

---

## 1. Objetivo

Definir como entregar **Gemini Live Audio**, **TTS**, **Grounded Search**, **Google Maps grounding**, **vídeo** e **edição de imagem** sem expor chave permanente no navegador, reutilizando o BYOK existente (`ai-proxy`, credencial criptografada, JWT).

---

## 2. Matriz recurso × arquitetura

| Recurso | HTTP via `ai-proxy` / REST | WebSocket / bidirecional | Token efêmero | Estado atual |
|---------|----------------------------|---------------------------|---------------|--------------|
| Chat texto | Sim (`generateContent`) | Não | Não | **OK BYOK v1** |
| Visão (análise imagem) | Sim (`inlineData`) | Não | Não | **OK BYOK v1** |
| Moderação JSON | Sim (`responseSchema`) | Não | Não | **OK BYOK v1** |
| Grounded Search (Google Search) | Parcial — REST com `tools` / `googleSearchRetrieval` | Não | Não | **Simplificado** — proxy retorna só texto v1 |
| Maps grounding | Parcial — `googleMaps` tool + lat/lng | Não | Não | **Simplificado** — sem parsing rico de `mapsResults` |
| TTS (áudio sintetizado) | Possível (`generateContent` multimodal out) | Não | Não | **Bloqueado** — cliente espera base64 áudio |
| Live Audio (voz contínua) | **Não** | **Sim** (Live API) | Recomendado | **Bloqueado** `BYOK_LIVE_PENDING` |
| Vídeo (upload longo) | Possível com limites altos + storage | Opcional chunked | Não | **Bloqueado** — tamanho/custo |
| Edição de imagem (out image) | Sim com modelos image-out | Não | Não | **Bloqueado** — UI espera URL imagem |

---

## 3. Gemini Live Audio (prioridade alta)

### Problema

A Live API usa **WebSocket** e SDK cliente; não cabe no modelo “REST + chave no header” do `gemini_rest.ts` atual.

### Alternativas (recomendada: B)

**A. Edge WebSocket proxy (preferida para BYOK)**  
- Nova Edge Function ou worker Deno com upgrade WebSocket.  
- Cliente autentica com JWT Supabase (query/header curto ou ticket HTTP one-shot).  
- Servidor abre Live session para Google com `apiKey` descriptografada do `user.id`.  
- **Nunca** enviar `apiKey` ao browser.  
- Limites: duração máxima, bytes áudio/s, concorrência 1 sessão/`user_id`.

**B. Token efêmero Google**  
- Se/quando a API oferecer troca segura chave-servidor → token curto para o cliente.  
- Edge emite token após checagem BYOK + limites comerciais.  
- Cliente conecta direto ao Google com token TTL baixo.

**C. Manter Web Speech + texto**  
- Já parcialmente em `assistantService` / chatbot.  
- Não substitui voz do modelo, mas evita Live.

### Entregáveis técnicos sugeridos

1. `ai-live-proxy` (WebSocket) + testes de carga leves  
2. Contrato de eventos áudio (PCM 16 kHz compatível com utilitários `createBlob` existentes)  
3. Consumo de voz via RPC existente (`consume_b2c_voice_seconds` / academia) **no servidor** por segundo de sessão  
4. Documentação operacional + feature flag

---

## 4. TTS

- Estender `gemini_rest.ts` para modelo `gemini-2.5-flash-preview-tts` com `responseModalities: ['AUDIO']`.  
- Edge retorna **áudio base64** + `mimeType` (não texto).  
- Cliente: `assistantService.generateSpeechFromText` / chatbot equivalente decodifica e reproduz.  
- Limites: tamanho máximo do texto de entrada; timeout.

---

## 5. Grounded Search e Maps (completos)

- Incluir no body REST `tools`: `googleSearchRetrieval` / `googleMaps` conforme documentação Gemini v1beta.  
- Parsear `groundingMetadata` / `mapsWidgetContextToken` na resposta.  
- Retornar `webResults` / `mapsResults` tipados para a UI (hoje arrays vazios no proxy v1).  
- Validar que a **mesma chave BYOK** do usuário tem APIs necessárias habilitadas no Google Cloud.

---

## 6. Vídeo e edição de imagem

| Caso | Abordagem |
|------|-----------|
| Vídeo curto base64 | Novo `operation: 'video'` com limite MB rigoroso ou upload para Storage + URI |
| Edição imagem | `operation: 'image_edit'` retornando `inlineData` imagem; UI `onImageResponse` |

Ambos exigem revisão de custo, limites `ai_proxy_limits` e consumo comercial (visão/imagem).

---

## 7. Dependências e ordem sugerida

1. Deploy 030 + Edge v1 (texto/visão) em staging  
2. Testes isolamento A/B  
3. Grounding/Maps completos (HTTP)  
4. TTS (HTTP)  
5. Live WebSocket proxy  
6. Vídeo / image edit  

---

## 8. Restrições herdadas

- Nenhuma chave permanente no navegador.  
- Titularidade via JWT apenas.  
- Não reintroduzir `VITE_GEMINI_API_KEY` como fallback.