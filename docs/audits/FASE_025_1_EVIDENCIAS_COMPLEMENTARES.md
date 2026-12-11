# FASE 025.1 — Evidências complementares (Hosted)

**Tipo:** auditoria READ-ONLY local + consultas SQL para execução **manual** no Hosted.  
**Data:** 2026-12-02.  
**Complementa:** [FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md](./FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md).  
**Escopo desta fase:** preencher lacunas da seção O do plano 025 (cron, consumo/recarga, super admin, convites, `app_settings`) **sem** implementar correções.

**Declaração de conformidade desta execução:** somente o repositório local foi inspecionado; nenhum acesso ao Supabase Hosted; nenhum SQL executado; nenhuma migration criada; nenhuma alteração de código de negócio; nenhum commit ou push. **Único arquivo criado:** este documento.

---

## 1. Achados complementares

### 1.1 Cron e rotinas agendadas

| Achado | Detalhe local |
|--------|----------------|
| `revoke_expired_subscriptions` | Definida em `supabase/migration_revogar_acesso_automatico.sql`: `SECURITY DEFINER`, sem `auth.uid()`/`auth.role()`, retorna contagens e faz UPDATE em `companies`, `company_licenses`, `users`, `user_subscriptions`. **Cron local:** apenas comentário (`0 2 * * *`). |
| Chamadores no app | **Nenhum** `supabase.rpc('revoke_expired_subscriptions')` em `*.ts`/`*.tsx`/`*.js`. Edge Functions **não** referenciam a RPC. |
| Job de renovação B2C | Edge `supabase/functions/check-subscription-renewals/index.ts`: service role + `RENEWAL_CHECK_TOKEN`; lock `renewal_job_lock`; **não** chama `revoke_expired_subscriptions`. |
| Scripts `pg_cron` no repo | `supabase/FINALIZAR_CONFIGURACAO_CRON.sql`, `atualizar_cron_com_valores_reais.sql`, `migration_criar_cron_renovacao_assinaturas.sql`, `migration_atualizar_cron_renovacao.sql`, `verificar_cron_job.sql` — todos orientados a `check-subscription-renewals` via `net.http_post`, não à RPC de revogação. |
| Resets globais legados | `reset_daily_counters` (`migration_add_plan_voice_chat_controls.sql`); `reset_uso_mensal_alunos` / `check_and_reset_monthly_usage` (`003_novo_modelo_planos_academia.sql`). Sem chamador TS/Edge; apenas docs e `exemplos_uso.sql`. |
| Rotinas externas | Único cron em CI encontrado: `openGym-main/.github/workflows/audit.yml` (projeto legado/openGym, **sem** ligação com FitCoach Hosted). |

**Evidência Hosted ainda necessária:** existência e conteúdo (mascarado) de linhas em `cron.job` que mencionem `revoke_expired_subscriptions`, `reset_daily_counters`, `reset_uso_mensal_alunos` ou `check-subscription-renewals`.

### 1.2 Funções de consumo e recarga — matriz local (intenção vs legado)

Legenda: **003** = estado próximo ao Hosted citado na Fase 025; **016** = consumo atômico B2C/academia (2 arg); **025/025b** = multi-academia (4 arg / 3 arg consume).

| Função | Assinatura(s) no repo | SECURITY | Titularidade / identidade | Concorrência / idempotência | Grants (repo alvo) | Chamadores TS / Edge |
|--------|------------------------|----------|---------------------------|----------------------------|-------------------|----------------------|
| `verificar_limite_antes_uso` | `(uuid,text,int)` **003**; **016** redefine 3-arg DEFINER + `auth.uid()`; **025** DROP 3-arg + `(uuid,text,int,uuid)` | 003: invoker implícito; 016/025: DEFINER | 003: `p_user_id` sem checagem; 016/025: recusa se `p_user_id ≠ auth.uid()` (exc. service_role) | 003/016: pode resetar mês na linha do usuário; 025: lê `company_monthly_usage` (sem lock — TOCTOU vs consume) | 025: `authenticated` only; **016 não declara GRANT/REVOKE** para esta função | `services/academiaLimitsService.ts` envia **4 parâmetros** (`p_company_id`) — incompatível com Hosted 3-arg |
| `academy_consume_usage` | `(text,int)` **016**; `(text,int,uuid)` **025/025b** | DEFINER | `auth.uid()`; 025 exige licença `user_has_active_student_license` | 016: `FOR UPDATE` em `users`; 025b: lock uso mensal + revalidação limite | 016/025: `authenticated`; REVOKE PUBLIC/anon | `academiaLimitsService.consumirUso` → RPC 3-arg; `novoAiAccessService.consumirUsoAposChamada` |
| `consume_b2c_voice_seconds` | `(integer)` | DEFINER | só `auth.uid()` | `FOR UPDATE`; passa livre turbo/reserva | `authenticated` | `usageLimitService.ts`, `voiceUsageService.ts` |
| `consume_b2c_text_message` | `()` | DEFINER | só `auth.uid()` | `FOR UPDATE` | `authenticated` | `usageLimitService.ts` |
| `apply_paid_recharge` | `(uuid)` | DEFINER | `auth.uid()` + `recharges.user_id = uid` + `payment_status = paid` | `FOR UPDATE`; retorno `duplicate` se já `used_at` | `authenticated` (011, reforço 021) | `rechargeService.applyPaidRechargeById` |
| `apply_paid_recharge_service` | `(uuid)` | DEFINER | `auth.role() = service_role` | idem | só `service_role` | Indireto via `register_and_apply_cakto_recharge` (012) / possível Stripe |
| `increment_voice_balance` | `(uuid, integer)` legado solto; **012** redefine com REVOKE PUBLIC, GRANT `service_role` | DEFINER | 012: sem checagem de role no corpo legado solto; **012** service only | UPDATE direto `users.voice_balance_upsell` | 012: `service_role` | **Nenhum** TS; webhook Stripe pode atualizar direto (conferir Edge) |
| `processar_recarga_paga` | `(uuid, text)` | 003: invoker; **012/021**: service_role only | 003: sem auth; atualiza `recargas` + `users.saldo_voz_extra` | não idempotente explícito na 003 | 021: `service_role` | `recargaService.processarRecargaPaga` (com `assertNoClientPaidActivation` no browser — falha em cliente) |
| `register_and_apply_cakto_recharge` | 012 (vários args) | DEFINER | service_role | UNIQUE `cakto_transaction_id` | `service_role` | `cakto-webhook/index.ts` |

**Divergência crítica app × Hosted (já no 025, reconfirmada):** frontend atual **depende** de `p_company_id` e `academy_consume_usage(..., uuid)`; evidência Hosted indica 3-arg `verificar_limite` e ausência de `academy_consume_usage`. B2C legítimo no app usa `consume_b2c_*` via `usageLimitService` (caminho separado).

**Stripe vs Cakto (recarga):** fluxo moderno B2C = tabela `recharges` + `apply_paid_recharge` / webhook Cakto `register_and_apply_cakto_recharge`. Fluxo legado academia = tabela `recargas` + `processar_recarga_paga` (modelo FitVoice por minutos em `saldo_voz_extra`).

### 1.3 Super Admin (`platform_admin_roles`)

| Achado | Detalhe |
|--------|---------|
| Migration **017** | Cria `platform_admin_roles`, RPC `get_platform_authorization_context`, `grant_platform_role_service` / `revoke_platform_role_service` (só service_role), `update_own_profile`, recria trigger com bloqueio de `username` fora de `profile_update`. |
| Policies legadas | 017 **não** reescreve policies `companies` / `audit_logs` baseadas em username (`dev123`, etc.) — previsto para fase posterior (`docs/FASE_021A_PLATFORM_AUTHORIZATION.md`). |
| Frontend | `platformAuthorizationService.ts`, `usePlatformAuthorization`, `useAuthorizationFlags`, `utils/developerUtils.ts` (fail-closed RPC; **não** usa username como fonte de verdade). |
| Rotas / telas | `App.tsx`: `/admin-dashboard`, `/permissions`; guards misturam `isPlatformSuperAdmin`, `isPlatformDeveloper`, `gym_role`. `ProfilePage` referencia Super Admin na UI. |
| Provisionamento | Apenas `grant_platform_role_service` com service_role; testes em `supabase/tests/017_platform_authorization_checks.sql`. |

**Bloqueador de implantação:** confirmar com o responsável os **UUIDs** (`auth.users.id`) que receberão `platform_super_admin` **antes** de trocar policies de `companies`/`audit_logs` — risco de lockout se a policy antiga for removida sem seed.

### 1.4 Convites (`invites`)

| Achado | Detalhe |
|--------|---------|
| DDL versionado | **Não há** `CREATE TABLE public.invites` em `supabase/migrations/`. Documentação em `docs/CODIGOS_CONVITE_ACADEMIA.md`; uso em `025b` (`invites%ROWTYPE`). |
| Papéis no código | TypeScript: `InviteRole = 'student' \| 'personal'`; RPC staff aceita papéis estendidos em runtime (`instructor`, `trainer`, `admin`, etc.) ao chamar `link_staff_company_membership`. |
| Fluxo aluno | `acceptInvite` **rejeita** `student` — redireciona para join code (`#/academy-join`). Convites de aluno ainda podem ser **criados** na UI (`StudentManagementPage`). |
| Risco Hosted | Plano 025: tabela sem RLS, grants amplos; validação por `code` no cliente (`validateInvite` SELECT direto). |

### 1.5 `app_settings`

| Consumidor | Status |
|------------|--------|
| TypeScript / JavaScript (`*.ts`, `*.tsx`, `*.js`) | **Nenhum** `.from('app_settings')` ou referência à tabela |
| Edge Functions | **Nenhuma** |
| SQL versionado | `supabase/schema.sql` + policies em `supabase/rls_policies.sql` (SELECT público, UPDATE autenticado) |
| Documentação | Citada em `FASE_021A` (policies futuras) e `ANALISE_ARQUITETURAL_COMPLETA.md` |
| Falsos positivos | Scripts Ruby iOS em `openGym-main/...` usam variável local `app_settings` (build Xcode), **não** é Postgres |

---

## 2. Arquivos locais inspecionados

### SQL / cron

- `supabase/migration_revogar_acesso_automatico.sql`
- `supabase/migration_add_plan_voice_chat_controls.sql`
- `supabase/migrations/003_novo_modelo_planos_academia.sql`
- `supabase/migrations/011_phase1_gap_closure.sql`
- `supabase/migrations/012_audit_remediation.sql`
- `supabase/migrations/016_usage_consumption_security.sql`
- `supabase/migrations/017_platform_authorization_foundation.sql`
- `supabase/migrations/021_coupon_rls_and_privilege_hardening.sql`
- `supabase/migrations/025_multi_tenant_usage_and_platform_links.sql`
- `supabase/migrations/025b_remediation_multiacademy_security.sql`
- `supabase/migration_criar_funcao_increment_voice_balance.sql`
- `supabase/FINALIZAR_CONFIGURACAO_CRON.sql`, `verificar_cron_job.sql`, `migration_criar_cron_renovacao_assinaturas.sql`, `migration_atualizar_cron_renovacao.sql`, `atualizar_cron_com_valores_reais.sql`
- `supabase/schema.sql`, `supabase/rls_policies.sql`
- `supabase/tests/017_platform_authorization_checks.sql`
- `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql`, `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql` (modelo de consultas)

### Aplicação

- `services/academiaLimitsService.ts`, `services/usageLimitService.ts`, `services/novoAiAccessService.ts`
- `services/rechargeService.ts`, `services/recargaService.ts`
- `services/inviteService.ts`, `services/platformAuthorizationService.ts`
- `utils/developerUtils.ts`, `hooks/usePlatformAuthorization.ts`, `hooks/useAuthorizationFlags.ts`, `App.tsx`
- `supabase/functions/check-subscription-renewals/index.ts`, `cakto-webhook/index.ts`

### Documentação

- `docs/audits/FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md`
- `docs/MIGRATIONS_BILLING_ORDER.md`, `docs/FASE_021A_PLATFORM_AUTHORIZATION.md`, `docs/CODIGOS_CONVITE_ACADEMIA.md`

---

## 3. Funções e serviços relacionados (resumo de dependências)

```mermaid
flowchart LR
  subgraph academia [Academia / B2B2C]
    A[academiaLimitsService] --> V[verificar_limite_antes_uso]
    A --> C[academy_consume_usage]
    I[inviteService] --> T[(invites)]
    I --> L[link_staff_company_membership]
  end
  subgraph b2c [B2C]
    U[usageLimitService] --> CV[consume_b2c_voice_seconds]
    U --> CT[consume_b2c_text_message]
    R[rechargeService] --> AP[apply_paid_recharge]
  end
  subgraph jobs [Jobs / webhooks]
    CRON[pg_cron] --> EDGE[check-subscription-renewals]
    EDGE --> US[(users / user_subscriptions)]
    CAKTO[cakto-webhook] --> RAC[register_and_apply_cakto_recharge]
    REV[revoke_expired_subscriptions] -.->|sem chamador TS| US
  end
  subgraph admin [Plataforma]
    PA[platformAuthorizationService] --> G[get_platform_authorization_context]
    G --> PAR[(platform_admin_roles)]
  end
```

---

## 4. Consultas SQL READ-ONLY (execução manual no Hosted)

Executar no SQL Editor com papel de leitura (ou service_role em ambiente controlado). **Não** copiar tokens completos dos resultados para chats públicos.

### 4.1 Cron — extensão, jobs e detecção de funções sensíveis

```sql
-- [CRON-01] pg_cron instalado?
SELECT extname, extversion
FROM pg_extension
WHERE extname = 'pg_cron';

-- [CRON-02] Lista de jobs (comando mascarado — não exibir Bearer/JWT completos)
SELECT
  jobid,
  jobname,
  schedule,
  active,
  nodename,
  database,
  username,
  CASE
    WHEN command ~* 'Bearer\s+[A-Za-z0-9_\-\.]+'
      THEN regexp_replace(command, 'Bearer\s+[A-Za-z0-9_\-\.]+', 'Bearer [REDACTED]', 'g')
    ELSE left(command, 400)
  END AS command_redacted,
  CASE
    WHEN command ILIKE '%revoke_expired_subscriptions%' THEN true
    WHEN command ILIKE '%reset_daily_counters%' THEN true
    WHEN command ILIKE '%reset_uso_mensal_alunos%' THEN true
    WHEN command ILIKE '%check-subscription-renewals%' THEN true
    ELSE false
  END AS matches_fitcoach_job
FROM cron.job
ORDER BY jobid;

-- [CRON-03] Histórico recente (sem comando completo se contiver segredo)
SELECT
  d.jobid,
  j.jobname,
  d.status,
  d.start_time,
  d.end_time,
  left(COALESCE(d.return_message, ''), 200) AS return_message_preview
FROM cron.job_run_details d
JOIN cron.job j ON j.jobid = d.jobid
WHERE j.jobname IN (
  SELECT jobname FROM cron.job
  WHERE command ILIKE '%check-subscription-renewals%'
     OR command ILIKE '%revoke_expired_subscriptions%'
)
ORDER BY d.start_time DESC
LIMIT 20;
```

**Resultado esperado:** [CRON-02] lista vazia ou jobs conhecidos; coluna `matches_fitcoach_job` indica se REVOKE de RPC precisa de job substituto no mesmo apply. Presença de `revoke_expired_subscriptions` no comando implica risco ativo de execução diária com grants públicos (SEC-01).

### 4.2 Consumo e recarga — overloads, ACL e corpo

```sql
-- [FUN-01] Overloads das funções alvo
SELECT
  p.oid::regprocedure AS signature,
  p.prosecdef AS security_definer,
  pg_get_userbyid(p.proowner) AS owner,
  p.proacl::text AS proacl
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'verificar_limite_antes_uso',
    'academy_consume_usage',
    'consume_b2c_voice_seconds',
    'consume_b2c_text_message',
    'apply_paid_recharge',
    'apply_paid_recharge_service',
    'increment_voice_balance',
    'processar_recarga_paga',
    'register_and_apply_cakto_recharge',
    'reset_daily_counters',
    'reset_uso_mensal_alunos',
    'reset_b2c_daily_counters_if_needed',
    'revoke_expired_subscriptions'
  )
ORDER BY p.proname, p.oid;

-- [FUN-02] Corpo integral (executar uma linha por função retornada em FUN-01)
-- Substituir <oid> pelo regprocedure desejado, ex.: 'public.verificar_limite_antes_uso(uuid,text,integer)'
SELECT pg_get_functiondef('<oid>'::regprocedure);

-- [FUN-03] Indícios multi-academia / 025b em academy_consume_usage (se existir)
SELECT
  p.oid::regprocedure AS signature,
  (pg_get_functiondef(p.oid) ILIKE '%FOR UPDATE%') AS has_for_update,
  (pg_get_functiondef(p.oid) ILIKE '%company_monthly_usage%') AS uses_company_monthly_usage,
  (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS has_company_param
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'academy_consume_usage';

-- [FUN-04] verificar_limite: checagem auth.uid no corpo Hosted
SELECT
  p.oid::regprocedure AS signature,
  (pg_get_functiondef(p.oid) ILIKE '%auth.uid()%') AS mentions_auth_uid,
  (pg_get_functiondef(p.oid) ILIKE '%p_company_id%') AS has_fourth_param
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'verificar_limite_antes_uso';
```

**Resultado esperado:**

- Hosted citado na Fase 025: `academy_consume_usage` **ausente**; `verificar_limite` 3-arg, `mentions_auth_uid = false`, `has_fourth_param = false`.
- Pacote 016: `consume_b2c_*` presentes; `reset_b2c_daily_counters_if_needed` opcional.
- Pacote 011+: `apply_paid_recharge` para `authenticated`; `apply_paid_recharge_service` / `register_and_apply_cakto_recharge` só `service_role`.
- Legado 003: `processar_recarga_paga` e `increment_voice_balance` com grants amplos (se 012/021 não aplicados).

### 4.3 Super Admin — `platform_admin_roles`

```sql
-- [ADM-01] Tabela existe?
SELECT to_regclass('public.platform_admin_roles') IS NOT NULL AS platform_admin_roles_exists;

-- [ADM-02] Estrutura (sem dados sensíveis)
SELECT
  column_name,
  data_type,
  is_nullable,
  column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
ORDER BY ordinal_position;

-- [ADM-03] RLS e policies
SELECT c.relrowsecurity AS rls_enabled, c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'platform_admin_roles';

SELECT policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'platform_admin_roles';

-- [ADM-04] Grants de tabela (não deve incluir SELECT para authenticated)
SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'platform_admin_roles'
ORDER BY grantee, privilege_type;

-- [ADM-05] Contagem de papéis ativos (sem listar user_id até o responsável autorizar seed)
SELECT role, status, count(*) AS n
FROM public.platform_admin_roles
GROUP BY role, status
ORDER BY role, status;

-- [ADM-06] Trigger users: proteção de username (pós-017)
SELECT pg_get_functiondef('public.protect_users_billing_columns'::regproc) LIKE '%username%' AS trigger_mentions_username;
```

**Resultado esperado pós-017:** tabela existe; RLS on, **zero** policies para `authenticated`; grants só `service_role`; contagens [ADM-05] podem ser **0** se migration não aplicada.

**Ação humana obrigatória:** o responsável deve informar a lista de UUIDs para `platform_super_admin` antes da Fase que substitui policies por username.

### 4.4 Convites — agregados sem PII

```sql
-- [INV-01] Tabela existe?
SELECT EXISTS (
  SELECT 1 FROM information_schema.tables
  WHERE table_schema = 'public' AND table_name = 'invites'
) AS invites_table_exists;

-- Se invites_table_exists = false, não executar INV-02 em diante.

-- [INV-02] Totais por status (sem code, sem user ids)
SELECT status, count(*) AS n
FROM public.invites
GROUP BY status
ORDER BY status;

-- [INV-03] Por invited_role
SELECT invited_role, count(*) AS n
FROM public.invites
GROUP BY invited_role
ORDER BY invited_role;

-- [INV-04] Expirados vs pendentes (lógica temporal; não altera dados)
SELECT
  count(*) FILTER (WHERE status = 'pending' AND expires_at IS NOT NULL AND expires_at <= now()) AS pending_but_expired_by_date,
  count(*) FILTER (WHERE status = 'expired') AS status_expired,
  count(*) FILTER (WHERE status = 'pending' AND (expires_at IS NULL OR expires_at > now())) AS pending_active,
  count(*) AS total
FROM public.invites;

-- [INV-05] Distribuição por academia (só academy_id + contagem)
SELECT academy_id, count(*) AS n
FROM public.invites
GROUP BY academy_id
ORDER BY n DESC;

-- [INV-06] RLS e grants (reconfirmação SEC-03)
SELECT c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'invites';

SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'invites'
ORDER BY grantee, privilege_type;
```

**Interpretação local dos papéis:**

| `invited_role` (DB) | App |
|---------------------|-----|
| `student` | Criação ainda na UI; aceite **bloqueado** — usar join code |
| `personal` | Convite staff; aceite via `link_staff_company_membership` (025b) |
| Outros no RPC | Tratados como staff multi-academia se migration 025b existir |

### 4.5 `app_settings`

```sql
-- [SET-01] Existência e volume
SELECT count(*) AS row_count FROM public.app_settings;

-- [SET-02] Chaves presentes (se a tabela não for sensível operacionalmente; omitir valores longos)
SELECT key, left(COALESCE(description, ''), 80) AS description_preview
FROM public.app_settings
ORDER BY key;

-- [SET-03] Policies e grants
SELECT policyname, roles, cmd FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'app_settings';

SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'app_settings'
ORDER BY grantee, privilege_type;
```

**Resultado esperado na evidência anterior:** tabela vazia; SELECT público ainda assim é risco para chaves futuras.

---

## 5. Campos e resultados esperados (checklist rápido)

| Consulta | Campo decisório | Se Hosted = evidência Fase 025 | Se pacote 010–017 aplicado | Se 025/025b aplicado |
|----------|-----------------|--------------------------------|----------------------------|----------------------|
| CRON-02 | `matches_fitcoach_job` / `jobname` | Pode existir só `check-subscription-renewals` | idem | idem |
| FUN-01 | `academy_consume_usage` rows | **0 linhas** | 1 linha (2 arg) | 1 linha (3 arg) |
| FUN-04 | `has_fourth_param` | **false** | false (até 025) | **true** |
| ADM-01 | `platform_admin_roles_exists` | **false** (não confirmado) | **true** | true |
| INV-06 | `rls_enabled` | **false** | false até RLS P0 | após correção: true |
| SET-01 | `row_count` | 0 (citado) | — | — |

---

## 6. Informações ainda não confirmadas (requer Hosted)

1. Conteúdo exato de `cron.job` (incl. se `revoke_expired_subscriptions` roda em produção).
2. `pg_get_functiondef` e `proacl` reais de `increment_voice_balance` / `processar_recarga_paga` (003 aberto vs 012/021 restrito).
3. Existência de `platform_admin_roles`, corpo de `protect_users_billing_columns` com proteção de `username`.
4. Presença e grants de `consume_b2c_*` e `reset_b2c_daily_counters_if_needed` (migration 016 aplicada ou parcial).
5. Volume e distribuição de `invites` sem vazar códigos (agregados INV-02–05).
6. Conteúdo futuro de `app_settings` (mesmo vazio).
7. Sobreposição operacional entre `check-subscription-renewals` e `revoke_expired_subscriptions` no mesmo dia.

---

## 7. Dependências que impedem implantação imediata

| ID | Dependência | Motivo |
|----|-------------|--------|
| D-025.1-1 | Evidência CRON-02 | REVOKE de `revoke_expired_subscriptions` sem job substituto pode deixar empresas vencidas ativas |
| D-025.1-2 | UUIDs Super Admin confirmados pelo responsável | Troca de policy `companies` sem seed → lockout administrativo |
| D-025.1-3 | FUN-01/FUN-04 no Hosted | Define se apply precisa **shim** 3-arg antes de 025 ou apply parcial 016 |
| D-025.1-4 | INV-02–05 | Dimensiona migração RLS de convites e descontinuação de convite aluno |
| D-025.1-5 | Pacote 025/025b vs app em produção | `academiaLimitsService` já chama RPCs ausentes no Hosted |
| D-025.1-6 | DDL `invites` ausente no repo | Qualquer migration de RLS precisa baseline de colunas/constraints do Hosted (INV-06 + `information_schema`) |

---

## 8. Ordem recomendada das próximas fases

1. **025.2 — Coleta Hosted:** executar blocos §4 no SQL Editor; anexar resultados ao dossiê (sem segredos).  
2. **025.3 — P0 segurança sem join code** (conforme plano 025): `revoke_expired_subscriptions`, `user_subscriptions` grants, `app_settings`, resets legados, shim `verificar_limite` 3-arg, RLS `invites` — **após** CRON-02 e decisão de jobs.  
3. **025.4 — Seed Super Admin:** apply 017 + `grant_platform_role_service` com UUIDs aprovados; **depois** policies `companies`/`audit_logs`.  
4. **025.5 — Consumo:** apply 016 (B2C) se ausente; homologar `consume_b2c_*`; só então 025/025b ou shim controlado para academia multi-tenant.  
5. **025.6 — Join code / multi-academia:** 022–025b somente com checklist Fase 024 Hosted completo.  
6. **025.7 — Cron definitivo:** unificar expiração B2C (Edge) vs B2B (`companies`/`company_licenses`) com critério que **não** use `users.gym_id` único para bloqueio global.

---

## Referência cruzada

Consultas [FUN-*] e [INV-*] alinham-se aos blocos D/E de `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql` e `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql`; este documento acrescenta **CRON mascarado**, matriz de recarga legada (`recargas`) e checklist 025.1 específico.

---

**Fim do relatório FASE 025.1**