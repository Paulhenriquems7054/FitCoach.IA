# FASE 040 — Matriz de riscos

**Data:** 2026-12-03  
**Escala:** CRÍTICO > ALTO > MÉDIO > BAIXO  
**Evidência:** H = Hosted (H-039.1-M, SEC-025, 024.10); L = local; P = pendente — ver [FASE_040_1_RECONCILIACAO_EVIDENCIAS.md](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md)

---

## Matriz principal

| ID | Risco | Gravidade | Evidência | Superfície | Bloqueador go-live |
|----|-------|-----------|-----------|------------|-------------------|
| R-040-01 | Cross-tenant em `invites` (RLS off + grants DML/TRUNCATE) | **CRÍTICO** | H B-04/B-05 | PostgREST | **Sim** |
| R-040-02 | Escrita cliente em `user_subscriptions` com RLS incompleto | **CRÍTICO** | H SEC-02 | PostgREST | **Sim** |
| R-040-03 | `revoke_expired_subscriptions` EXECUTE PUBLIC | **CRÍTICO** | H SEC-01 | RPC | **Sim** |
| R-040-04 | Privilégio admin por `username` editável | **CRÍTICO** | H SEC-04 | companies, audit_logs | **Sim** |
| R-040-05 | `app_settings` UPDATE autenticado global | **ALTO** | H SEC-05 | PostgREST | **Sim** |
| R-040-06 | Consumo/limite com `p_user_id` arbitrário (003/Hosted) | **CRÍTICO** | H SEC-07 | RPC | **Sim** |
| R-040-07 | App multi-tenant sem objetos 022–025 no Hosted | **CRÍTICO** | H SEC-07 + 025 | App+RPC | **Sim** |
| R-040-08 | Trigger billing × redeem_join (022×023) | **CRÍTICO** | L | Postgres | **Sim** (se ambos apply) |
| R-040-09 | `insert_user_profile` / migrate SD sem titularidade | **ALTO** | L | RPC | Parcial |
| R-040-10 | `validate_master_code` para anon (Hosted histórico) | **ALTO** | H 024.4 | RPC | Parcial |
| R-040-11 | Resets globais EXECUTE PUBLIC | **ALTO** | H SEC-06 | RPC | **Sim** |
| R-040-12 | Convite aluno + join code (dois caminhos) | **MÉDIO** | L | UX/segurança | Não |
| R-040-13 | Índice um aluno ativo × multi academia | **ALTO** | **H** EV-12 (`idx_student_academy_one_active`) | DB | Migração M-5 antes de drop |
| R-040-24 | `get_active_licenses_count` EXECUTE amplo interpretado como leak | **BAIXO** | **H** EV-22 (invoker + RLS `company_licenses`) | RPC | Não tratar EXECUTE como prova de vazamento |
| R-040-25 | `company_licenses` SELECT via policy admin legado `gym_id` | **MÉDIO** | **H** EV-08 | PostgREST | Membership FSOT |
| R-040-14 | Demo `dev123` / IndexedDB bypass | **ALTO** | L LoginPage | Cliente | Staging |
| R-040-15 | UPDATE direto `users` billing (legado TS) | **ALTO** | L academiaLimits | API | Parcial |
| R-040-16 | Cupons legados até descontinuação | **MÉDIO** | L 021 | RPC | Não (preservar) |
| R-040-17 | `platform_admin_roles` não comprovado Hosted | **ALTO** | P EV-28 (H-039-10) | AuthZ | Antes policy swap |
| R-040-18 | `academias_id` fora trigger billing | **ALTO** | H relato + L 022 | users | Parcial |
| R-040-19 | Cron desconhecido (revoke/resets) | **ALTO** | P CRON-02 | pg_cron | Antes REVOKE |
| R-040-20 | Histórico treino amarrado a `gym_id` único | **MÉDIO** | L schema | Dados | Não imediato |
| R-040-21 | Falta convite admin Auth (produto) | **CRÍTICO** | L Fase 038 | Produto | Onboarding B2B |
| R-040-22 | Stripe/Cakto webhook secret / idempotência | **ALTO** | L edges | Ops | Operação |
| R-040-23 | `create_auth_user` em scripts manuais | **MÉDIO** | L | Ops | Não prod |

---

## Por domínio (Fase 040 pedido)

### Tabelas e RLS

| Tabela | Risco dominante | Gravidade |
|--------|-----------------|-----------|
| invites | R-040-01 | CRÍTICO |
| user_subscriptions | R-040-02 | CRÍTICO |
| users | R-040-04, R-040-15, R-040-18 | ALTO–CRÍTICO |
| companies | R-040-04, R-040-07 | CRÍTICO |
| app_settings | R-040-05 | ALTO |
| company_memberships (ausente H) | R-040-07 | CRÍTICO |
| student_academy_links | R-040-13 | ALTO |

### SECURITY DEFINER

| Função | Risco |
|--------|-------|
| revoke_expired_subscriptions | R-040-03 |
| verificar_limite_antes_uso (Hosted) | R-040-06 |
| migrate_*_from_local | R-040-09 |
| insert_user_profile_after_signup | R-040-09 |
| validate_master_code (anon H) | R-040-10 |
| reset_* legados | R-040-11 |

### Multi-tenant

| Tema | Risco |
|------|-------|
| Isolamento | R-040-01, R-040-04, R-040-06 |
| Capacidade concorrente | R-040-07, R-040-08 |
| Um índice global ativo | R-040-13 |

### Pagamentos

| Tema | Risco |
|------|-------|
| Webhooks (correto se service only) | R-040-22 |
| Cliente altera assinatura | R-040-02 |
| Job expiração conflitante | R-040-03, R-040-19 |

---

## Priorização de correção (P0–P3)

| Prioridade | IDs | Ação tipo |
|------------|-----|-----------|
| **P0** | R-040-01, 02, 03, 04, 06, 07, 08, 11 | SQL Hosted hardening + staging apply |
| **P1** | R-040-05, 09, 10, 13, 15, 17, 18, 19 | Migrations + app + seed admin |
| **P2** | R-040-12, 14, 16, 20 | Produto e dívida técnica |
| **P3** | R-040-22, 23 | Ops e limpeza scripts |

---

## Residual pós-correção (aceitável temporário)

- Cupons ativos com RPC apenas (021 aplicado).  
- Legado `student_academy_links` read-only até migração de dados.  
- Stub `redeem_academy_activation_code` (024) com redirect join no app.

---

## Legenda evidência

- **Confirmado Hosted:** citar consulta SEC/B-04/B-05 ou trecho FASE_025.  
- **Local only:** migration/TS inspecionado; **não** afirma paridade Hosted.  
- **Pendente:** executar [FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql) (suplementa H-039).