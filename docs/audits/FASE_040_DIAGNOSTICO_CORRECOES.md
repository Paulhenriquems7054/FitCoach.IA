# FASE 040 — Diagnóstico e plano de correção (documentação only)

**Projeto:** FitCoach.IA — SaaS multi-tenant (academias, PT, alunos)  
**Data:** 2026-12-03  
**Modo:** Auditoria **local**; **nenhuma** implementação nesta fase.

**Referências de evidência Hosted (sem acesso nesta fase):**

| Fonte | Conteúdo utilizável |
|-------|---------------------|
| [FASE_024_10_AUDITORIA_FINAL…](./FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md) | **Confirmado:** `invites` RLS off, grants B-05 (incl. TRUNCATE), `schema_migrations` ausente; hipóteses trigger/redeem |
| [FASE_025_PLANO_CORRECAO…](./FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md) | **Confirmado pelo proprietário (SEC-01–07):** RPCs legadas, `user_subscriptions`, policies `username`, `app_settings`, consumo 003 vs app 025 |
| [FASE_039_AUDITORIA…](./FASE_039_AUDITORIA_HOSTED_READ_ONLY.md) | Pacote H-039; consolidação **H-039.1** |
| **[FASE_040_1_RECONCILIACAO…](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md)** | **Evidências Hosted reunidas** (H-039.1-M + SEC-025 + 024.10) |
| [FASE_025_1_EVIDENCIAS…](./FASE_025_1_EVIDENCIAS_COMPLEMENTARES.md) | Lacunas cron, matriz consumo/recarga (local) |

**Fase 039.1:** auditoria manual **realizada e analisada**; até 040.1 faltava documento dedicado no repo. Matriz canónica: [FASE_040_1_RECONCILIACAO_EVIDENCIAS.md](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md). Itens marcados **P** ainda carecem de export SQL arquivado linha a linha.

**Classificação geral pós-diagnóstico:** **INSEGURO / INCOMPLETO para go-live multi-tenant** até P0 Hosted + apply ordenado 010–025b em staging.

---

## 1. Problemas confirmados no Hosted

| ID | Achado | Impacto |
|----|--------|---------|
| H-C1 | `public.invites`: RLS desabilitado; 0 policies; DML+TRUNCATE para `anon`/`authenticated` (B-04/B-05) | Cross-tenant em convites; enumeração de `code` |
| H-C2 | `user_subscriptions`: RLS só SELECT próprio; grants DML+TRUNCATE em clientes (SEC-02) | Escrita de assinatura pelo cliente |
| H-C3 | `revoke_expired_subscriptions()`: DEFINER, EXECUTE PUBLIC, sem auth (SEC-01) | Cancelamento massivo / bloqueio por `gym_id` |
| H-C4 | Policies `companies`/`audit_logs` por `username` fixo (dev123, etc.) (SEC-04) | Escalação via UPDATE `username` |
| H-C5 | `app_settings`: SELECT público; UPDATE autenticado amplo (SEC-05) | Config global alterável |
| H-C6 | `reset_daily_counters` / `reset_uso_mensal_alunos`: EXECUTE PUBLIC (SEC-06) | Manipulação de contadores |
| H-C7 | `verificar_limite_antes_uso`: 3-arg invoker, `p_user_id` sem vínculo `auth.uid()` (SEC-07) | Consulta/reset para terceiros |
| H-C8 | Ausência comprovada (SEC-025 / H-039-01): join_code, `company_memberships`, `academy_consume_usage`, RPCs 022–025 | App atual **não alinha** com Hosted |
| H-C9 | `schema_migrations` ausente (024.3) | Histórico de apply inconclusivo |
| H-C10 | `idx_student_academy_one_active` **presente** (H-039.1) | Bloqueia múltiplos vínculos `active` por aluno no modelo 013 |
| H-C11 | `company_licenses`: **RLS on**; policies proprietário, admin legado (`gym_id`/`gym_role`), titular (`user_id`) (H-039.1) | SELECT não irrestrito; admin legado frágil |
| H-C12 | `get_active_licenses_count`: **não** SECURITY DEFINER (H-039.1) | Contagem limitada pela RLS do invoker — EXECUTE amplo ≠ vazamento automático |

---

## 2. Problemas no repositório local (independentes de apply)

| ID | Achado | Onde |
|----|--------|------|
| L-C1 | `invites`: INSERT/SELECT/UPDATE direto no cliente | `inviteService.ts` |
| L-C2 | DDL `invites` não versionado em `supabase/migrations/` | Só `025b` referencia `%ROWTYPE` |
| L-C3 | Conflito lógico `022` trigger × `023` redeem (`redeem_join` vs UPDATE tenant) | Migrations 022+023 |
| L-C4 | `idx_student_academy_one_active` (013) vs multi-vínculo (`company_memberships` 022) | Dois modelos coexistem |
| L-C5 | `insert_user_profile_after_signup`: SD, GRANT anon; **corpo não valida** `p_user_id = auth.uid()` | 006 vs comentário |
| L-C6 | `migrate_*_from_local`: SD sem checagem de titularidade | `migration_migrar_indexeddb_para_supabase.sql` |
| L-C7 | `create_auth_user` em scripts manuais (não migration numerada) | `create_default_users_complete.sql` |
| L-C8 | Demo IndexedDB `dev123` / senha fixa na LoginPage | `LoginPage.tsx`, `databaseService.ts` |
| L-C9 | Múltiplos UPDATE diretos em `users` (billing/voz) | `academiaLimitsService.ts`, `usageLimitService.ts`, `LoginPage.tsx` |
| L-C10 | `academiaLimitsService` exige RPC 4-arg / `academy_consume_usage` 3-arg (025) | Quebra se Hosted = SEC-07 |

---

## 3. Divergências Hosted × repositório

| Domínio | Hosted (evidência) | Repo (alvo) | Risco |
|---------|-------------------|-------------|-------|
| Adesão aluno | 013 + `student_academy_links` + índice 1 ativo | Join code + `company_memberships` | Fluxo duplo no app |
| Consumo academia | 003/016 3-arg, sem `company_monthly_usage` | 025/025b 4-arg + lock | IA academia falha ou bypass |
| Staff | `invites` exposto | `link_staff` 3-arg + convite | Staff OK só pós-RLS |
| Plataforma | Policies username | `platform_admin_roles` (017/025) | Lockout se trocar policy sem seed |
| Master/B2B | `validate_master_code` anon (histórico 024.4) | 022b REVOKE anon; 023b owner-only | Enumeração no Hosted |
| Migrations | Objeto 022–025 ausente | Pacote completo em disco | Apply parcial perigoso |

---

## 4. Hipóteses / pendências (após 039.1)

- Corpo integral `protect_users_billing_columns` / conflito 022×023 no Hosted (**relato** `academias_id`; export G-TRG-01 pendente arquivar).  
- `platform_admin_roles`: existência/população (H-039-10 — **P** na reconciliação).  
- `cron.job` chama `revoke_expired_subscriptions` ou resets (CRON-02).  
- Revalidação datada `invites` pós-coleta 024.10.  
- `academies`: grants/policies completos (export H-039-12 **P**).  
- Overloads `link_staff` / consume (join code ausente reduz urgência até apply).

---

## 5. Auditoria 2.1 — Tabelas e RLS (repo)

| Tabela | RLS no repo numerado | Policies / grants (intenção) | App | Hosted |
|--------|---------------------|------------------------------|-----|--------|
| **academies** | Tabela no Hosted (H-039.1); políticas detalhadas **P** | Variável | `AdminDashboardPage` SELECT | EV-04 |
| **invites** | **Ausente** DDL | Nenhuma | INSERT/SELECT/UPDATE cliente | **CRÍTICO** H-C1 |
| **app_settings** | `rls_policies.sql`: SELECT all, UPDATE authenticated | Aberta | Nenhum TS | **CRÍTICO** H-C5 |
| **companies** | 022 SELECT limitado; policies username legado | Mistura legado/022 | `companyService`, webhooks | SEC-04 + H-039-09 |
| **company_licenses** | **Hosted:** RLS on; policies owner + admin legado + própria licença (EV-07/08); repo 023 `seat_role` não aplicado | SELECT filtrado | master, `get_active_licenses_count` (invoker) | Não confundir grant EXECUTE com leak |
| **users** | 010 trigger billing; 017/018 INSERT guard; políticas INSERT `auth.uid()=id` | UPDATE amplo se grants | Muitos `.from('users')` | H-039-08 |
| **student_academy_links** | 013 + **Hosted:** `idx_student_academy_one_active` confirmado (EV-12) | SELECT own; 1 active global | legado 013 RPCs | **Impede** multi-academia até migração |
| **academy_subscriptions** | 013: SELECT linked student | Sem write client | legado activation | H-039-12 |
| **user_subscriptions** | 010 SELECT own; **sem** REVOKE DML grants no 010 | `rls_policies` cria write policies | `subscriptionService` | **CRÍTICO** H-C2 |
| **company_memberships** | 022: RLS on, SELECT only authenticated | RPC mutate | `userCompanyLinksService` | **Ausente** Hosted (025) |

**Acesso cruzado entre tenants (design atual Hosted):** `invites` sem RLS; `companies` por username; `verificar_limite` com `p_user_id` arbitrário; campos únicos `users.gym_id`/`academy_id` para multi-vínculo.

---

## 6. Auditoria 2.2 — Funções SECURITY DEFINER (resumo)

Documentação detalhada por função: [FASE_040_MAPA_DEPENDENCIAS.md](./FASE_040_MAPA_DEPENDENCIAS.md) § Funções.

| Função | Finalidade | Chamadores | Papéis | Auth / titularidade | search_path | Risco principal |
|--------|------------|------------|--------|---------------------|-------------|---------------|
| `create_auth_user` | Criar auth+profile em script | Scripts SQL manuais | service/postgres | N/A script | legado | Conta arbitrária |
| `insert_user_profile_after_signup` | Perfil pós-signup | `supabaseService` signup | anon, authenticated | **Fraca** (sem assert uid) | public | Perfil alheio |
| `migrate_chat_messages_from_local` | Import chat | `migrationService` | ? EXECUTE | **Nenhuma** vs `p_user_id` | legado | Injeção em outro uid |
| `migrate_weight_history_from_local` | Import peso | `migrationService` | ? EXECUTE | **Nenhuma** | legado | Idem |
| `revoke_expired_subscriptions` | Expirar B2B | cron? (não TS) | **PUBLIC** Hosted | **Nenhuma** | legado | P0 cancelamento |
| `validate_master_code` | Validar master | `masterCodeService` | anon Hosted / auth local | Código só | 011 | Enumeração |
| `redeem_master_code` | Resgatar master | `masterCodeService` | authenticated | 023b: owner only (local) | 023b | Aluno com master |
| `preview_b2b_code` | Preview B2B | `b2bCodeService` | authenticated | código | 011 | Info leak |
| `validate_and_apply_coupon` | Cupom | `couponService`, `supabaseService` | authenticated | GUC coupon | 020/021 | Plano forjado se EXECUTE wide |
| `activate_b2b_code` | B2B activate | `b2bCodeService` | authenticated | código | 011 | Tenant fields |
| `apply_paid_recharge` | Recarga paga | `rechargeService` | authenticated | uid + row | 011/021 | Duplicata idempotente |
| `apply_paid_recharge_service` | Idem service | Cakto/stripe path | service_role | role check | 012 | OK se só service |
| `processar_recarga_paga` | Legado academia | `recargaService` (guarded) | service_role (021) | legado 003 | 003/021 | Cliente não deve chamar |
| `register_and_apply_cakto_recharge` | Webhook Cakto | `cakto-webhook` | service_role | transaction id | 012 | OK |
| `increment_voice_balance` | Voz | Nenhum TS | service_role (012) | fraco em script solto | 012 | Voice upsell |

**Regra de correção:** não revogar EXECUTE antes de mapear todos os chamadores (webhooks, cron, signup, migração).

---

## 7. Proteção de contas e perfis (plano)

| Requisito | Estado | Correção recomendada |
|-----------|--------|----------------------|
| Só próprio perfil | Parcial: RLS INSERT `auth.uid()`; RPC signup fraca; muitos UPDATE client | Aplicar **018** + validar `insert_user_profile` com `auth.uid()`; `update_own_profile` (017) |
| Sem admin via frontend | Parcial: trigger 018 bloqueia gym_role; metadata signup | Remover `role`/`plan_type` confiáveis do JSONB cliente |
| Auth confiável | Supabase Auth OK | Eliminar demo `dev123`; convite admin = **Auth invite email** (produto ausente Fase 038) |
| Convite admin individual | **Ausente** | Edge `inviteUser` + sem senha no form admin |
| Join code só adesão | Parcial: `acceptInvite` rejeita student; ainda cria convite aluno | UI: parar `createInvite` student; só join code |
| Código compartilhado não é login | OK conceito | Reforço comunicação + desativar student invites |

---

## 8. Arquitetura multi-tenant (proposta, sem execução)

**Fonte única de vínculo (alvo repo):** `company_memberships` + `company_licenses.seat_role` + `consumes_seat` (023).

**Legado a adaptar (não remover de imediato):**

- `student_academy_links` + `idx_student_academy_one_active` (013).  
- RPC `redeem_academy_activation_code` / `get_student_academy_access` (013–015).  
- Campos singleton `users.gym_id`, `academy_id`, `academias_id`, `gym_role`, `tenant_role`.

**Evolução proposta:**

1. **Fase dados:** manter links legados read-only; novos vínculos só via join/redeem 022–023.  
2. **Índice 013:** substituir por **UNIQUE parcial por (user_id, academy_id)** ou por **company_id** em `company_memberships` (já existe `unique_company_membership_user`).  
3. **Capacidade:** manter `FOR UPDATE` em redeem 022/023; consumo atômico 025b.  
4. **Staff/PT:** `consumed_seat = false` em memberships staff; aluno `student` license consome vaga.  
5. **Histórico:** `gym_id` em tabelas de treino deve migrar para `company_id` context na sessão (`ActiveCompanyContext`).  
6. **Identidade única:** 1 `auth.users.id`; N memberships.

Ver dependências: [FASE_040_MAPA_DEPENDENCIAS.md](./FASE_040_MAPA_DEPENDENCIAS.md).

---

## 9. Pagamentos e assinaturas

Preservar Stripe (`stripe-webhook`), Cakto (`cakto-webhook`, `register_and_apply_cakto_recharge`), tabelas `recharges`/`user_subscriptions`, job `check-subscription-renewals`.

**Proibição:** nenhum benefício ativado só por payload frontend — usar RPC + webhooks service_role + `apply_paid_recharge*`.

**Conflito:** `revoke_expired_subscriptions` vs Edge renewal — separar B2C e B2B antes de reativar jobs.

---

## 10. Cupons e legado

- Tabelas: `coupons`, `user_coupon_links` — **021** REVOKE client; RPC `validate_and_apply_coupon`, `preview_coupon_code`.  
- Descontinuação: fase dedicada após join code estável; manter histórico em `user_coupon_links`; não dropar até migrar planos.  
- Usernames `dev123`/`Administrador`: substituir policies por `platform_admin_roles` + seed manual UUID (sem inventar IDs neste plano).

---

## 11. Ordem segura de execução (visão)

Ver detalhe: [FASE_040_PLANO_MIGRACOES.md](./FASE_040_PLANO_MIGRACOES.md).

1. Arquivar exports H-039 (opcional) + reconfirmar invites datados; ver FASE_040_1.  
2. P0 Hosted sem join code (revoke perigosas, RLS invites, subscriptions, app_settings).  
3. Staging apply 010→025b com checklist D-CAT.  
4. Shim consumo se produção ainda 016 (até cutover).  
5. Código: convites staff-only RPC; remover demo dev; migração signup.  
6. Multi-tenant: índice 013 + dados legados.  
7. Cupons / desativação 013 redeem stub.  
8. Produto: convite admin Auth.

---

## 12. Riscos de regressão

- Revogar `revoke_expired_subscriptions` sem job substituto → empresas vencidas ativas.  
- RLS `invites` sem ajustar `inviteService` → staff onboarding quebra.  
- Apply 025 com frontend antigo → RPC signature mismatch.  
- Remover policy username antes de seed `platform_admin_roles` → lockout admin.  
- Drop índice 013 sem migrar alunos multi-academia → violação UNIQUE no redeem.

---

## 13. Pendências manuais Hosted

Executar: `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`, `FASE_024_10_2_HOSTED_READ_ONLY.sql` (INV-B-04/B-05, G-TRG-01, JOIN-REDEEM-01), consultas CRON-02 em FASE_025_1.

---

## 14. Confirmações

- Nenhum acesso ao Supabase Hosted nesta fase.  
- Nenhum commit/push/deploy/migration aplicada.  
- Nenhum arquivo de código ou SQL de migration alterado.

**Aguardar autorização expressa para implementação.**