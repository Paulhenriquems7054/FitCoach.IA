# FASE 040 — Mapa de dependências

**Data:** 2026-12-03

---

## 1. Tabelas × migrations × app

| Tabela | Criação / RLS (repo) | Consumidores principais | Hosted |
|--------|----------------------|-------------------------|--------|
| `academies` | Legado schema/scripts | `AdminDashboardPage`, invites FK | P |
| `invites` | **Sem** migration; legado | `inviteService`, `StudentManagementPage`, `025b` RPC | **Exposto** |
| `app_settings` | `schema.sql` + `rls_policies.sql` | Nenhum TS | SEC-05 |
| `companies` | `migration_criar_companies_*` + 022 cols | `companyService`, webhooks, join | P |
| `company_licenses` | legado + 023 `seat_role` (repo); **Hosted:** RLS on, policies owner/admin/titular (EV-08) | redeem, `get_active_licenses_count` (invoker) | Confirmado |
| `company_memberships` | **022** | redeem, `get_user_company_links` | **Ausente** H |
| `company_monthly_usage` | **025** | `academy_consume_usage` | **Ausente** H |
| `users` | schema + 010/017/018 trigger | Quase todos serviços | P |
| `student_academy_links` | 012b/013; **`idx_student_academy_one_active` Hosted (EV-12)** | `academyAccessService`, RPC 013/014 | Confirmado |
| `academy_subscriptions` | 012b/013 | RPC 013 redeem | P |
| `user_subscriptions` | schema/010 | `subscriptionService`, webhooks | SEC-02 |
| `platform_admin_roles` | **017**, leitura **025** | `platformAuthorizationService` | P |
| `coupons` / `user_coupon_links` | legado + **021** | `couponService` | P |
| `join_code_*` | **022** | RPC redeem/preview | **Ausente** H |

Evidência Hosted: [FASE_040_1_RECONCILIACAO_EVIDENCIAS.md](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md). P = export SQL arquivado pendente.

---

## 2. Funções obrigatórias da auditoria — dependências

### `create_auth_user`

| | |
|-|-|
| **Onde** | `supabase/create_default_users_complete.sql` |
| **Chamadores** | Scripts manuais apenas |
| **Papéis** | postgres (setup) |
| **Risco** | Criação arbitrária Auth |
| **Correção** | Deprecar; usar Dashboard Auth / Edge invite |
| **Quebra** | Setup dev manual |

### `insert_user_profile_after_signup`

| | |
|-|-|
| **Onde** | `006_corrigir_rls_insert_users.sql` |
| **Chamadores** | `services/supabaseService.ts` (signup) |
| **Papéis** | anon, authenticated |
| **Auth** | Comentário exige `p_user_id = auth.uid()`; **não enforced** no corpo |
| **search_path** | public |
| **Correção** | Assert uid; opcional REMOVER grant anon; usar trigger Auth |
| **Quebra** | Signup com email confirmation |

### `migrate_chat_messages_from_local` / `migrate_weight_history_from_local`

| | |
|-|-|
| **Onde** | `migration_migrar_indexeddb_para_supabase.sql` |
| **Chamadores** | `migrationService.ts` |
| **Papéis** | Depende grants Hosted (muitas vezes PUBLIC) |
| **Auth** | **Ausente** |
| **Correção** | `IF p_user_id <> auth.uid() THEN RAISE`; REVOKE PUBLIC |
| **Quebra** | Migração one-shot pós-login |

### `revoke_expired_subscriptions`

| | |
|-|-|
| **Onde** | `migration_revogar_acesso_automatico.sql` |
| **Chamadores** | pg_cron? (não TS/Edge) |
| **Papéis** | PUBLIC (Hosted) |
| **Auth** | Nenhuma |
| **Correção** | REVOKE PUBLIC; guard service_role; reescrever multi-vínculo |
| **Quebra** | Expiração automática B2B até job novo |

### `validate_master_code` / `redeem_master_code`

| | |
|-|-|
| **Onde** | 011, 022b, **023b** |
| **Chamadores** | `masterCodeService.ts` |
| **Papéis** | validate: authenticated (local), anon (Hosted histórico); redeem: authenticated |
| **Auth** | 023b: só owner redeem |
| **Correção** | Aplicar 022b/023b; monitorar enumeração |
| **Quebra** | Fluxo master academia |

### `preview_b2b_code` / `activate_b2b_code`

| | |
|-|-|
| **Chamadores** | `b2bCodeService.ts` |
| **Correção** | Manter até join code; 021 grants |
| **Multi-tenant** | Escreve campos singleton `users.*` |

### `validate_and_apply_coupon`

| | |
|-|-|
| **Chamadores** | `couponService.ts`, `supabaseService.ts` |
| **Correção** | Manter RPC; 021; plano descontinuação |
| **Não** | Remover em P0 |

### `apply_paid_recharge` / `apply_paid_recharge_service` / `processar_recarga_paga` / `register_and_apply_cakto_recharge` / `increment_voice_balance`

| | |
|-|-|
| **Chamadores** | `rechargeService`, `recargaService`, `cakto-webhook`, possível stripe |
| **Papéis** | authenticated vs service_role (012/021) |
| **Correção** | Idempotência webhook; não expor `processar_*` a cliente |
| **Preservar** | Stripe + Cakto |

---

## 3. RPC multi-tenant críticas

```mermaid
flowchart TB
  subgraph app [Frontend]
    JC[joinCodeService]
    ICM[inviteService]
    AL[academiaLimitsService]
    PA[platformAuthorizationService]
    UCL[userCompanyLinksService]
  end
  subgraph rpc [Postgres public]
    PCJ[preview_company_join_code]
    RCJ[redeem_company_join_code]
    LSM[link_staff_company_membership]
    GP[get_platform_authorization_context]
    GUL[get_user_company_links]
    ACU[academy_consume_usage]
    VLU[verificar_limite_antes_uso]
  end
  subgraph tables [Tabelas]
    CM[company_memberships]
    CL[company_licenses]
    CMO[company_monthly_usage]
    INV[invites]
    USR[users]
  end
  JC --> PCJ
  JC --> RCJ
  RCJ --> CM
  RCJ --> CL
  RCJ --> USR
  ICM --> LSM
  LSM --> INV
  LSM --> CM
  AL --> VLU
  AL --> ACU
  ACU --> CMO
  PA --> GP
  UCL --> GUL
  GUL --> CM
```

**Hosted:** blocos 022–025 podem estar **ausentes**; app ainda chama.

---

## 4. `idx_student_academy_one_active` — dependências

| Dependência | Arquivo / objeto | Efeito se remover |
|-------------|------------------|-------------------|
| Criação | `013_academy_activation_security.sql` L48–50 | — |
| Modelo negócio | Docs 024.x one-active-global | Permite 2 academias **legado 013** |
| Conflito | `company_memberships` UNIQUE(company_id,user_id) 022 | Segundo modelo aceita N empresas |
| RPC legado | `redeem_academy_activation_code`, `get_student_academy_access` | Assume no máximo 1 link active |
| App | `activationCodeService` → join redirect | Caminho 013 em desuso |
| Testes | `supabase/tests/015_student_academy_links_privileges.sql` | Atualizar |

**Estado Hosted (H-039.1):** índice **ativo** — confirma bloqueio de múltiplos `active` por `student_user_id`.

**Adaptação proposta (não executar):**

1. Freeze novos resgates 013.  
2. Backfill `company_memberships` a partir de links active.  
3. Drop índice + unique por contexto (`company_id` ou subscription).  
4. Manter view/RPC compat por período.

### `get_active_licenses_count`

| | |
|-|-|
| **Definição** | `migration_criar_companies_licenses.sql` — plpgsql **INVOKER** (`prosecdef = false`) |
| **Hosted (EV-22)** | Impacto de contagem **depende da RLS** em `company_licenses` |
| **Chamadores** | View `companies_summary`, `redeem_master_code` 011, preview master |
| **Correção repo** | 022b REVOKE cliente; preferir `count_company_student_licenses` em join path |
| **Nota** | Grant `EXECUTE` ≠ leitura irrestritiva automática |

---

## 5. Campos `users` tenant singleton

| Campo | Escritores RPC legados | Escritores join 023 | Leitores app |
|-------|------------------------|---------------------|--------------|
| `gym_id` | master, b2b, revoke job | redeem (conflito 022) | guards, limits |
| `academy_id` | idem | redeem | Profile, IA |
| `academias_id` | 003 limits | fora billing_changed 022 | limits legado |
| `gym_role` / `tenant_role` | master, b2b | redeem 023 | Sidebar, premium |
| `is_gym_managed` | b2b | — | premium |

**FSOT alvo:** `get_platform_authorization_context` + `company_memberships`; campos singleton → somente “contexto ativo” UI, não autorização.

---

## 6. Webhooks e billing

| Edge | RPC / tabelas | Depende de |
|------|---------------|------------|
| `cakto-webhook` | `register_and_apply_cakto_recharge`, `users`, `companies` | service_role |
| `stripe-webhook` | `recharges`, `users`, `user_subscriptions` | service_role |
| `check-subscription-renewals` | UPDATE status, lock | token env |

Não remover até equivalência documentada em [FASE_040_PLANO_MIGRACOES.md](./FASE_040_PLANO_MIGRACOES.md).

---

## 7. Autorização plataforma

| Componente | Depende de |
|------------|------------|
| `utils/developerUtils.ts` | RPC `get_platform_authorization_context` |
| `017` grant_platform_role_service | service_role + seed manual |
| Policies username legadas | **Independente** — remover só após seed |
| `LoginPage` demo dev | IndexedDB — **não** Postgres |

---

## 8. Grafos de bloqueio

| Se corrigir… | Bloqueia até… |
|--------------|---------------|
| RLS `invites` | Ajustar `inviteService` (RPC create?) |
| REVOKE `revoke_expired_subscriptions` | CRON-02 + job substituto |
| Apply 025 | Frontend `p_company_id` |
| Trocar policies companies | `platform_admin_roles` seed |
| Drop índice 013 | Migração dados links |