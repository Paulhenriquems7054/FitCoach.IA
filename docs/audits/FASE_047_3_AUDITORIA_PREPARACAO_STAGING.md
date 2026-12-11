# FASE 047.3 — Auditoria final de segurança e preparação para staging BYOK

**Data:** 2026-12-04  
**Tipo:** Auditoria técnica READ-ONLY (sem SQL remoto, deploy ou alteração de código)  
**Base documental:** Fases 047, 047.1, 047.2-A, 047.2-B  
**Evidência:** Arquivos em `supabase/migrations/030*.sql`, `031*.sql`, `supabase/functions/**`, `services/aiGatewayService.ts`, testes Jest locais executados nesta sessão.

---

## Veredito final

| Classificação | **APROVADO COM RESSALVAS PARA STAGING** |
|---------------|----------------------------------------|

**Interpretação:** o desenho BYOK no repositório local é **adequado para uma primeira implantação controlada em staging**, desde que o runbook (§9) seja seguido e os **testes integrados de isolamento e rate limiting** (§8) sejam executados e aprovados **no ambiente staging real**.

**Não** classificar BYOK como pronto para **produção** sem:

- confirmação de apply das migrations 030/031 no staging;
- deploy das Edge Functions;
- secret de criptografia configurado;
- testes A/B e 429/503 documentados com evidências;
- correção ou aceite formal das ressalvas listadas abaixo.

**Reprovação para produção:** não há comprovação integrada de isolamento entre contas nem de comportamento do rate limit sob carga concorrente real.

---

## Matriz componentes × ambiente

| Componente | Repositório local | Staging (Hosted) | Produção (Hosted) |
|------------|-------------------|------------------|-------------------|
| Migration `030_user_ai_credentials_byok.sql` | Presente e revisada (§2) | **Não presumir aplicada** | **Não presumir aplicada** |
| Migration `031_ai_proxy_rate_limiting.sql` | Presente e revisada (§3) | **Não presumir aplicada** | **Não presumir aplicada** |
| Edge `ai-proxy` | Código revisado (§4) | **Não presumir publicada** | **Não presumir publicada** |
| Edge `ai-byok-credential` | Código revisado (§4) | **Não presumir publicada** | **Não presumir publicada** |
| Secret `AI_CREDENTIALS_ENCRYPTION_KEY` | Documentado; **ausente no repo** | **Não presumir configurado** | **Não presumir configurado** |
| Secret opcional `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | Default 1 no código | Idem | Idem |
| Secret `SUPABASE_SERVICE_ROLE_KEY` (Edge) | Padrão Supabase | Requerido nas functions | Requerido |
| `APP_URL` (CORS) | `cors.ts` usa env ou `*` | **Configurar em staging** | **Configurar** |

---

## 2. Auditoria da migration 030

**Arquivo:** `supabase/migrations/030_user_ai_credentials_byok.sql`

### 2.1 Estrutura e integridade

| Item | Evidência | Avaliação |
|------|-----------|-----------|
| Tabela `user_ai_credentials` | `user_id` → `auth.users` ON DELETE CASCADE | OK |
| Segredo | `key_ciphertext` BYTEA, `key_iv` BYTEA, `encryption_key_version` | OK |
| Provider | CHECK `google_gemini` | OK |
| Revogação | `revoked_at` | OK (soft revoke) |
| Hint | `credential_hint` (não sensível) | OK |
| Índice ativo único | `uq_user_ai_credentials_active` (user_id, provider) WHERE `revoked_at IS NULL` | OK — uma credencial ativa por provider |
| Índice lookup | `idx_user_ai_credentials_user_id` | OK |

### 2.2 RLS, GRANT e FORCE RLS

| Item | Evidência | Avaliação |
|------|-----------|-----------|
| RLS | `ENABLE ROW LEVEL SECURITY` (L36) | OK |
| **FORCE ROW LEVEL SECURITY** | **Ausente** | **Ressalva** — recomendável `ALTER TABLE ... FORCE ROW LEVEL SECURITY` no staging para owner não bypassar políticas |
| Políticas RLS explícitas | Nenhuma | Aceitável **somente** porque `REVOKE ALL` de `anon` e `authenticated` (L38–40) e GRANT só `service_role` |
| Acesso cliente à tabela | Revogado para `authenticated` | OK — ciphertext inacessível via PostgREST cliente |

### 2.3 RPC `get_ai_credential_status`

```45:69:supabase/migrations/030_user_ai_credentials_byok.sql
CREATE OR REPLACE FUNCTION public.get_ai_credential_status()
...
      WHERE c.user_id = auth.uid()
        AND c.revoked_at IS NULL
```

| Item | Avaliação |
|------|-----------|
| `SECURITY DEFINER` | OK — lê tabela como owner, mas projeta apenas campos não sensíveis |
| `search_path` | `pg_catalog, public` — OK |
| Identidade | `auth.uid()` — não aceita parâmetro de terceiro | OK |
| EXECUTE | `authenticated` + `service_role`; revogado `anon` | OK |
| Enumeração de terceiros | Impossível via esta RPC (filtro `auth.uid()`) | OK |
| Usuário sem chave | `configured: false` | OK |

### 2.4 Isolamento e ciclo de vida (lógica Edge + 030)

| Cenário | Mecanismo | Avaliação |
|---------|-----------|-----------|
| Leitura ciphertext outro usuário | Só `service_role` + `getActiveCredential(..., userId)` com `userId` do JWT na Edge | OK no desenho |
| Substituição de chave | `upsertUserCredential` atualiza linha ativa ou INSERT | OK |
| Revogação | `revoked_at` + `getActiveCredential` filtra `revoked_at IS NULL` | OK |
| Múltiplas linhas revogadas | Histórico mantido | OK para auditoria; considerar política de retenção futura |

### 2.5 Ressalvas 030

1. Ausência de **FORCE RLS** e de políticas documentadas (dependência total em REVOKE).
2. Não há RPC cliente para upsert — correto para segurança; toda mutação via Edge (depende de deploy seguro).
3. **Não verificado** no Hosted: estado real de GRANTs/RLS após apply (exigir checklist pós-migration em staging).

---

## 3. Auditoria da migration 031

**Arquivo:** `supabase/migrations/031_ai_proxy_rate_limiting.sql`

### 3.1 Tabelas e acesso

| Tabela | PK / isolamento | GRANT | RLS |
|--------|-----------------|-------|-----|
| `ai_proxy_rate_buckets` | `(user_id, operation, bucket_start)` | só `service_role` | ENABLED, sem policies |
| `ai_proxy_inflight` | `user_id` | só `service_role` | ENABLED, sem policies |

Índice `idx_ai_proxy_rate_buckets_updated` — suporta limpeza por `updated_at`.

### 3.2 RPC `ai_proxy_rate_limit_consume`

**Fluxo atômico (evidência L98–175):**

1. Normaliza `p_operation` e rejeita operações fora da allowlist.
2. `INSERT ... ON CONFLICT DO NOTHING` em `ai_proxy_inflight`.
3. `SELECT ... FOR UPDATE` na linha do `p_user_id` — **serializa concorrência por usuário**.
4. Reset de `active_count` se `updated_at` > 5 min stale (L110–115) — mitiga crash da Edge sem `release`.
5. Bloqueia se `active_count >= 3` **antes** de incrementar (L117–123).
6. `active_count + 1` (L125–127).
7. UPSERT bucket por operação + minuto; se `request_count > limite_op`, decrementa inflight e retorna `rate_limit_exceeded`.
8. UPSERT bucket `__global__`; se excede 120/min, decrementa inflight e retorna.
9. `DELETE` buckets com `updated_at` &lt; 3 horas.

| Requisito | Atendido? | Notas |
|-----------|-----------|-------|
| Atomicidade por usuário | Sim | `FOR UPDATE` + UPSERT |
| Limite por operação | Sim | `_ai_proxy_rate_limit_for_operation` |
| Teto global 120/min | Sim | operação `__global__` |
| Máx. 3 simultâneas | Sim | `v_max_inflight := 3` |
| Isolamento A vs B | Sim | chaves primárias por `user_id` |
| Janela temporal | Sim | `date_trunc('minute', clock_timestamp())` |

**Ressalvas consume:**

| ID | Risco | Severidade |
|----|-------|------------|
| R-031-1 | `p_user_id` é parâmetro da RPC; **não há vínculo com JWT dentro do SQL**. Segurança depende de a Edge passar somente `user.id` do JWT e de **não vazar `service_role`**. | Média (padrão Supabase Edge) |
| R-031-2 | Contadores por minuto **não são revertidos** quando a requisição falha após `allowed: true` — comportamento tipo “token bucket consumido”. | Baixa (anti-abuso) |
| R-031-3 | `DELETE` amplo a cada consumo bem-sucedido pode pressionar CPU em pico. | Baixa (staging validar) |
| R-031-4 | Reset stale zera **todo** `active_count` após 5 min — pode liberar slots fantasma mas também mascarar leak lento. | Baixa |

### 3.3 RPC `ai_proxy_rate_limit_release`

```187:200:supabase/migrations/031_ai_proxy_rate_limiting.sql
  UPDATE public.ai_proxy_inflight
  SET active_count = GREATEST(active_count - 1, 0), ...
  WHERE user_id = p_user_id;
```

| Item | Avaliação |
|------|-----------|
| Vínculo à reserva | Por `p_user_id` apenas — **não há token de requisição** | Ressalva: release não prova “mesma requisição”, mas só `service_role` chama |
| Outro usuário | `UPDATE ... WHERE user_id = p_user_id` — caller service_role poderia liberar outro ID (DoS suave) | Mesmo que R-031-1 |
| Idempotência | `GREATEST(..., 0)` — múltiplos releases não ficam negativos | OK |
| Falha Gemini | Edge `finally` chama release se `rateSlotAcquired` (evidência `ai-proxy/index.ts` L259–262) | OK no desenho |
| Edge interrompida | Sem `release` até stale 5 min | Ressalva aceita para staging |

**Gap documentado:** respostas `429` por `!rateResult.allowed` ocorrem **sem** `rateSlotAcquired` — a RPC já trata decremento em rejeição pós-incremento; em `concurrent_limit_exceeded` o incremento nem ocorre. **Consistente.**

### 3.4 Segurança SQL 031

| Item | Status |
|------|--------|
| `SECURITY DEFINER` + `search_path` fixo | OK em ambas RPCs |
| EXECUTE só `service_role` | OK |
| `anon` / `authenticated` revogados | OK |
| `_ai_proxy_rate_limit_for_operation` | REVOKE PUBLIC; uso interno | OK |

---

## 4. Auditoria das Edge Functions

### 4.1 Autenticação e identidade

**`requireAuthenticatedUser`** (`_shared/auth.ts`):

- Exige `Authorization: Bearer`.
- Valida com `supabaseAuth.auth.getUser(token)` — **não confia em body**.

**`ai-proxy` e `ai-byok-credential`:** identidade exclusivamente via JWT; **não há campo `userId` no contrato** aceito para lookup de credencial.

### 4.2 `ai-proxy/index.ts` — checklist

| # | Controle | Evidência | OK? |
|---|----------|-----------|-----|
| 1 | Auth obrigatória | L78 | Sim |
| 2 | Credencial | `getActiveCredential(supabase, user.id)` L82 | Sim |
| 3 | Decrypt só servidor | `byok_credentials.ts` | Sim |
| 4 | Chave nunca na resposta | retornos `text`, `audioBase64`, etc. | Sim |
| 5 | Rate limit antes do Gemini | L123–136 antes de L168 | Sim |
| 6 | Release | `finally` + `rateSlotAcquired` L259–262 | Sim |
| 7 | Timeout upstream | `GEMINI_FETCH_TIMEOUT_MS` 120s | Sim |
| 8 | Limites payload | `assertPromptWithinLimit`, imagem, vídeo | Sim |
| 9 | Model allowlist | `normalizeAndValidateModel` | Sim |
| 10 | Logs | JSON sem prompt/chave; `sanitizeErrorMessage` em erros | Sim |
| 11 | Fail-closed rate RPC | catch → 503 `AI_RATE_LIMIT_UNAVAILABLE` L126–127 | Sim |

**Caminhos sem rate limit (evidência):**

| Caminho | Antes de `consume`? | Risco |
|---------|---------------------|-------|
| `operation === 'live'` | Sim — return 501 L98–108 | Baixo (sem chamada Gemini) |
| `operation === 'video'` | Sim — 501 L111–120 | Baixo |
| `BYOK_NOT_CONFIGURED` | Sim — 403 L84–92 | Baixo |
| Erro auth | Sem consume | OK |

Não há bypass para operações que chamam Gemini (`text`, `vision`, `grounded`, `maps`, `tts`, `image_edit`, `moderate`).

### 4.3 `ai-byok-credential/index.ts`

| Item | Avaliação |
|------|-----------|
| Auth | Obrigatória | OK |
| `status` | RPC `get_ai_credential_status` com JWT do usuário | OK |
| `upsert`/`validate` | Valida chave na API Google antes de persistir | OK |
| Ciphertext | `upsertUserCredential` + `encryptSecret` | OK |
| Rate limit no cadastro | **Ausente** | **Ressalva** — risco de abuso de `validate`/`upsert` (carga na API Google e CPU Edge); considerar rate limit separado em fase pós-staging |

### 4.4 Criptografia (`byok_crypto.ts`)

| Item | Evidência | OK? |
|------|-----------|-----|
| Algoritmo | AES-256-GCM via Web Crypto | Sim |
| IV 12 bytes | `getRandomValues(12)` encrypt; validação length 12 em `getActiveCredential` | Sim |
| Chave mestra | Env `AI_CREDENTIALS_ENCRYPTION_KEY` base64 32 bytes | Sim (deploy) |
| Falha decrypt | Erro genérico `credential_decrypt_failed` | Sim |
| Redação | `sanitizeErrorMessage` remove padrão `AIza...` | Sim |

**Ressalva:** rotação de chave (`encryption_key_version`) está no schema; **não há** rotina automática de re-encrypt no código revisado.

### 4.5 CORS (`cors.ts`)

- `Access-Control-Allow-Origin`: `APP_URL` ou `'*'` se vazio.
- **Ressalva staging:** definir `APP_URL` explícito; evitar `*` em staging com cookies JWT no mesmo site.

---

## 5. Auditoria dos recursos HTTP

| Recurso | Entrada | Saída | Limites | Erros / incompleto |
|---------|---------|-------|---------|-------------------|
| Chat (`text`) | `prompt` | `text` | 120k chars; 60/min | 502 `AI_PROXY_FAILED` |
| Visão | `imageBase64` + mime | `text` | 8M b64; 20/min | 400/413 |
| Moderação | JSON schema | `text` JSON | 40/min | idem |
| TTS | `prompt` + `voiceName` | `audioBase64` | 4k chars; 10/min | **502** se sem áudio (não simula sucesso) |
| Image edit | imagem + prompt | `imageBase64` out | 20/min | **502** se sem imagem |
| Grounded | `prompt` + tool `googleSearch` | `text`, `webResults`, `grounding_status` | 15/min | ver §5.1 |
| Maps | prompt + lat/lng | `text`, `mapsResults`, `grounding_status` | 15/min | ver §5.1 |
| Live | — | 501 `BYOK_LIVE_PENDING` | — | bloqueado |
| Vídeo | — | 501 `BYOK_VIDEO_PENDING` | — | bloqueado |

### 5.1 Grounding e `partial_no_chunks`

**Servidor:** `gemini_rest.ts` define `groundingPartial` quando operação grounded/maps e **zero** chunks web e maps (L188–191). **Porém**, fallback com `webSearchQueries` pode preencher `webResults` com URLs de busca Google genéricas (L66–70) — isso **não** é grounding com citações oficiais, mas **impede** `partial_no_chunks` e pode **parecer** pesquisa fundamentada.

**Cliente:**

- **Chatbot** (`generateGroundedResponse`): repassa `webResults` — UI lista fontes em `ChatbotPopup.tsx`.
- **Assistant** (`assistantService.generateGroundedResponse` L326): **descarta** `webResults` (`webResults: []` fixo).

| ID | Ressalva |
|----|----------|
| R-HTTP-1 | UI chatbot pode exibir links derivados de `webSearchQueries` como “fontes” sem validação de `grounding_status`. |
| R-HTTP-2 | Assistant não expõe fontes — menor risco de UX enganosa, perda de funcionalidade. |
| R-HTTP-3 | Nenhum componente revisado trata `grounding_status: partial_no_chunks` explicitamente na UI. |

**Recomendação staging:** testar manualmente grounded/maps e **não** classificar grounding como “concluído” até validação com chaves reais; opcionalmente exibir aviso quando `grounding_status !== 'ok'`.

### 5.2 TTS e imagem — memória

- Respostas `audioBase64` / `imageBase64` trafegam no JSON Edge → cliente — **risco de memória** em respostas grandes; limites de modelo Google são o teto prático.
- Edge não persiste binários — OK.

---

## 6. Isolamento e rate limiting — plano de testes staging

**Status:** **NÃO APROVADOS** (não executados em ambiente real). Apenas roteiro.

### 6.1 Pré-requisitos

- Staging com migrations **030** e **031** aplicadas.
- Edge `ai-proxy` e `ai-byok-credential` publicadas.
- `AI_CREDENTIALS_ENCRYPTION_KEY` configurado.
- Duas contas de teste **A** e **B** com chaves Gemini distintas (fornecidas pelo time de QA; não registrar no relatório).

### 6.2 Casos de teste

| ID | Caso | Procedimento | Resultado esperado | Evidência a capturar |
|----|------|--------------|-------------------|----------------------|
| ISO-1 | A usa chave A | Conta A: chat BYOK; comparar resposta/cota Google A | Sem uso da chave B | Logs Google / hint `credential_hint` |
| ISO-2 | B usa chave B | Idem para B | Idem | Idem |
| ISO-3 | A não lê credencial B | A: `get_ai_credential_status` e upsert | Só hint próprio | SQL/API response |
| ISO-4 | Proxy sem JWT | POST `ai-proxy` sem Bearer | 401 | HTTP status |
| ISO-5 | A sem BYOK | A sem 030 configurada | 403 `BYOK_NOT_CONFIGURED` | Body JSON |
| RL-1 | 3 concorrentes | A: 3 POST paralelos `text` lentos | 3× 200 | — |
| RL-2 | 4ª concorrente | 4º POST enquanto 3 em voo | 429 `AI_CONCURRENT_LIMIT` + `Retry-After` | Headers |
| RL-3 | Limite operação | A: &gt;60 `text`/min | 429 rate | — |
| RL-4 | Teto global | Mix operações &gt;120/min | 429 global | — |
| RL-5 | RPC ausente | Simular 031 não aplicada | 503 `AI_RATE_LIMIT_UNAVAILABLE` | — |
| RL-6 | Falha Gemini | Forçar modelo inválido pós-consume | 502 + inflight liberado (≤3 após fim) | Query `ai_proxy_inflight` |
| CRED-1 | Revogação | `revoke` + proxy | 403 BYOK | — |
| CRED-2 | Nova chave | upsert nova após revoke | Proxy OK com nova hint | — |

### 6.3 Logout

- Logout no cliente **não** chama `release` automaticamente (sem código revisado para isso) — slots expiram por stale 5 min. **Ressalva** documentada para teste RL-6/stale.

---

## 7. Auditoria de isolamento (desenho)

| Vetor | Mitigação no código | Confiança |
|-------|---------------------|-----------|
| Cliente lê ciphertext | REVOKE + só service_role | Alta (pós-apply) |
| Cliente passa `userId` no proxy | Não usado | Alta |
| service_role vazado | Acesso total BD | Depende ops |
| JWT de A no proxy | `getActiveCredential` só para `user.id` do token | Alta |
| Enumeração de configured | Status só próprio usuário | Alta |

**Isolamento entre chaves Gemini:** garantido **se** Edge sempre usa credencial decryptada do mesmo `user.id` do JWT — **validar em staging (ISO-1/2)**.

---

## 8. Resultados dos testes locais (repositório)

Executado em 2026-12-04 (READ-ONLY, Jest):

| Suíte | Resultado |
|-------|-----------|
| `aiGatewayService.test.ts` | PASS (BYOK_NOT_CONFIGURED, AI_RATE_LIMIT, sucesso) |
| `aiProxyRateLimits.test.ts` | PASS |
| `byokErrors.test.ts` | PASS |
| `byokRedact.test.ts` | PASS |
| `usageLimitPolicy.test.ts` | PASS |
| **Total** | **5 suites, 8 testes PASS** |

**Não executado:** testes integrados §6; `npx tsc --noEmit` global (dívida histórica do projeto).

**Build:** relatado PASS na Fase 047.2-B (`npm run build`); **não reexecutado** nesta fase READ-ONLY (opcional repetir antes do deploy).

---

## 9. Runbook de implantação staging (não executar daqui)

### 9.1 Pré-requisitos

- [ ] Ambiente **staging** Supabase identificado (ref, URL).
- [ ] Backup lógico recente do Postgres staging (painel ou `pg_dump` operacional).
- [ ] Janela de manutenção acordada.
- [ ] Frontend staging apontando para o mesmo projeto Supabase.
- [ ] Lista de regressões billing 010–029 já aplicadas em staging (BYOK depende de auth/users saudável).

### 9.2 Ordem de apply

1. Revisar diff das migrations `030` e `031` em PR dedicado.
2. Aplicar **`030_user_ai_credentials_byok.sql`**.
3. Validar READ-ONLY:
   - `to_regclass('public.user_ai_credentials')`
   - `proname = 'get_ai_credential_status'`
   - GRANT: `authenticated` **sem** SELECT na tabela.
4. Aplicar **`031_ai_proxy_rate_limiting.sql`**.
5. Validar:
   - `proname IN ('ai_proxy_rate_limit_consume','ai_proxy_rate_limit_release')`
   - GRANT EXECUTE só `service_role`.

### 9.3 Secrets (painel Edge — **sem valores no runbook**)

| Secret | Finalidade |
|--------|------------|
| `AI_CREDENTIALS_ENCRYPTION_KEY` | Base64, 32 bytes decodificados |
| `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | Opcional; default `1` |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` | Padrão functions |
| `APP_URL` | Origin do app staging para CORS |

Gerar chave AES: usar ferramenta criptográfica local (`openssl rand -base64 32`); armazenar em cofre; **nunca** commitar.

### 9.4 Publicar Edge Functions

1. Deploy `ai-byok-credential`.
2. Deploy `ai-proxy` (depende de `_shared/*` empacotados).
3. Smoke: OPTIONS + POST com JWT inválido → 401.

### 9.5 Testes pós-deploy

1. Auth: login staging, invoke `get_ai_credential_status` → `configured: false`.
2. Cadastro BYOK conta teste A (`#/configuracoes/ia`).
3. Chat uma mensagem → 200 + texto.
4. Executar matriz §6 (isolamento + rate limit).
5. Revogar + confirmar 403 no proxy.

### 9.6 Critérios de aprovação staging

- [ ] ISO-1 a ISO-5 passam.
- [ ] RL-1 a RL-4 passam (RL-5 opcional em ambiente efêmero sem 031).
- [ ] Nenhum vazamento `AIza` em respostas/logs amostrados.
- [ ] Rollback ensaiado (§10).

### 9.7 Promoção produção (futuro — fora desta fase)

- Repetir runbook em produção somente após **mínimo 1 sprint** estável em staging.
- Live Audio permanece bloqueado até `ai-live-proxy` auditado.

---

## 10. Plano de rollback

| Etapa rollback | Ação |
|----------------|------|
| 1 | Despublicar ou reverter Edge `ai-proxy` / `ai-byok-credential` para versão anterior (se existir). |
| 2 | Frontend: feature flag ou desabilitar rotas BYOK (fallback SEM IA já existente). |
| 3 | Migration **031**: dropar RPCs e tabelas `ai_proxy_*` **somente** se não houver dependência; script inverso preparado antes do apply. |
| 4 | Migration **030**: **não** dropar com usuários já cadastrados sem export; preferir desativar Edge e manter ciphertext. |
| 5 | Restaurar backup Postgres se corrupção ou incidente de criptografia. |
| 6 | Rotacionar `AI_CREDENTIALS_ENCRYPTION_KEY` apenas com plano de re-encrypt (não automatizado hoje). |

---

## 11. Riscos remanescentes

| ID | Risco | Mitigação staging |
|----|-------|-------------------|
| RR-1 | service_role comprometido | Rotação keys, logs, mínimo privilégio |
| RR-2 | Grounding UX enganosa (queries fallback) | Testes + UI `grounding_status` |
| RR-3 | Sem rate limit em `ai-byok-credential` | Monitorar; throttle futuro |
| RR-4 | CORS `*` se `APP_URL` vazio | Configurar `APP_URL` |
| RR-5 | Stale inflight 5 min após crash | Aceitar; monitorar `ai_proxy_inflight` |
| RR-6 | Legado Railway / `openGym-main` | Fora do caminho BYOK; inventário separado |
| RR-7 | Produção sem testes integrados | **Bloquear promoção** |

---

## 12. Resumo das ressalvas obrigatórias antes de produção

1. Executar e documentar testes §6 em staging.
2. Configurar `APP_URL` e secrets.
3. Avaliar `FORCE ROW LEVEL SECURITY` em 030/031.
4. Tratar exibição de grounding (`partial_no_chunks` / links de query).
5. Corrigir ou aceitar `assistantService` sem `webResults`.
6. Live Audio e vídeo permanecem fora do escopo BYOK staging.

---

## 13. Referências de código (evidências)

| Artefato | Caminho |
|----------|---------|
| Migration credenciais | `supabase/migrations/030_user_ai_credentials_byok.sql` |
| Migration rate limit | `supabase/migrations/031_ai_proxy_rate_limiting.sql` |
| Proxy | `supabase/functions/ai-proxy/index.ts` |
| Credencial | `supabase/functions/ai-byok-credential/index.ts` |
| Auth JWT | `supabase/functions/_shared/auth.ts` |
| Gateway cliente | `services/aiGatewayService.ts` |

---

**Assinatura da fase:** auditoria READ-ONLY concluída. Próximo passo operacional: **implantação staging** conforme §9, sem presunção de estado no Hosted.