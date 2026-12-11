# FASE A43.2 — Matriz de dependências (cadastro / `public.users`)

**Modo:** READ-ONLY (planejamento)  
**Hosted:** evidências A43.1  
**Repo:** `D:\FitCoach.IA-main`

Legenda status: **Ativo** | **Legado** | **Hosted-only** | **PENDENTE** (existência Hosted)  
Impacto REVOKE/INSERT: **Nenhum** | **Baixo** | **Médio** | **Alto** | **Crítico**

---

## 1. Funções SQL de alto risco

| Função | Chamadores TS/Edge | Scripts/migrations | Hosted EXECUTE | Status | REVOKE Onda 1 | Impacto nova proteção INSERT |
|--------|-------------------|-------------------|----------------|--------|---------------|------------------------------|
| `create_auth_user(text,text,jsonb)` | **Nenhum** | `create_default_users_complete.sql`; não em migrations numeradas | PUBLIC, anon, auth | Hosted-only ops | **Crítico** neutralizar | Nenhum direto; remove bypass Auth |
| `insert_user_profile_after_signup(...)` | **Nenhum** | `006` CREATE; `007` DROP local | PUBLIC, anon, auth | **Ativo Hosted / legado repo** | **Crítico** neutralizar | Elimina bypass RLS paralelo ao trigger |

---

## 2. Cadastro e perfil automático

| Função | Chamadores | Migration | Hosted | Status | REVOKE | Impacto Onda 2 |
|--------|------------|-----------|--------|--------|--------|----------------|
| `handle_new_user()` | Trigger only (ideal); EXECUTE amplo no Hosted | `007`, `018` | Trigger auth + EXECUTE PUBLIC* | **Ativo** | Opcional REVOKE EXECUTE (superfície) | **Alto** — exige GUC `auth_profile_provision` antes de trigger INSERT |
| `assert_users_self_service_insert(users)` | Nenhum (só trigger) | `018` | **Ausente** | **NL Hosted** | N/A | **Crítico** — criar antes de trigger INSERT |
| `protect_users_billing_columns()` | Trigger | `010`→`046` | Corpo ~046; gatilho só UPDATE | **Ativo** | Não | **Alto** — recriar gatilho INSERT OR UPDATE |
| `update_own_profile(jsonb)` | `platformAuthorizationService`, `saveUserToSupabase` | `017` | authenticated (+ anon) | **Ativo** | Não | Baixo — UPDATE com GUC `profile_update` |
| `users_row_columns_changed` | Interno trigger | `017`+ | Presente (F-DEF protect) | Ativo | Não | Baixo |

\* EXECUTE em trigger function é superfície PostgREST, não fluxo normal.

---

## 3. Vínculo academia e provisionamento

| Função | Chamadores TS/Edge | Migration | Hosted | Status | REVOKE | Impacto Onda 2 |
|--------|-------------------|-----------|--------|--------|--------|----------------|
| `preview_company_join_code(text)` | `joinCodeService` | `022`, `026` | SD; PUBLIC/anon/auth | **Ativo** | **Médio** (anon/PUBLIC) | Baixo (só leitura) |
| `redeem_company_join_code(text)` | `joinCodeService`, `LoginPage` | `022`, `023`, `026` | SD; PUBLIC/anon/auth | **Ativo** | **Médio** | Baixo — UPDATE com GUC `redeem_join` |
| `redeem_master_code(text)` | `claimAcademyService` | `027`–`029`+ | authenticated only | **Ativo** | Não | Baixo — trusted `redeem_master` |
| `platform_bootstrap_company_owner(uuid,uuid)` | Edge `platform-provision-gym-admin` | `033` | authenticated | **Ativo** | Não | Baixo — SD + super admin |
| `provision_company_for_platform_super_admin(jsonb)` | `platformProvisionService` | `026`, `027` | authenticated | **Ativo** | Não | Nenhum em `users` direto |
| `_redeem_master_code_apply(uuid,companies)` | Interno RPCs | `027`+ | postgres, service_role only | **Ativo** | **Não** | trusted INSERT/UPDATE interno |
| `link_staff_company_membership(uuid,text,text)` | `inviteService.acceptInvite` | `025b` | **PENDENTE** F-EXIST | **Ativo repo** | Não | Baixo — memberships, não INSERT users |
| `get_student_academy_access()` | `academyAccessService` | `013`–`014` | authenticated | Legado 013 | Não | Nenhum |
| `get_platform_authorization_context()` | flags UI | `017` | anon + auth | Ativo | Opcional anon | Nenhum |
| `current_user_has_platform_role(text)` | gates RPC | `017` | anon + auth | Ativo | Opcional anon | Nenhum |

---

## 4. Fluxos aplicativo (sem RPC dedicada)

| Fluxo | Origem | Tabela | Operação | Compatível Onda 2 |
|-------|--------|--------|----------|-------------------|
| `authService.signUp` | `supabaseService.ts` L706+ | `users` | INSERT cliente | **Não** — remover INSERT; usar trigger |
| `LoginPage` signup | `LoginPage.tsx` | Auth + SELECT users | signUp + aguarda trigger | **Sim** após GUC em `handle_new_user` |
| `acceptInvite` | `inviteService.ts` | `users` UPDATE | tenant/academy | Depende RLS + trigger UPDATE (já ativo) |
| `studentManagementService` | IndexedDB | local | create/block | **Legado** — fora do Supabase |
| Webhooks Stripe/Cakto | Edge | `users` | UPDATE service_role | **Sim** (bypass trigger) |

---

## 5. Edge Functions

| Função | Auth | RPC / mutação users | Dependência Onda 1–2 |
|--------|------|---------------------|----------------------|
| `platform-provision-gym-admin` | service + caller JWT | `admin.createUser`; `platform_bootstrap_company_owner` | Preservar; não usar `create_auth_user` |
| `cakto-webhook` / `stripe-webhook` | service_role | UPDATE billing | Preservar GUC webhook |
| `check-subscription-renewals` | service | UPDATE | Idem |

---

## 6. Resumo impacto REVOKE (Onda 1)

| Alvo | App quebra? | Ops quebra? | Rollback |
|------|-------------|-------------|----------|
| REVOKE `create_auth_user` | **Não** | Scripts seed manuais | Re-GRANT documentado |
| REVOKE `insert_user_profile_after_signup` | **Não** | Docs/scripts legados 2024 | Re-GRANT ou DROP revert |

---

## 7. Resumo impacto Onda 2

| Mudança | Fluxos preservados | Risco regressão |
|---------|-------------------|-----------------|
| CREATE assert | autocadastro, handle_new_user | Baixo se GUC correto |
| GUC em handle_new_user | signUp B2C | **Alto** se esquecido |
| Trigger INSERT OR UPDATE | UPDATE billing atual | Médio — testar join/master/webhooks |
| Policy `auth.uid()=id` | INSERT cliente próprio | **Alto** se trigger falhar antes |

---

## 8. Pendências que alteram a matriz

1. **F-EXIST** `link_staff_company_membership` no Hosted.  
2. **A41.1-C** — grants coluna efetivos.  
3. Decisão comercial sobre CHECK `subscription_status` vs `trial` (§ A43.2 plano comercial).