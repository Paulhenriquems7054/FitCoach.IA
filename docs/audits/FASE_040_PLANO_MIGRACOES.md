# FASE 040 — Plano de migrations e ordem de execução

**Data:** 2026-12-03  
**Escopo:** planejamento apenas. **Não** aplicar sem staging + backup + autorização.

Referência de ordem canônica: [docs/MIGRATIONS_BILLING_ORDER.md](../MIGRATIONS_BILLING_ORDER.md)

---

## Princípios

1. **Hosted estado conhecido ≠ repo** — primeiro hardening do que **já existe** no Hosted (SEC P0).  
2. **Join code (022–025b)** em **staging** antes de produção.  
3. Nunca revogar EXECUTE sem mapear chamadores (ver [FASE_040_MAPA_DEPENDENCIAS.md](./FASE_040_MAPA_DEPENDENCIAS.md)).  
4. Preservar Stripe, Cakto, histórico financeiro, cupons até fase de descontinuação.  
5. Cada fase acompanha rollout de **código** compatível (RPC signatures).

---

## Fase 0 — Baseline e reconciliação

| Passo | Ação | Saída |
|-------|------|-------|
| 0.0 | [FASE_040_1_RECONCILIACAO_EVIDENCIAS.md](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md) | Matriz EV-01…30 |
| 0.0b | [FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql) + [FASE_040_2_FECHAMENTO…](./FASE_040_2_FECHAMENTO_PENDENCIAS.md) | Fechar EV-04, EV-28, G-TRG, CRON, RPC |
| 0.1 | (Opcional) Arquivar exports H-039-01–12 em `FASE_039_HOSTED_RESULTADOS.md` | Linha a linha |
| 0.2 | Reconfirmar `invites` datados | Estado atual |
| 0.3 | CRON-02 (FASE_025_1) | Jobs ativos |
| 0.4 | Backup lógico + versões RPC | Rollback |

**Gate:** reconciliação assinada; **não** exige repetir 039.1 salvo mudança no Hosted.

---

## Fase 1 — P0 Hosted (objetos **já existentes**, sem 022)

Objetivo: reduzir superfície **sem** depender de join code.

| ID | Migration / script (novo ou idempotente) | Baseado em | Preserva |
|----|--------------------------------------------|------------|----------|
| M-1.1 | REVOKE EXECUTE PUBLIC em `revoke_expired_subscriptions` | FASE_025 P0-1 | Cron substituto pendente |
| M-1.2 | REVOKE DML/TRUNCATE `user_subscriptions` anon/authenticated + FORCE RLS opcional | 010 + 021 padrão | SELECT próprio |
| M-1.3 | RLS ON `invites` + políticas mínimas ou REVOKE client DML + staff só RPC | Novo DDL versionado | `025b` link_staff |
| M-1.4 | `app_settings`: drop policy UPDATE amplo; REVOKE authenticated | schema | Vazio OK |
| M-1.5 | REVOKE PUBLIC resets (`reset_daily_counters`, `reset_uso_mensal_alunos`) | 021 estilo | Cron |
| M-1.6 | Guards em migrate_* + REVOKE PUBLIC se existirem | Novo patch | migrationService |
| M-1.7 | `insert_user_profile`: assert `auth.uid()` + revogar anon se possível | 006 patch | Signup |

**Código paralelo (pós M-1.3):** refatorar `inviteService` para não INSERT direto (RPC `create_invite` futura ou só service_role).

**Risco regressão:** M-1.1 sem job → empresas vencidas; M-1.3 quebra staff até RPC.

---

## Fase 2 — Autorização plataforma (017 + policies)

| ID | Ação | Depende |
|----|------|---------|
| M-2.1 | Apply **017** (se ausente): `platform_admin_roles`, RPC context | H-039-10 |
| M-2.2 | Seed `platform_super_admin` via `grant_platform_role_service` (UUIDs humanos) | M-2.1 |
| M-2.3 | Substituir policies `companies`/`audit_logs` username → `current_user_has_platform_role` | M-2.2 |
| M-2.4 | 018 user insert hardening (se ausente) | 017 |

**Gate:** testes `017_platform_authorization_checks.sql` em staging.

---

## Fase 3 — Billing / consumo seguro (010–016)

| ID | Migration | Nota |
|----|-----------|------|
| M-3.1 | 010, 011, 012 (se baseline Hosted fraco) | Trigger billing |
| M-3.2 | 016 consumo B2C atômico | Coexiste até 025 |
| M-3.3 | 021 coupon hardening | Não remover cupons |
| M-3.4 | Shim temporário: `verificar_limite` 4-arg wrapper se app já deployado | Evitar downtime |

**Não** dropar overload 016 até M-4.4 validado.

---

## Fase 4 — Join code e multi-tenant (022 → 025b)

Ordem **obrigatória** (com 022b, 023, 023b, 024, 025, 025b):

| ID | Migration | Bloqueador |
|----|-----------|------------|
| M-4.1 | **022** join_code + memberships + trigger billing unificado | Resolver conflito 023 **antes** apply conjunto |
| M-4.2 | **022b** privilege join RPC | — |
| M-4.3 | **023** seat_role + redeem + get_user_company_links | Merge corpo redeem com ramo trigger 022 |
| M-4.4 | **023b** redeem_master owner | — |
| M-4.5 | **024** stub academy redeem | App já redireciona |
| M-4.6 | **025** usage + platform context v2 + consumo 4-arg | Drop 3-arg verify |
| M-4.7 | **025b** link_staff 3-arg + convite | DDL `invites` versionado anexo |

**Pré-requisitos Hosted:** `companies`, `company_licenses`, pgcrypto.

**DDL novo sugerido (não escrito nesta fase):** `0XX_invites_rls_baseline.sql` com CREATE IF NOT EXISTS + RLS.

---

## Fase 5 — Legado adesão 013 e índice único

| ID | Ação | Não fazer |
|----|------|-----------|
| M-5.1 | Congelar novos `redeem_academy_activation_code` reais (já 024 stub) | — |
| M-5.2 | Inventariar links `student_academy_links` active | — |
| M-5.3 | Backfill `company_memberships` | — |
| M-5.4 | Substituir `idx_student_academy_one_active` (confirmado Hosted EV-12) por regra multi-vínculo | **Não** drop sem M-5.3 |
| M-5.5 | Opcional: deprecar tabela links após migração | Manter histórico |

---

## Fase 6 — Cupons (descontinuação segura)

| ID | Ação |
|----|------|
| M-6.1 | Feature flag app: ocultar UI cupom |
| M-6.2 | Manter RPC + tabelas histórico |
| M-6.3 | Migration futura: arquivar `user_coupon_links` read-only service |
| M-6.4 | Comunicação clientes com cupom ativo |

---

## Fase 7 — Produto Auth (fora SQL puro)

| Item | Tipo |
|------|------|
| Convite admin e-mail Supabase Auth | Edge + email templates |
| Remover demo dev123 produção | Código |
| `resetPasswordForEmail` | LoginPage |
| Painel Master provisionamento | O-039 Fase 039 |

---

## Rollback

- Por fase: script GRANT/ policy inverso **somente emergência** (não restaurar PUBLIC em `revoke_expired_subscriptions` como estado desejado).  
- Join code: snapshot `pg_dump -s` pré M-4.1.

---

## Critérios de conclusão por fase

| Fase | Critério |
|------|----------|
| 1 | Pentest invites falha; anon não executa revoke/reset |
| 2 | Admin sem username; super admin via RPC |
| 4 | 2 alunos redeem concorrente última vaga; staff 3-arg |
| 5 | Aluno 2 academias sem violar UNIQUE |

---

## Pendências Hosted antes de qualquer apply

- Join code **ausente** (EV-16) — apply staging 022–025b.  
- Cron `revoke_expired_subscriptions` (CRON-02).  
- Arquivar exports H-039 (opcional).  
- `platform_admin_roles` (EV-28 / H-039-10).

Ver [FASE_040_PLANO_TESTES.md](./FASE_040_PLANO_TESTES.md).