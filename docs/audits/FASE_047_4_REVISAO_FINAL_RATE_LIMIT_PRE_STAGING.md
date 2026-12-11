# FASE 047.4 — Revisão final do rate limit e fechamento de pendências pré-staging BYOK

**Data:** 2026-12-04  
**Tipo:** Auditoria READ-ONLY e correção **documental** exclusivamente  
**Base:** Fase 047.3 (`FASE_047_3_AUDITORIA_PREPARACAO_STAGING.md`)  
**Alterações de código/SQL:** **nenhuma** nesta fase.

---

## 1. Resumo executivo

Esta fase remove ambiguidades da documentação 047.3, em especial o uso da palavra **“global”** no rate limit da migration **031**.

**Conclusão central:** o contador `__global__` **não** é um teto agregado da plataforma. É um **segundo bucket por minuto, por `user_id`**, com limite de **120 requisições/minuto somando todas as operações daquele usuário**. Usuários A e B **não** compartilham contador.

O limite de **3 requisições simultâneas** também é **por usuário** (`ai_proxy_inflight`).

| Classificação | **APROVADO COM RESSALVAS PARA PREPARAÇÃO DE STAGING** |
|---------------|------------------------------------------------------|

**Ressalvas documentais (sem bloquear staging):** nomenclatura `__global__` confunde leitores; testes Jest não exercitam a RPC SQL; UI do chatbot pode rotular links de `webSearchQueries` como “Fontes:”; `ai-byok-credential` sem rate limit técnico; stale reset de inflight em 5 min.

**Não** declarar BYOK pronto para **produção**.

**Correção em relação à 047.3:** onde o runbook/teste RL-4 falava em “teto global” sem qualificar, deve-se ler **“teto por usuário (operação `__global__`)”**.

---

## 2. Evidências por arquivo (semântica dos limites)

### 2.1 Perguntas obrigatórias — respostas diretas

| # | Pergunta | Resposta | Evidência |
|---|----------|----------|-----------|
| 1 | A PK de `ai_proxy_rate_buckets` contém `user_id`? | **Sim** | PK `(user_id, operation, bucket_start)` — `031` L7–13 |
| 2 | O bucket `__global__` usa `user_id`? | **Sim** | INSERT usa `p_user_id` e `operation = '__global__'` — L152–153 |
| 3 | 120/min é por usuário ou plataforma? | **Por usuário** | Mesma PK particionada; comentário da tabela: “por usuário e operação” — L16–17 |
| 4 | A e B compartilham contador “global”? | **Não** | Linhas distintas por `user_id` |
| 5 | O código garante o comportamento acima? | **Sim**, na RPC `consume` | L132–170 |

### 2.2 Tabela de limites efetivos (por usuário autenticado)

| Camada | Chave de partição | Limite | Onde |
|--------|-------------------|--------|------|
| Por operação / minuto | `(user_id, operation, bucket_minute)` | 60 text, 20 vision/image_edit, 15 grounded/maps, 10 tts, 40 moderate, … | `_ai_proxy_rate_limit_for_operation` L50–57; consume L132–149 |
| Soma de operações / minuto | `(user_id, '__global__', bucket_minute)` | **120** | consume L152–169 |
| Concorrência | `ai_proxy_inflight.user_id` | **3** em voo | consume L79, L117–127 |
| Plataforma inteira | — | **Não implementado** na 031 | — |

### 2.3 Edge e espelho de testes

```15:17:services/aiProxyRateLimits.ts
  __global__: 120,
```

O espelho em `services/aiProxyRateLimits.ts` descreve o **mesmo** limite por usuário; o teste Jest chama “teto global” no **sentido de operação `__global__`**, não plataforma:

```4:8:services/__tests__/aiProxyRateLimits.test.ts
  it('define limites por operação e teto global', () => {
    ...
    expect(AI_PROXY_RATE_LIMITS_PER_MINUTE.__global__).toBe(120);
```

**Pendência documental:** renomear em fase futura de código para `__per_user_total__` ou documentar glossário — **fora do escopo 047.4 (sem alterar código)**.

### 2.4 Integração `ai-proxy`

- `consumeAiProxyRateLimit(supabase, user.id, operation)` — `_shared/ai_proxy_rate.ts` L15–17: `p_user_id` = JWT `user.id`.
- `rateSlotAcquired` + `finally` `release` — `ai-proxy/index.ts` L136, L259–262.

---

## 3. Ciclo de vida do rate limit — análise e exemplos

### 3.1 Ordem de efeitos dentro de `ai_proxy_rate_limit_consume`

Ordem observada em `031` L98–175:

1. `FOR UPDATE` em `ai_proxy_inflight` do `p_user_id`.
2. Reset stale se `updated_at` &lt; 5 min e `active_count > 0` → zera contador (L110–115).
3. Se `active_count >= 3` → **retorno** `concurrent_limit_exceeded` **sem** incrementar inflight nem buckets (L117–123).
4. `active_count + 1` (L125–127).
5. UPSERT bucket da **operação**; se `request_count > limite_op` → **decrementa inflight**, retorna `rate_limit_exceeded` (L140–149). **O contador da operação permanece no valor que excedeu** (ex.: 61 na janela).
6. UPSERT bucket **`__global__`**; se `> 120` → decrementa inflight, retorna com `operation: '__global__'` (L160–169). Contadores **permanecem**.
7. `DELETE` buckets antigos (&gt;3h) — L172–173.
8. `allowed: true`.

### 3.2 Atomicidade e concorrência

- **Serialização por usuário:** `FOR UPDATE` na linha `ai_proxy_inflight` impede duas transações do mesmo usuário avançarem o passo de inflight em paralelo sem ordenação.
- **Buckets:** `ON CONFLICT DO UPDATE request_count + 1` é atômico por chave PK.

### 3.3 Exemplos (resultado esperado)

#### Exemplo A — duas requisições simultâneas (mesmo usuário, inflight livre)

| Tempo | Req 1 | Req 2 | `active_count` após |
|-------|-------|-------|---------------------|
| T0 | acquire lock, inflight 0→1, buckets +1 | aguarda lock | 1 |
| T1 | Gemini… | acquire, inflight 1→2 | 2 |
| T2 | `release` → 1 | Gemini… | 1 |

#### Exemplo B — quarta concorrente (três ainda em voo)

| Req | Estado |
|-----|--------|
| 1–3 | `allowed`, inflight = 3 |
| 4 | `concurrent_limit_exceeded`, **inflight permanece 3**, buckets **não** incrementados |

#### Exemplo C — 61ª requisição `text` no mesmo minuto

- Bucket `(user, text, minute)` vai a 61.
- Retorno `rate_limit_exceeded` (operação `text`).
- Inflight decrementado se tinha sido incrementado nesta transação.
- **A tentativa 61 conta** na janela (anti-abuso).

#### Exemplo D — usuário atinge 120 total mas `text` ainda &lt; 60

- Possível: muitas operações `moderate`/`vision` somam no bucket `__global__`.
- 121ª requisição (qualquer op permitida) falha em `__global__` mesmo com bucket `text` &lt; 60.

#### Exemplo E — usuários A e B

- A no minuto M: `__global__` = 120 → A bloqueado.
- B no mesmo M: contador independente; B pode continuar até **seu** 120.

### 3.4 Rejeição e consumo de contadores

| Cenário | Buckets op/`__global__` | Inflight |
|---------|-------------------------|----------|
| `concurrent_limit_exceeded` | Não alterados | Não incrementado |
| `rate_limit_exceeded` (op) | Op incrementado (valor &gt; limite) | Decrementado após +1 nesta TX |
| `rate_limit_exceeded` (`__global__`) | Op e global incrementados | Decrementado |
| `allowed: true` + erro Gemini na Edge | Já incrementados | `release` no `finally` |

**Requisições que passam `consume` mas falham validação no Edge** (modelo inválido, 413) após `rateSlotAcquired=true`: buckets **já consumidos**; inflight liberado no `finally` — comportamento **intencional** de custo/anti-abuso.

### 3.5 `release` — identificação e segurança

```187:199:supabase/migrations/031_ai_proxy_rate_limiting.sql
  UPDATE public.ai_proxy_inflight
  SET active_count = GREATEST(active_count - 1, 0)
  WHERE user_id = p_user_id;
```

| Pergunta | Resposta |
|----------|----------|
| Identificação individual da reserva? | **Não** — apenas contador por `user_id` |
| `release` pode afetar outra requisição? | Indiretamente: decrementa o pool compartilhado do usuário; **não** há pareamento 1:1 |
| Releases duplicados? | Seguro: não fica negativo (`GREATEST(...,0)`) |
| Release sem consume? | Pode subutilizar concorrência (DoS suave só via service_role) |
| Falha antes de `rateSlotAcquired` | Sem `release` no Edge; se consume retornou `allowed:false` com inflight ajustado na RPC, consistente |
| Edge interrompida após `allowed:true` | Sem `release` até **stale 5 min** zera `active_count` — **pode** liberar slot enquanto Gemini ainda processa em casos extremos (ressalva) |

### 3.6 Lacunas de teste automatizado

- Jest valida **constantes espelhadas**, não a RPC Postgres.
- **Testes integrados staging** permanecem obrigatórios (RL-1…RL-6 da 047.3, com RL-4 renomeado).

---

## 4. FORCE RLS — revisão documental

### 4.1 Estado atual nas migrations

| Tabela | ENABLE RLS | FORCE RLS | Policies | GRANT authenticated |
|--------|------------|-----------|----------|---------------------|
| `user_ai_credentials` (030) | Sim (L36) | **Não** | Nenhuma | REVOKE ALL (L40) |
| `ai_proxy_rate_buckets` (031) | Sim (L31) | **Não** | Nenhuma | REVOKE ALL (L36) |
| `ai_proxy_inflight` (031) | Sim (L32) | **Não** | Nenhuma | REVOKE ALL (L39) |

### 4.2 Conceitos (PostgreSQL / Supabase)

| Mecanismo | Efeito |
|-----------|--------|
| **ENABLE ROW LEVEL SECURITY** | RLS aplicável a roles que não são superuser e não têm BYPASSRLS, **quando** possuem GRANT na tabela. |
| **FORCE ROW LEVEL SECURITY** | RLS aplica-se **também ao owner** da tabela (exceto superuser). |
| **Proprietário** (`postgres` / supabase_admin) | Dono do objeto; sem FORCE, pode ignorar RLS em algumas operações diretas. |
| **BYPASSRLS** | Atributo de role; **`service_role` no Supabase contorna RLS** para acesso PostgREST/service — **proteção real para ciphertext é REVOKE + uso só via Edge**, não RLS alone. |
| **authenticated / anon** | Sem GRANT nas três tabelas BYOK/rate — **não leem** via API mesmo sem policies. |

### 4.3 Recomendação para staging (documental)

- **FORCE RLS** é **defesa em profundidade** contra acesso SQL direto como table owner em sessões que não deveriam bypassar — **não substitui** proteção da `service_role`.
- **Não** tratar FORCE RLS como remédio para vazamento da service role key.
- Checklist pós-apply: confirmar `REVOKE` ainda efetivo; **não** presumir estado Hosted.

**Nenhuma migration 047.4** — conforme restrições.

---

## 5. Cadastro BYOK — `ai-byok-credential`

### 5.1 Fluxo atual (evidência)

| Ação | Auth | Chamadas externas | Persistência | Rate limit |
|------|------|-------------------|--------------|------------|
| `status` | JWT | RPC `get_ai_credential_status` | — | **Nenhum** |
| `revoke` | JWT | UPDATE `revoked_at` via service_role | — | **Nenhum** |
| `validate` | JWT | `GET .../models` + corpo com `apiKey` | Não grava | **Nenhum** |
| `upsert` | JWT | validate + `generateContent` teste + AES encrypt + INSERT/UPDATE | ciphertext | **Nenhum** |

Payload: `apiKey` no body POST (HTTPS); sem limite de tamanho explícito na function — chave Gemini ~39 chars típica.

Falhas: `invalid_api_key` 400; encrypt missing → 500 `encryption_not_configured`; erros sanitizados.

### 5.2 Riscos e mitigação futura (sem implementar)

| ID | Risco | Severidade | Recomendação fase futura |
|----|-------|------------|--------------------------|
| BYOK-C1 | Spam `validate`/`upsert` → custo Google + CPU Edge | Média | Rate limit por `user.id` (RPC ou tabela dedicada); captcha opcional |
| BYOK-C2 | Brute-force de chaves alheias em `validate` | Baixa (chaves longas) | Throttle + auditoria |
| BYOK-C3 | `upsert` duplo rápido | Baixa | Idempotência / debounce UI |
| BYOK-C4 | Body JSON muito grande | Baixa | Limite bytes no Edge |

Identidade: **OK** — só `user.id` do JWT para persistência (L98).

---

## 6. Grounding — fluxo e honestidade na UI

### 6.1 Pipeline

```mermaid
flowchart LR
  UI[ChatbotPopup / assistant]
  GW[aiGatewayService]
  PX[ai-proxy]
  GR[gemini_rest parseGrounding]
  UI --> GW --> PX --> GR
```

### 6.2 Tipos de “fonte” no servidor (`gemini_rest.ts`)

| Tipo | Origem | Citação verificada? |
|------|--------|---------------------|
| **A — Chunk web** | `groundingMetadata.groundingChunks[].web.uri` | **Sim** (metadado Gemini) |
| **B — Chunk maps** | `groundingChunks[].maps` | **Sim** (metadado) |
| **C — Query fallback** | `webSearchQueries` → URL `google.com/search?q=...` (L66–70) | **Não** — link de busca genérico, **não** citação |
| **D — Sem chunks e sem queries** | `groundingPartial` → `grounding_status: partial_no_chunks` no proxy | Sem fontes |

**Regra documental:** o tipo **C não deve ser descrito** como “citação verificada” ou “fonte fundamentada pelo modelo”.

### 6.3 Cliente

| Componente | Comportamento |
|------------|---------------|
| `chatbot/.../generateGroundedResponse` | Repassa `webResults` do proxy |
| `ChatbotPopup.tsx` L868–880 | Rótulo fixo **“Fontes:”** para todo `webResults` |
| `assistantService.generateGroundedResponse` L326 | **`webResults: []` fixo** — não exibe fontes |
| `grounding_status` | **Não** lido na UI revisada |

**Ressalva staging:** mensagens com tipo C podem aparecer como “Fontes:” no chatbot — **documentar em testes manuais**; não afirmar grounding completo sem chunks tipo A/B.

**Maps:** `ChatbotPopup` exibe “Resultados do Maps:” para `mapsResults` — validar em staging se URIs são de chunk maps ou vazias.

---

## 7. Runbook de staging (atualizado — nomenclatura corrigida)

### 7.1 Glossário de limites

| Nome no código | Significado correto |
|----------------|---------------------|
| Limite por operação | Máx. requisições/min por `(usuário, operation)` |
| `__global__` | Máx. **120/min por usuário** somando todas as operações |
| Concorrência | Máx. **3** requisições ai-proxy em voo **por usuário** |
| Limite plataforma | **Inexistente** na 031 — não testar RL-4 como soma A+B |

### 7.2 Checklist pré-deploy (não inventar status Hosted)

**Backup**

- [ ] Snapshot/backup Postgres staging antes de qualquer apply.

**Migrations (ordem)**

- [ ] `030_user_ai_credentials_byok.sql`
- [ ] Validar: tabela existe; `get_ai_credential_status`; authenticated sem SELECT em `user_ai_credentials`
- [ ] `031_ai_proxy_rate_limiting.sql`
- [ ] Validar: RPCs consume/release; GRANT só `service_role` nas tabelas rate

**Grants / RLS (leitura pós-apply)**

- [ ] `authenticated` sem GRANT em `user_ai_credentials`, `ai_proxy_rate_buckets`, `ai_proxy_inflight`
- [ ] ENABLE RLS nas três (FORCE opcional em hardening futuro)

**Secrets (painel — sem valores)**

- [ ] `AI_CREDENTIALS_ENCRYPTION_KEY` (32 bytes base64)
- [ ] `SUPABASE_*` padrão functions
- [ ] `APP_URL` para CORS

**Deploy Edge**

- [ ] `ai-byok-credential`
- [ ] `ai-proxy`
- [ ] Smoke 401 sem JWT

**Testes A/B (isolamento)**

- [ ] ISO-1…ISO-5 (047.3)

**Testes concorrência (por usuário)**

- [ ] RL-1: 3 paralelas OK
- [ ] RL-2: 4ª → 429 `AI_CONCURRENT_LIMIT` + `Retry-After`

**Testes 429 por operação e por usuário-total**

- [ ] RL-3: &gt;60 `text`/min **no mesmo usuário**
- [ ] RL-4: &gt;120 req/min **no mesmo usuário** (soma ops), **não** A+B juntos

**Teste 503**

- [ ] RL-5: ambiente sem 031 ou RPC falha → `AI_RATE_LIMIT_UNAVAILABLE`

**Credenciais**

- [ ] Revogar → proxy 403
- [ ] Upsert nova chave → hint atualiza

**Grounding (manual)**

- [ ] Verificar se “Fontes:” são chunks reais ou links `google.com/search?q=`
- [ ] Registrar `grounding_status` na resposta JSON

**Rollback**

- [ ] Reverter Edge; desabilitar rotas BYOK no front se necessário
- [ ] Não dropar 030 com dados sem plano de re-encrypt

---

## 8. Pendências para staging (consolidadas)

1. Apply **030/031** + deploy Edge + secrets — **não presumir feito**.
2. Testes integrados ISO/RL com nomenclatura corrigida.
3. Decisão futura: rate limit em `ai-byok-credential`.
4. Decisão futura: UI distinguir fontes tipo A vs C; usar `grounding_status`.
5. Glossário/código: renomear `__global__` (opcional, pós-staging).
6. Live Audio / vídeo — fora do escopo staging BYOK atual.

---

## 9. Veredito

| Veredito | **APROVADO COM RESSALVAS PARA PREPARAÇÃO DE STAGING** |
|----------|------------------------------------------------------|

**Motivo:** semântica do rate limit esclarecida e coerente com o SQL; isolamento por `user_id` comprovado por leitura da migration; pendências restantes são **testes Hosted**, **UX grounding** e **throttle cadastro**, não inconsistência lógica do consume/release.

**Reprovado para produção** até testes integrados e aceite das ressalvas.

---

## 10. Arquivos consultados nesta fase

| Arquivo | Consultado |
|---------|------------|
| `supabase/migrations/031_ai_proxy_rate_limiting.sql` | Sim |
| `supabase/migrations/030_user_ai_credentials_byok.sql` | Sim (§4 RLS) |
| `supabase/functions/_shared/ai_proxy_rate.ts` | Sim |
| `supabase/functions/ai-proxy/index.ts` | Sim |
| `supabase/functions/ai-byok-credential/index.ts` | Sim |
| `supabase/functions/_shared/gemini_rest.ts` | Sim |
| `services/aiProxyRateLimits.ts` | Sim |
| `services/__tests__/aiProxyRateLimits.test.ts` | Sim |
| `services/assistantService.ts` | Sim (grounding) |
| `chatbot/services/geminiService.ts` | Sim (referência fluxo) |
| `chatbot/components/ChatbotPopup.tsx` | Sim |
| `docs/audits/FASE_047_3_AUDITORIA_PREPARACAO_STAGING.md` | Sim (correções referenciadas) |

## 11. Arquivos alterados nesta fase

| Arquivo | Alteração |
|---------|-----------|
| `docs/audits/FASE_047_4_REVISAO_FINAL_RATE_LIMIT_PRE_STAGING.md` | **Criado** (este relatório) |

**Nenhum** outro arquivo foi modificado. **Nenhum** código ou SQL foi alterado.