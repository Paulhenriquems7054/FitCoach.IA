# IA-A.5.6.10 — G2.1 Implementação local (Publishable/Secret Keys)

**Data:** 2026-12-16  
**Projeto:** `dbugchiwqwnrnnnsszel`  
**Escopo:** código local + testes; **sem** deploy, Hosted, Vercel, cron Hosted, commit/push.

## A. Arquivos criados / modificados (G2.1)

| Arquivo | Ação |
|---------|------|
| `supabase/functions/_shared/supabase_keys_parse.ts` | Criado — parse JSON + flag legacy |
| `supabase/functions/_shared/supabase_keys.ts` | Criado — resolve publishable/secret |
| `supabase/functions/_shared/supabase_js.ts` | Criado — pin `supabase-js@2.86.2` |
| `supabase/functions/_shared/auth.ts` | Modificado — usa novas chaves |
| `supabase/functions/_shared/student_ai_gate.ts` | Import pin |
| `supabase/functions/_shared/ai_proxy_rate.ts` | Import pin |
| `supabase/functions/_shared/byok_credentials.ts` | Import pin |
| `supabase/functions/cakto-webhook/index.ts` | `createServiceClient()` por request |
| `supabase/functions/stripe-webhook/index.ts` | `createServiceClient()` |
| `supabase/functions/check-subscription-renewals/index.ts` | `createServiceClient()` |
| `supabase/functions/send-email/index.ts` | Só `x-internal-email-secret` |
| `supabase/config.toml` | Criado — `verify_jwt` por função (deploy G2.2) |
| `services/supabaseService.ts` | `VITE_SUPABASE_PUBLISHABLE_KEY` opcional |
| `vite-env.d.ts`, `env.example` | Documentação vars |
| `services/__tests__/supabase_keys_parse.test.ts` | Testes parse |
| `jest.config.js` | Root `_shared` |

## B. Alterações por função

| Função | Mudança |
|--------|---------|
| ai-proxy | Indireta via `_shared/auth` |
| ai-byok-credential | Idem |
| platform-provision-gym-admin | Idem |
| create-checkout-session | Idem |
| get-checkout-session | Idem |
| cakto-webhook | Admin via `createServiceClient()` |
| stripe-webhook | Idem |
| check-subscription-renewals | Idem; **Bearer RENEWAL_CHECK_TOKEN** inalterado |
| send-email | Removido Bearer==SR; só header interno |

## C. Variáveis e contratos

### Edge (injetadas + custom)

| Variável | Uso |
|----------|-----|
| `SUPABASE_PUBLISHABLE_KEYS` | JSON `{"default":"sb_publishable_…"}` → cliente usuário |
| `SUPABASE_SECRET_KEYS` | JSON `{"default":"sb_secret_…"}` → cliente admin |
| `ALLOW_LEGACY_SUPABASE_API_KEYS` | `true` só migração; **default off** |
| `SUPABASE_ANON_KEY` / `SUPABASE_SERVICE_ROLE_KEY` | Só com flag legacy |
| `RENEWAL_CHECK_TOKEN` | Cron Bearer (sem alteração) |
| `SEND_EMAIL_INTERNAL_SECRET` | Único auth `send-email` |

### Frontend (Vercel / .env.local — cutover G2.2)

| Variável | Uso |
|----------|-----|
| `VITE_SUPABASE_PUBLISHABLE_KEY` | Preferencial pós-cutover |
| `VITE_SUPABASE_ANON_KEY` | Fallback até renomear |

### Cron futuro (Hosted G2.2 — não alterado aqui)

- Header `apikey`: secret key do projeto.
- Header `Authorization`: `Bearer <RENEWAL_CHECK_TOKEN>`.
- `verify_jwt = false` (`config.toml`).

## D. Matriz `verify_jwt` (config.toml — aplicar no deploy)

| Função | verify_jwt |
|--------|------------|
| ai-proxy, ai-byok-credential, platform-provision-gym-admin, create-checkout-session, get-checkout-session | `true` |
| cakto-webhook, stripe-webhook, check-subscription-renewals, send-email | `false` |

## E. Ordem de deploy futura (G2.2)

1. Deploy Edge com código G2.1 + secrets modernos no Hosted.  
2. Smoke webhooks / BYOK / checkout / renewals.  
3. Vercel publishable.  
4. Ajustar cron Hosted (apikey + Bearer renewal).  
5. Desativar legacy keys (não nesta fase).  

## F. Rollback (sem credencial comprometida)

- Redeploy binário anterior **mantendo** secret key nova no ambiente.  
- **Não** reativar SR do Git.  

## G. JWT Signing Keys (fase C)

Independente de G2.1; planejar após desativação legacy API keys.

## H. Checklist G2.2 (Hosted)

- [ ] Confirmar `SUPABASE_*_KEYS` injetados nas Edges  
- [ ] `supabase functions deploy` com `config.toml`  
- [ ] Vercel `VITE_SUPABASE_PUBLISHABLE_KEY`  
- [ ] Cron pg_net headers  
- [ ] Smoke produção  
- [ ] Desativar legacy keys  

**Concluir G2.1 não autoriza G2.2.**

## I. Testes executados (G2.1)

| Comando | Resultado |
|---------|-----------|
| `npm test -- --testPathPattern=supabase_keys_parse` | **PASS** (6 casos) |
| `npm test` (suíte completa) | **2 falhas pré-existentes** (`promotionalRemoved`, `Button.test`); **380 pass** |
| `npm run build` | **PASS** (~1m52s) |
| Edge Functions no Deno / `supabase functions serve` | **Não executado** nesta fase |
| Typecheck global `tsc --noEmit` | **Não executado** (dívida histórica no repo) |

## J. Riscos residuais

- Hosted ainda usa legacy até deploy G2.2 e `ALLOW_LEGACY_SUPABASE_API_KEYS` só para janela local de teste.  
- Chamadores `send-email` com Bearer SR deixarão de autenticar (intencional); confirmar H8 antes do deploy.  
- `config.toml` só aplica com deploy CLI linkado.  
- Pin esm.sh depende de disponibilidade do CDN na build Edge.

## K. Compatibilidade Hosted

**Não testada** — sem deploy nesta fase.