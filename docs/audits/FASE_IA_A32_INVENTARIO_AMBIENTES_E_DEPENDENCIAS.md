# FASE IA-A.3.2 — Inventário de ambientes e dependências (READ-ONLY)

**Data:** 2025-12-08  
**Escopo:** Somente artefatos locais do repositório. **Não** leitura de `.env` / `.env.local`.  
**Produção documentada:** `dbugchiwqwnrnnnsszel` — **único** Hosted operacional; **não** staging.

---

## 1. Stack e ferramentas

| Camada | Tecnologia | Evidência |
|--------|------------|-----------|
| Frontend | React 19, TypeScript, Vite 5, Tailwind 3 | `package.json`, `vite.config.ts` |
| Cliente Supabase | `@supabase/supabase-js` | `package.json` |
| IA no app | Edge `ai-proxy` + BYOK; `@google/genai` residual em chatbot | `services/aiGatewayService.ts`, `env.example` |
| Testes | Jest + ts-jest | `package.json`, `services/__tests__/` |
| Deploy frontend | Vercel (`vercel.json`) | build `dist`, SPA rewrites |
| Edge | Deno (`supabase/functions/*/index.ts`) | pasta `supabase/functions/` |
| Supabase CLI | Metadado local `supabase/.temp/project-ref` → ref produção | **não** prova link ativo |
| `supabase/config.toml` | **Ausente** no repositório | deploy/link depende de fluxo manual Dashboard/CLI |

---

## 2. Referências ao project ref de produção

| Local | Tipo | Risco |
|-------|------|-------|
| `docs/*`, `supabase/*.md`, `*.ps1`, `*.sql` (exemplos) | URL/ref `dbugchiwqwnrnnnsszel` | **P2** — operador pode copiar URL de prod em staging |
| `supabase/.temp/project-ref` | Ref produção | **P2** — `supabase link` local aponta prod |
| `supabase/.temp/pooler-url` | Host pooler (região **us-east-2** no hostname) | **INFO** — região provável; confirmar no Dashboard |
| `SOLUCAO_DEFINITIVA_ENV.md`, `.env.local.backup` | Exemplos com URL prod | **P2** — não usar como template staging |
| Código `*.ts` / `*.tsx` / `*.json` (app) | **Nenhuma** ref hardcoded | **OK** — URL só via `VITE_SUPABASE_*` |

Refs legados em docs (finalidade **não confirmada**): `naywfhxyjlfzqhmcklzd`, `hflwyatppivyncocllnu` (`FASE_023_STAGING_CANDIDATE_REVIEW.md`).

---

## 3. Variáveis de ambiente (nomes e função — sem valores)

### 3.1 Frontend (Vite — `env.example` + uso no código)

| Variável | Obrigatória | Função |
|----------|-------------|--------|
| `VITE_SUPABASE_URL` | Sim | URL do projeto Supabase do build |
| `VITE_SUPABASE_ANON_KEY` | Sim | Chave anon pública |
| `VITE_ALLOW_DEMO_USER_SEED` | Não | Permite seed demo fora de localhost (bloqueado contra `*.supabase.co` por padrão) |
| `VITE_AI_BACKEND_URL` | Não | Proxy/backend opcional (`vite.config.ts`, `aiUsageService.ts`) |
| `VITE_GIF_CDN_URL` | Não | CDN de GIFs |
| `VITE_GIF_TRY_CDN_FIRST` | Não | Priorizar CDN em prod |
| `VITE_OPENGYM_MEDIA_*` | Não | Mídia openGym |
| `VITE_USAGE_LIMIT_RELAXED` | Não | Dev: fail-open em erros de limite de voz |
| `VITE_CAKTO_API_KEY` / `VITE_CAKTO_API_URL` | Não | Cliente Cakto (se usado) |
| `VITE_SENTRY_DSN` | Não | Sentry (stub em `utils/errorTracking.ts`) |
| `VITE_ANALYTICS_ID` | Nó | Analytics (stub) |
| `VITE_GEMINI_API_KEY` | **Removida** | `vite.config.ts` força string vazia; **não reintroduzir** |

Central: `services/supabaseService.ts` — falha explícita se `VITE_SUPABASE_*` ausentes.

### 3.2 Edge Functions (Dashboard → Secrets; `env.example` L90–99)

| Secret | Funções típicas | Notas staging |
|--------|-----------------|---------------|
| `SUPABASE_URL` | Todas (inj. automática + `_shared/auth.ts`) | Projeto staging |
| `SUPABASE_SERVICE_ROLE_KEY` | Webhooks, BYOK, cron | **Independente** da produção |
| `SUPABASE_ANON_KEY` | `create-checkout-session`, `get-checkout-session`, auth JWT | Staging anon |
| `AI_CREDENTIALS_ENCRYPTION_KEY` | `ai-proxy`, `ai-byok-credential` | **Nova chave** 32 bytes base64; não copiar prod |
| `AI_CREDENTIALS_ENCRYPTION_KEY_VERSION` | BYOK crypto | Pode ser `1` em staging |
| `APP_URL` | CORS (`_shared/cors.ts`), checkout URLs | URL do **frontend staging** |
| `CAKTO_WEBHOOK_SECRET` | `cakto-webhook` | Secret de **teste** ou omitir deploy |
| `STRIPE_SECRET_KEY` / `STRIPE_WEBHOOK_SECRET` | Stripe | Chaves **test mode** ou não deployar |
| `RENEWAL_CHECK_TOKEN` | `check-subscription-renewals` | Token **novo** staging |
| `RESEND_API_KEY` / `SENDGRID_API_KEY` / `EMAIL_FROM` | E-mail | Sandbox ou desligado |
| `SEND_EMAIL_INTERNAL_SECRET` | `send-email` | Staging isolado |

**Gemini:** não há secret global de API Gemini nas Edges BYOK — chave fica criptografada por usuário após upsert.

---

## 4. Integrações externas

| Integração | Onde | Staging recomendado |
|------------|------|---------------------|
| Supabase Auth + Postgres | Core | Projeto **novo** |
| Gemini API | Edge `ai-proxy` (chave do titular) | Mock em testes; chaves **teste** opcionais |
| Cakto | `cakto-webhook`, docs com URL prod | **Não** apontar webhooks Cakto para staging sem projeto de pagamento teste |
| Stripe | `stripe-webhook`, checkout Edges | Modo teste + endpoint staging |
| Resend/SendGrid | E-mail | Sandbox |
| Vercel | `vercel.json`, `DEPLOY_VERCEL.md` | Env **Preview** / branch `staging` separado de **Production** |
| Express opcional | `npm run server`, `server/gym-server.js` | Local apenas |
| Sentry | `utils/errorTracking.ts` | DSN staging separado ou vazio |

---

## 5. CORS e redirects

| Componente | Comportamento | Staging |
|------------|---------------|---------|
| Edge `_shared/cors.ts` | `Access-Control-Allow-Origin` = `APP_URL` ou `*` se vazio | Definir `APP_URL` = origem staging |
| Supabase Auth | Dashboard: Site URL + Redirect URLs | Incluir `http://localhost:3000`, preview Vercel, domínio staging |
| `create-checkout-session` | `success_url` / `cancel_url` com `APP_URL` | Mesmo host staging |
| Vercel | Headers em `vercel.json` (não Supabase) | Subdomínio dedicado reduz erro humano |

---

## 6. Serviços que dependem de Supabase (amostra representativa)

| Módulo | Uso |
|--------|-----|
| `supabaseService.ts` | Cliente único |
| `authService` / `UserContext` | Sessão e perfil `users` |
| `subscriptionService`, billing, `usageLimitService`, `academiaLimitsService` | Planos e consumo |
| `academyAccessService` | RPC academia |
| `byokCredentialService`, `studentAiConsentService`, `invokeAiWithPolicy`, `aiGatewayService` | BYOK + consent + proxy |
| `stripeCheckoutService` | Edge checkout |
| Páginas `LoginPage`, `AiCredentialsPage` | Auth + BYOK UI |

IA individual: fluxo **`invokeAiWithPolicy` → `aiGatewayService` → `functions.invoke('ai-proxy')`**; credenciais via **`ai-byok-credential`**.

---

## 7. Edge Functions — inventário

| Slug | JWT usuário | service_role | Secrets críticos | Necessário para BYOK |
|------|-------------|--------------|------------------|----------------------|
| `ai-proxy` | Sim | Sim (rate + credencial) | `AI_CREDENTIALS_ENCRYPTION_KEY` | **Sim** |
| `ai-byok-credential` | Sim | Sim | Idem | **Sim** |
| `cakto-webhook` | Não (secret header) | Sim | `CAKTO_WEBHOOK_SECRET` | Não (billing) |
| `stripe-webhook` | Não | Sim | `STRIPE_WEBHOOK_SECRET` | Não |
| `create-checkout-session` | Sim | Parcial | `STRIPE_SECRET_KEY`, `SUPABASE_ANON_KEY` | Não |
| `get-checkout-session` | Sim | — | Stripe + anon | Não |
| `check-subscription-renewals` | Token bearer | Sim | `RENEWAL_CHECK_TOKEN` | Não |
| `platform-provision-gym-admin` | Sim | Sim | Padrão Supabase | Multi-tenant ops |
| `send-email` | Interno | Sim | `SEND_EMAIL_INTERNAL_SECRET` | Não |

Shared BYOK: `_shared/student_ai_gate.ts`, `byok_credentials.ts`, `byok_crypto.ts`, `ai_proxy_rate.ts`.

**JWT:** `requireAuthenticatedUser` em `ai-proxy` e `ai-byok-credential` — verify via anon key + Authorization header.

---

## 8. Migrations locais — contagem e ordem

**Total:** 58 arquivos em `supabase/migrations/`.

**Ordem canônica billing / multi-tenant / BYOK:** `docs/MIGRATIONS_BILLING_ORDER.md` (001–049 + baselines **009b**, **012b** + **030–052**).

**Situação local (todas):** arquivo presente no repositório; **aplicação no Hosted não comprovada** nesta fase (produção tratada como legado; histórico A2.1: BYOK ausente em projeto consultado).

### 8.1 Matriz — sequência BYOK (foco IA-A.3.2)

| Migration | Finalidade | Dependências principais | Risco apply | Situação local |
|-----------|------------|-------------------------|-------------|----------------|
| **030** | Tabela `user_ai_credentials`, RLS deny cliente, `get_ai_credential_status` | `auth.users` | **Médio** — dados sensíveis; só service_role na tabela | Repo OK |
| **031** | `ai_proxy_rate_buckets`, `ai_proxy_inflight`, consume/release rate | 030, `auth.users` | **Baixo** — tabelas técnicas | Repo OK |
| **050** | Consentimento IA aluno, events, gates, `assert_student_ai_individual_access`, extensão rate BYOK | 030, **017** (`platform_admin_roles`) | **Médio** — RPCs SECURITY DEFINER | Repo OK |
| **051** | BYOK em `consume` sem inflight global incorreto; `assert_student_ai_individual_profile_only`; REVOKE gate interno; bloqueio `developer` | 031, 050 | **Alto** se 050 sem 051 — rate/consume divergente do código Edges | Repo OK |
| **052** | `set_student_ai_individual_consent`: opt-in com gate; **opt-out só titular** | 050, 051 | **Alto** se 051 sem 052 — revogação bloqueada (A27-P1-01) | Repo OK |

### 8.2 Matriz — pacote completo (resumo por faixa)

| Faixa | Arquivos | Finalidade | Risco geral |
|-------|----------|------------|-------------|
| 001–009 | 9 | Billing/planos legado, workouts, triggers perfil | **Alto** em DB já populado — colidir com estado prod |
| 009b, 010–016 | + baselines | Segurança billing, academia, consumo | **Alto** — triggers em `users` |
| 017–021 | 7 | Platform admin, cupons | **Médio–Alto** — DROP policies/triggers em 020b |
| 022–024 | 5 | Join code, deprecação RPC 013 | **Médio** |
| 025–025b | 2 | Multi-tenant usage, **DROP** funções consumo legado | **Alto** — breaking RPC |
| 026–029 | 4 | Provision/join slug, master claim | **Médio** |
| 030–031 | 2 | BYOK + rate | Ver 8.1 |
| 032 | 1 | Trigger billing JSONB-safe | **Médio** — depende schema `users` |
| 033–041 | 9 | Bootstrap, redeem master tolerante | **Médio** |
| 042–049 | 8 | Hardening redeem/schema misto | **Médio** |
| 050–052 | 3 | Consent + correções IA | Ver 8.1 |

### 8.3 Padrões técnicos (auditoria migrations)

| Tema | Achado no repo |
|------|----------------|
| `CREATE OR REPLACE` | Funções BYOK/consent (030–052) |
| `SECURITY DEFINER` | RPCs BYOK, consent, rate consume |
| `search_path` | `pg_catalog, public` nas funções BYOK (030+) |
| Grants | REVOKE PUBLIC/anon/authenticated em tabelas BYOK; EXECUTE granular em RPCs |
| RLS | ENABLE + sem policies cliente em credenciais/rate (acesso via RPC/Edge) |
| Destrutivo | Diversos `DROP POLICY`/`DROP FUNCTION` (010, 018, 020b, 025); **staging greenfield** mais seguro que replay parcial em cópia prod |
| Idempotência | `IF NOT EXISTS` em tabelas BYOK; funções substituíveis |
| Operações DML em migration | `DELETE` buckets antigos em 031/051 (manutenção rate) — não afeta PII principal |

---

## 9. Testes locais BYOK / consent (sem Gemini real)

| Arquivo | Foco |
|---------|------|
| `studentAiPolicy.test.ts` | Política perfil / erros |
| `studentAiHardening.test.ts` | Gates |
| `studentAiA26Regression.test.ts` | Pós-051 |
| `studentAiA28Teardown.test.ts` | Opt-out/revoke; inspeção Edge revoke |
| `aiGatewayService.test.ts` | Invoke `ai-proxy` mockado |
| `byokRedact.test.ts`, `byokErrors.test.ts` | Redação / erros |

**Plano staging:** estender cenários E2E com **mock** de `supabase.functions.invoke` e **sem** `VITE_GEMINI_API_KEY`; validar matriz de papéis (§6 do prompt IA-A.3.2) via contas **sintéticas** no Auth staging.

---

## 10. Documentação de ambientes relacionada

| Documento | Relevância |
|-----------|------------|
| `FASE_023_STAGING_IDENTIFICATION.md` | Staging **não** preenchido; produção registrada |
| `FASE_023_C1_3_BLOQUEIO_PRODUCAO.md` | Proibição usar prod como staging |
| `FASE_IA_A31_*` | SQL read-only pós-criação staging |
| `MIGRATIONS_BILLING_ORDER.md` | Ordem apply |
| `AGENTS.md` | Governança geral |
| `DEPLOY_VERCEL.md` | **Parcialmente desatualizado** (menciona Gemini global) vs `env.example` BYOK |

---

## 11. Declaração de escopo

- Evidência: **repositório local** e documentação versionada.  
- **Não** evidência Hosted atual (exceto referências históricas citadas em outros relatórios).  
- **Não** leitura de `.env` / `.env.local`.

*Inventário IA-A.3.2 — somente leitura.*