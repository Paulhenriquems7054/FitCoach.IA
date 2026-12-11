# AGENTS.md — FitCoach.IA

Guia para agentes de IA (e desenvolvedores) que trabalham neste repositório. Leia antes de alterar código, SQL ou deploy.

---

## 1. O que o sistema faz (em linguagem simples)

**FitCoach.IA** é um app web de **treino e bem-estar** com **inteligência artificial** (principalmente Google Gemini). O usuário pode:

- Conversar com coach de treino (texto e voz), gerar e acompanhar planos de treino/wellness, desafios, calendário, relatórios e biblioteca de exercícios.
- Operar como **pessoa física (B2C)**, **academia (B2B)** ou **papel interno** (admin da academia, aluno vinculado, desenvolvedor).

**Monetização e acesso:**

- Planos e **recargas** (voz, turbo, passe livre) via **Cakto** e, em partes do código, **Stripe**.
- **Academias** compram pacote com licenças; alunos ativam com **código de academia** (não devem ver o código mestre no cliente).
- **Limites de IA** (texto, imagem, voz) por plano, trial ou cotas da academia; consumo deve ser validado no **backend** (RPC/trigger), não só no frontend.

**Onde ficam os dados:**

- Muito conteúdo do dia a dia (planos, histórico, preferências) usa **IndexedDB no navegador** (`databaseService`).
- **Supabase** guarda auth, perfil `users`, assinaturas, pagamentos, recargas, vínculos academia–aluno e auditoria de webhooks.

---

## 2. Tecnologias e como rodar

| Camada | Tecnologia |
|--------|------------|
| Frontend | React 19, TypeScript, Vite 5, Tailwind CSS 3 |
| IA | `@google/genai` (Gemini); serviços em `services/geminiService.ts`, `chatbot/`, `services/assistantService.ts` |
| Backend / dados | Supabase (Auth, Postgres, RLS, RPC, Edge Functions) |
| Pagamentos | Cakto (webhook `cakto-webhook`), Stripe (checkout + `stripe-webhook`) |
| Testes | Jest + ts-jest (`services/__tests__/` é o foco confiável para billing/academias) |
| Opcional | Express (`server/gym-server.js`, `npm run server`), Socket.io em partes do ecossistema |

### Rodar localmente (Windows / geral)

1. `npm install`
2. Copiar `env.example` → **`.env.local`** na raiz e preencher:
   - `VITE_GEMINI_API_KEY`
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
3. `npm run dev` (ou `npm run dev:start`) → http://localhost:3000
4. Build: `npm run build` | Testes: `npm test` (preferir suítes em `services/__tests__/`)

**Supabase Edge Functions** (deploy separado, não sobe com Vite): pasta `supabase/functions/`. Secrets no painel Supabase (`CAKTO_WEBHOOK_SECRET`, service role, etc.).

Documentação operacional importante: `docs/CONFIGURAR_SUPABASE.md`, `docs/MIGRATIONS_BILLING_ORDER.md`, `README.md`.

---

## 3. Estrutura de pastas

| Pasta / arquivo | Conteúdo |
|-----------------|----------|
| `App.tsx` | Entrada da app: roteamento por **hash** (`#/rota`), guards de login/trial, lazy load de páginas |
| `pages/` | Telas (uma rota por arquivo, em geral) |
| `components/` | UI reutilizável, `layout/` (Header, Sidebar, Layout), chatbot embutido |
| `chatbot/` | Assistente de treino (popup, serviços Gemini dedicados) |
| `context/` | `UserContext`, tema, i18n, device |
| `hooks/` | Router (`useRouter`), permissões, premium, auto-logout, etc. |
| `services/` | **Camada de negócio** (~90 módulos): Supabase, billing, limites IA, academias, treinos |
| `utils/` | Helpers (logger, developer, billing security, webhooks) |
| `types/` | Tipos TypeScript do domínio `User`, etc. |
| `constants/` | URLs de vendas, API config |
| `supabase/migrations/` | SQL versionado (**010–016** billing/academias/consumo; baselines **009b**, **012b**) |
| `supabase/functions/` | Edge Functions (webhooks, checkout, e-mail) |
| `docs/` | Guias extensos (muitos legados); preferir `MIGRATIONS_BILLING_ORDER.md` e relatórios Fase 018 para segurança |
| `tests/` | Testes diversos (parte com problemas de ambiente React) |
| `server/` | Servidor Express opcional para academia/API local |
| `public/` | Assets estáticos, ícones, GIFs (CDN opcional via `VITE_GIF_CDN_URL`) |

**Fluxo típico de uma feature:** `pages/*` → `services/*` → Supabase RPC/tabelas ou IndexedDB + chamada Gemini em `services/geminiService` / `assistantService`.

---

## 4. Principais telas e como se conectam

Roteamento em `App.tsx` (hash). Exemplos:

| Rota (hash) | Página | Função |
|-------------|--------|--------|
| `/` ou `/home` | `HomePage` | Hub do usuário (varia por papel: admin, B2C, aluno) |
| `/login` | `LoginPage` | Auth Supabase + perfil `users` |
| `/premium`, `/plans`, `/billing`, `/change-plan` | Comercial / assinatura |
| `/activation`, `/activation-success` | Códigos academia / master / B2B |
| `/gym-admin`, `/student-management` | Admin da academia |
| `/admin-dashboard`, `/permissions` | Administração interna |
| `/analysis` | Análise de progresso (treino) |
| `/wellness`, `/treinos-pre-configurados`, `/trainer-workout` | Planos e treinos |
| `/student-ai-plans` | Planos IA para alunos |

**Layout global** (`components/layout/Layout.tsx`):

- Sidebar + Header, assistente **`TrainingCoachAssistant`**, checagens `AccessBlockChecker`, `TrialExpiredChecker`, paywall de trial IA.
- Chama `subscriptionService`, `aiAccessService`, `getAccountType` para decidir o que o usuário vê.

**IA no uso real:**

1. UI chama serviço de acesso (`novoAiAccessService`, `usageLimitService`, `trialAccessService`).
2. Se permitido, chama Gemini (`geminiService` / chatbot).
3. Após sucesso, **consumo** via `consumirUsoAposChamada` → `academiaLimitsService` ou RPCs B2C (`consume_b2c_*` após migration 016).

**Pagamentos:**

- Checkout: `stripeCheckoutService` → Edge `create-checkout-session` / Cakto links em planos.
- Confirmação: Edge `cakto-webhook` / `stripe-webhook` (service role) atualizam `users`, `recharges`, `user_subscriptions`, `academy_subscriptions`, etc.
- Cliente não deve “ativar” pagamento sozinho: `billingSecurity.assertNoClientPaidActivation`.

---

## 5. Banco de dados: tabelas principais e relações

Postgres no **Supabase** (schema evoluiu com scripts legados + migrations numeradas). Visão lógica:

```
auth.users ──┬── public.users (perfil, plan_type, limites voz/texto, uso_* academia)
             ├── user_subscriptions ── subscription_plans
             ├── recharges (turbo, voice_bank, pass_libre…)
             ├── payments / invoices (histórico)
             │
             ├── academy_subscriptions (B2B academia: activation_code, max_licenses)
             │        ▲
             │        └── student_academy_links (aluno ↔ assinatura academia)
             │
             ├── companies + company_licenses (modelo master code / licenças)
             ├── b2b_codes (códigos B2B emitidos pós-pagamento)
             └── cakto_webhooks (idempotência eventos Cakto)

app_plans — catálogo slug/checkout (mapeamento Cakto; usado em RPCs de academia)
companies — academias (limites texto/imagem/voz por plano legado em `companies`)
```

**RLS e RPCs críticas (não contornar no frontend):**

- Ativação academia: `preview_academy_activation_code`, `redeem_academy_activation_code`, `get_student_academy_access` (013/014).
- Billing: `apply_paid_recharge`, `redeem_master_code`, `issue_b2b_code` (011/012, service_role onde aplicável).
- Consumo: `academy_consume_usage`, `consume_b2c_voice_seconds`, `consume_b2c_text_message` (016).

**Trigger `protect_users_billing_columns` (012/016):** bloqueia UPDATE direto do cliente em colunas de assinatura, créditos e contadores; mutações só via RPC com `app.trusted_billing_mutation`.

**Ordem de migrations billing/academias:** ver `docs/MIGRATIONS_BILLING_ORDER.md` (inclui baselines **009b** `b2b_codes`, **012b** tabelas academia se o banco estava vazio).

Detalhe de campos: `O_QUE_SUPABASE_ARMAZENA.md` (pode divergir levemente de nomes legados `app_plans` vs `subscription_plans` — tratar ambos no código).

---

## 6. Padrões de código e layout

**TypeScript / React**

- Componentes funcionais; páginas pesadas com `lazy()` em `App.tsx`.
- Serviços como módulos em `services/` (não colocar lógica de negócio grossa dentro de componentes).
- `getSupabaseClient()` / `authService` centralizados em `supabaseService.ts`.
- Logs via `utils/logger`; desenvolvedor bypass em `utils/developerUtils`.
- Imports dinâmicos frequentes para reduzir bundle.

**UI / layout**

- **Tailwind** + dark mode `class` no `html`.
- Cores primárias com variáveis CSS `--gym-primary` (`GymBrandingProvider`).
- Componentes base: `components/ui/` (`Button`, `Card`, `Modal`, `Toast`, `Skeleton`).
- Textos: `I18nContext` / `useI18n`.
- Mobile: classes `device-mobile` etc. aplicadas em `App.tsx`.

**Segurança / billing (padrão desejado)**

- Autoridade no **Postgres** (RLS + RPC `SECURITY DEFINER` + trigger), não confiar só no browser.
- Cliente chama `.rpc()`, não `.update()` em colunas protegidas de `users`.
- Webhooks: validação de segredo (timing-safe no Cakto), idempotência por `transactionId`.

**Testes**

- Mockar `supabaseService` em testes de serviço.
- `npm test` completo pode falhar em testes React (`React.act`); suítes em `services/__tests__/` são a referência para billing/academias.

---

## 7. Pontos frágeis — mexer com cuidado

1. **Migrations Supabase (010–016)**  
   Ordem fixa; baselines se faltar tabela. Nunca aplicar no Hosted sem staging. Não remover o trigger `protect_users_billing_columns` para “facilitar” consumo.

2. **`users` — colunas de billing e uso**  
   `subscription_status`, `voice_*`, `text_msg_count_*`, `uso_texto`, `saldo_voz_extra`, etc. Alterações só via RPC/trusted mutation ou service role em webhooks.

3. **`activation_code` e academias (013–015)**  
   Cliente não deve ter SELECT em `academy_subscriptions` nem em `student_academy_links.activation_code`. Use `academyAccessService` / `get_student_academy_access`.

4. **Webhooks Cakto / Stripe**  
   Contrato com provedor externo; mudar payload, logs ou idempotência sem documentar. Secrets só no painel Supabase.

5. **`usageLimitService.checkVoiceUsage` fail-open**  
   Em erros técnicos ainda pode liberar uso; corrigir com cuidado para não bloquear produção inteira.

6. **Duplicidade de modelos**  
   Coexistem `subscription_plans` + `app_plans`, `companies` vs `academy_subscriptions`, Gemini em `services/` e `chatbot/services/`. Mudanças em um fluxo podem não afetar o outro.

7. **IndexedDB vs Supabase**  
   `databaseService` pode dessincronizar do perfil cloud; login/sync em `UserContext` / `LoginPage` são sensíveis.

8. **Typecheck global**  
   `tsc --noEmit` falha por dívida antiga em vários arquivos; não assumir que “build passou” = tipos limpos.

9. **Edge `send-email`**  
   Sem consumidores no app TS atual; endurecida para não virar spam relay. Descontinuar só após checar painel/integrações.

10. **Documentação em `docs/`**  
    Muitos SQLs e guias legados; **não** tratar todos como verdade única. Priorizar `supabase/migrations/*.sql` e `MIGRATIONS_BILLING_ORDER.md`.

---

## Checklist rápido para agentes

- [ ] Li `docs/MIGRATIONS_BILLING_ORDER.md` antes de SQL novo?
- [ ] Billing/consumo vai por RPC, não UPDATE em `users`?
- [ ] Academia: sem expor `activation_code` no cliente?
- [ ] Webhook: idempotência e sem logar PII completo?
- [ ] `npm run build` + testes em `services/__tests__/` relevantes?
- [ ] Não commitar `.env.local` nem secrets?

Este arquivo é **documentação**; não substitui auditoria de RLS/GRANTs no banco real em staging.