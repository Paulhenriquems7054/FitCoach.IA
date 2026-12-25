# FASE 1.2.8 — Homologação Hosted READ-ONLY (documento de análise)

**Projeto:** FitCoach.IA  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Data:** 23/12/2026  
**Modo:** preparação local; **Hosted não consultado nesta entrega.**

**Artefatos:**

| Artefato | Caminho |
|----------|---------|
| Pacote SQL | [`docs/sql/FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.sql`](../sql/FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.sql) |
| Runbook | [`FASE_1_2_8_RUNBOOK_HOMOLOGACAO_HOSTED.md`](FASE_1_2_8_RUNBOOK_HOMOLOGACAO_HOSTED.md) |

**Continuidade:** Fases 1.2.4 (RLS Hosted), 1.2.5 (`is_company_payment_allowed`), 1.2.6 e 1.2.7 (Trusted Billing).

**Status desta fase:** `PACOTE PREPARADO — HOMOLOGAÇÃO HOSTED PENDENTE`

---

## A. Escopo

### A.1 Analisado localmente (documentação)

- Migrations: `053_user_insert_onde2_hosted_align.sql`, `060_ia_byok_profile_gate_align_student_ai_profile.sql`, `061_ia_byok_profile_gate_b2c_and_self_sync.sql`.
- Relatórios: `FASE_1_2_6_AUDITORIA_TRUSTED_BILLING_READ_ONLY.md`, `FASE_1_2_7_REVISAO_TRUSTED_BILLING_READ_ONLY.md`.
- Ocorrências no repositório de: `app.trusted_billing_mutation`, `app.billing_trusted_uid`, kinds (`profile_update`, `redeem_*`, `usage_consume`, etc.), trigger `protect_users_billing_columns`, campos `access_blocked` / `blocked_*`.
- Edges (somente referência para R7): `cakto-webhook`, `stripe-webhook`, `check-subscription-renewals` — uso de `service_role` documentado na 1.2.7.

### A.2 A verificar manualmente no Hosted (via H1–H8)

- Corpo **real** de `protect_users_billing_columns()` e trigger `trg_protect_users_billing_columns`.
- Existência e GRANTs de `prepare_student_ai_byok_profile()`.
- Presença textual dos kinds 060/061 no trigger vs funções que os setam.
- Policies RLS e GRANTs em `public.users` (incl. colunas prioritárias).
- Histórico `supabase_migrations` (se existir).
- Inventário de funções com `set_config` / `current_setting` para GUCs de billing.

### A.3 Fora de escopo

- Aplicar correções em 053/060/061.
- Alterar GRANTs, policies, trigger ou Edge Functions.
- Testes funcionais com JWT ou RPC de negócio.
- Modelo A — Fase 2.

---

## B. Evidências locais (repositório — não prova Hosted)

### B.1 Migration 053 (referência)

- Trigger `BEFORE INSERT OR UPDATE` em `public.users`.
- Ramo **R0:** `auth.role() = 'service_role'` → bypass.
- **R6:** `profile_update` + `auth.uid()` = `billing_trusted_uid` → checa só **`profile_billing_cols` (8)** → **`RETURN NEW`** antes de R7/R8.
- **R8:** `protected_cols` **(32)** quando R6/R5 não retornam cedo.
- Whitelist R5: `redeem_master`, `redeem_join`, `b2b_code`, `webhook`, `recharge_apply`, `coupon_apply`, `trial_server`, `usage_consume` (+ sub-ramo `redeem_join`).
- **Sem** `prepare_student_ai_byok_profile` nem `ia_byok_gate_align_060` na whitelist.

### B.2 Migration 060

- Gate `_student_ai_individual_profile_gate` (substituído por 061).
- DO block: `set_config(..., 'ia_byok_gate_align_060')` e UPDATE em massa de `gym_role`/`tenant_role` para titulares de `company_licenses`.

### B.3 Migration 061

- `prepare_student_ai_byok_profile()` — **SECURITY DEFINER**, **GRANT authenticated**.
- GUC: kind `prepare_student_ai_byok_profile` + `billing_trusted_uid = uid::text`.
- UPDATE em `tenant_role` / `gym_role` com preservação de staff.

### B.4 Conclusões locais 1.2.7 (hipóteses para Hosted)

| # | Ponto | Classificação local |
|---|--------|---------------------|
| 1 | R6 retorna antes de R7/R8 | **Confirmado** no texto da 053 |
| 2 | 24 colunas só em `protected_cols` não checadas em R6 | **Confirmado** no desenho 053 |
| 3 | 061 kind ∉ whitelist 053 | **Falha comprovada no repo** se 053 ativa |
| 4 | 060 backfill kind ∉ whitelist 053 | **Falha comprovada no repo** se 053 ativa na mesma ordem |
| 5 | `access_blocked`, `blocked_*` fora de `protected_cols` | **Confirmado** no corpo 053 |
| 6 | `update_own_profile` único `profile_update` no repo | **Confirmado** (grep migrations) |

### B.5 Funções que definem GUCs (mapa resumido)

| Kind | Função exemplo (local) | EXECUTE cliente |
|------|-------------------------|-----------------|
| `auth_profile_provision` | `handle_new_user` | não (trigger auth) |
| `trusted_user_provision` | `ensure_public_user_profile_from_auth` | **revogado** |
| `profile_update` | `update_own_profile` | **authenticated** |
| `redeem_master` | `_redeem_master_code_apply` / `redeem_master_code` | authenticated (wrapper) |
| `redeem_join` | join code RPCs (022–057) | via RPC específica |
| `usage_consume` | `consume_b2c_*`, academia consume | authenticated |
| `recharge_apply` | `apply_paid_recharge` | authenticated |
| `ia_byok_gate_align_060` | apenas DO em 060 | não |
| `prepare_student_ai_byok_profile` | 061 | **authenticated** |

### B.6 Função que lê GUCs

- `protect_users_billing_columns()` — `current_setting('app.trusted_billing_mutation', true)` e `billing_trusted_uid`.

---

## C. Evidências Hosted

| Bloco | Resultado esperado | Status |
|-------|-------------------|--------|
| H1 | Definição integral + metadados do trigger fn | **Pendente** |
| H2 | `trg_protect_users_billing_columns` instalado/habilitado | **Pendente** |
| H3 | Kinds no corpo vs 060/061 | **Pendente** |
| H4 | `prepare_student_ai_byok_profile` + GRANTs | **Pendente** |
| H5 | Migrations 053/060/061 no histórico | **Pendente** / possível `NÃO CONFIRMADO` |
| H6 | RLS + policies UPDATE | **Pendente** |
| H7 | GRANTs tabela/coluna | **Pendente** |
| H8 | Inventário funções GUC | **Pendente** |

*Preencher após execução manual e anexar ao runbook.*

---

## D. Matriz de riscos

| ID | Risco | Evidência necessária | Status |
|----|-------|----------------------|--------|
| R1 | R6 retorna antes de R7/R8 | H1 (definição integral) | **Não confirmado** (Hosted) |
| R2 | Kind 061 incompatível com whitelist 053 | H1, H3, H4 | **Não confirmado** |
| R3 | Kind 060 incompatível com 053 / falha de apply | H1, H3, H5 | **Não confirmado** |
| R4 | Campos sensíveis fora de `protected_cols` | H1 + lista local vs H7 | **Não confirmado** |
| R5 | UPDATE direto em `access_blocked` | H6, H7 | **Não confirmado** |
| R6 | GUCs configuráveis por caminhos client | H8 | **Não confirmado** |
| R7 | Bypass por `service_role` nas Edges | H8 + revisão Edges (1.2.7) | **Não confirmado** (Hosted); desenho **inconclusivo** |
| R8 | Divergência repo vs Hosted | H3, H4, H5 | **Não confirmado** |
| R9 | Privilégios excessivos em `users` | H6, H7 | **Não confirmado** |

---

## E. Classificação (após Hosted)

Utilizar **somente** após revisão dos resultados:

- **Confirmado**
- **Não confirmado**
- **Inconclusivo**
- **Não aplicável**

Nenhum item da matriz D deve ser marcado **Confirmado** nesta entrega (pacote preparado apenas).

---

## F. Critérios de conclusão

A Fase 1.2.8 **como homologação** só se encerra quando:

1. Os oito blocos H1–H8 forem executados (ou documentados como falha justificada).
2. Evidências forem revisadas por humano responsável.
3. A matriz D for atualizada com classificação §E.
4. For emitido parecer explícito sobre compatibilidade 053 × 060 × 061 **no catálogo live**.

**Estado atual:** `PACOTE PREPARADO — HOMOLOGAÇÃO HOSTED PENDENTE`

---

## G. Validação local do pacote (Cursor — 1.2.8)

| Verificação | Resultado |
|-------------|-----------|
| SQL apenas leitura (sem DDL/DML proibido) | Revisão estática — ver relatório final Cursor |
| Funções de negócio invocadas no SQL | Não |
| SQL executado no Hosted nesta fase | Não |
| Resultados Hosted inventados neste doc | Não (seção C pendente) |
| Migrations/código alterados | Não |

---

## H. Limitações conhecidas

1. **H3** detecta substring no corpo; não prova ordem de execução nem equivalência ao arquivo 053 local.
2. **H5-C** pode falhar se `supabase_migrations.schema_migrations` não existir — comportamento esperado.
3. **H8-A/B** chamam `pg_get_functiondef` em muitas funções; objetos sem permissão podem gerar erro pontual.
4. **H7** não substitui teste de autorização efetiva (RLS + trigger + JWT).
5. Dump `backup_supabase.sql` (2026-12-14) não substitui catálogo atual pós-060/061.

---

*Documento preparado na Fase 1.2.8 — aguardar resultados H1–H8.*