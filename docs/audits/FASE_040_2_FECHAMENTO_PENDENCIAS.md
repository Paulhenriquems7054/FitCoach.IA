# FASE 040.2 — Fechamento das pendências de evidência Hosted

**Projeto:** FitCoach.IA  
**Data:** 2026-12-03  
**Modo:** READ-ONLY documental — **Cursor não acessou nem executou SQL no Supabase Hosted**

**Documento canónico de evidências:** [FASE_040_1_RECONCILIACAO_EVIDENCIAS.md](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md)  
**Pacote de coleta desta fase:** [docs/sql/FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql)

---

## 1. Objetivo e escopo

Fechar **rastreabilidade** das pendências EV da Fase 040.1, preparar consultas READ-ONLY adicionais e separar:

- evidências **já confirmadas** (H-039.1-M, SEC-025, 024.10);
- evidências **a coletar** manualmente com o pacote 040.2;
- itens **não verificáveis** sem extensão/permissão (ex.: `cron.job`).

**Não é implementação** de correções, migrations ou código.

---

## 2. Arquivos consultados (revisão documental)

| Arquivo | Encontrado |
|---------|------------|
| `docs/audits/FASE_040_1_RECONCILIACAO_EVIDENCIAS.md` | Sim |
| `docs/audits/FASE_040_DIAGNOSTICO_CORRECOES.md` | Sim |
| `docs/audits/FASE_040_MATRIZ_RISCOS.md` | Sim |
| `docs/audits/FASE_040_MAPA_DEPENDENCIAS.md` | Sim |
| `docs/audits/FASE_040_PLANO_MIGRACOES.md` | Sim |
| `docs/audits/FASE_040_PLANO_TESTES.md` | Sim |
| `docs/sql/FASE_039_HOSTED_READ_ONLY.sql` | Sim |
| `docs/audits/FASE_025_PLANO_CORRECAO_SEGURANCA_HOSTED.md` (SEC-025) | Sim |
| `docs/audits/FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md` | Sim |
| `docs/audits/FASE_025_1_EVIDENCIAS_COMPLEMENTARES.md` (modelo CRON) | Sim |
| `docs/audits/FASE_039_HOSTED_RESULTADOS.md` ou grids H-039 exportados | **Não** |
| `docs/audits/FASE_039_1_*.md` | **Não** (consolidado em 040.1) |

---

## 3. Pendências revisadas — situação após 040.2

| EV / ID | Pendência (040.1) | Evidência já existente | Consulta 040.2 | Situação documental |
|---------|-------------------|------------------------|----------------|---------------------|
| EV-28 | `platform_admin_roles` | Não confirmado nos SEC-01–07 | EV-28-A…I | **Aberta** até coleta manual |
| EV-04 | Policies `academies` | Só “tabela presente” | EV-04-A…G | **Aberta** |
| EV-23/24 | Corpo `protect_users_billing_columns` | Flags parciais / relato `academias_id` | G-TRG-040-* | **Aberta** (corpo integral) |
| CRON-02 | Jobs `revoke_expired_*` | Nenhuma (025.1) | CRON-02-01…04 | **Aberta** (pode ser NV se sem pg_cron) |
| EV-25–27, 20–21, 14–15 | RPCs overloads / ACL | SEC + apêndices parciais | RPC-PEND-* | **Aberta** |
| EV-01–02 | `invites` | 024.10 B-04/B-05 | EV-01-R | **Confirmada** (revalidar data opcional) |
| EV-05–11, 16–19 | SEC críticos | SEC-025 | H-039 parcial em 039.1 | **Confirmada** salvo mudança posterior |
| EV-12 | Índice um active | H-039.1 | EV-12-A/B | **Confirmada** estrutura; reconfirmar índice |
| Grids H-039-01…12 | Export linha a linha | Ausente no repo | GRID-COVERAGE | **Aberta** (arquivo opcional) |

---

## 4. Evidências já existentes (não recriar)

Fontes: [FASE_040_1](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md) EV-01…30.

Destaques **confirmados** sem nova coleta obrigatória para planejar P0:

- `invites` RLS off + grants amplos (EV-01/02).  
- `user_subscriptions` grants vs RLS (EV-11).  
- `revoke_expired_subscriptions` DEFINER + EXECUTE PUBLIC (EV-19).  
- Policies `companies` por username (EV-05).  
- `app_settings` aberto (EV-10).  
- Join code / `company_memberships` **ausentes** (EV-16).  
- `company_licenses` RLS + policies legado (EV-07/08).  
- `get_active_licenses_count` invoker (EV-22).  
- `idx_student_academy_one_active` presente (EV-12).

**Limitação:** não há ficheiro com grids completos H-039 para auditoria célula a célula.

---

## 5. Evidências ainda ausentes

1. Export arquivado **H-039-01 … H-039-12** (sugerido: `docs/audits/FASE_039_HOSTED_RESULTADOS.md`).  
2. Resultados **EV-28** (existência 017 no Hosted + contagem por `role`/`status`).  
3. Estado **EV-04** `academies` (RLS off/on, policies, grants).  
4. **`pg_get_functiondef`** Hosted de `protect_users_billing_columns` vs repo 022/018.  
5. **CRON-02** — presença e comandos de jobs.  
6. **ACL/overloads** atualizados de RPCs pós-setup (RPC-PEND).  
7. Corpos Hosted de `redeem_academy_activation_code` (stub 024 vs 013).

---

## 6. Consultas SQL preparadas (FASE 040.2)

| Bloco | ID | Objetivo | Resultado a preservar |
|-------|-----|----------|----------------------|
| META-040.2 | Contexto | `session_role`, versão PG |
| EV-28-A…I | `platform_admin_roles` | estrutura, RLS, policies, grants, índices, agregado sem UUID |
| EV-04-A…G | `academies` | RLS forced, policies, grants, triggers |
| G-TRG-040-* | Trigger billing | catálogo, flags, triggers, dependências |
| G-UC-040 | GUC billing | quem seta/lê GUCs (indicadores) |
| CRON-02-* | pg_cron | extensão, jobs redigidos, histórico |
| RPC-PEND-* | RPCs pendências | overloads, prosecdef, ACL |
| EV-12-* | `student_academy_links` | índice + constraints |
| EV-01-R / EV-11-R | Reconfirmação | invites / subscriptions |
| GRID-COVERAGE | Inventário boolean | mapa objetos públicos |

**Notas:**

- `EV-28-H` usa `GROUP BY role, status` — **não** expõe `user_id`.  
- `CRON-02-03` falha se schema `cron` inexistente — **registrar erro**.  
- `G-TRG-040-B` corpo grande — export privado.  
- Não consultar **valores** de `app_settings`.  
- Não usar `schema_migrations` como prova de apply.

---

## 7. Limitações de acesso

- Cursor **sem** conexão ao Hosted.  
- Consultas **preparadas** ≠ evidência coletada até o proprietário executar.  
- `pg_cron` / `cron.job` pode não existir no projeto.  
- `create_auth_user` pode **não** existir se nunca rodou script manual.  
- GUC `app.trusted_billing_mutation`: cliente **não** pode chamar `set_config` via PostgREST da mesma forma que RPC `SECURITY DEFINER`; análise de bypass exige corpo Hosted + papel do chamador — **não** declarar explorável só por flag ILIKE.

### Repositório local — GUCs (referência comparativa)

| Origem | Valores `trusted_billing_mutation` usados |
|--------|-------------------------------------------|
| 011 / legado | `redeem_master`, `b2b_code`, `recharge_apply`, `webhook` |
| 022 / 023 redeem | `redeem_join` |
| 016 / 025 consume | `usage_consume` |
| 017 profile | `profile_update` |

Trigger `protect_users_billing_columns` (repo 022) lê `current_setting('app.trusted_billing_mutation', true)` e compara `trusted_uid` com `auth.uid()` no ramo aplicável — **confirmar no Hosted** via G-TRG-040-B.

---

## 8. Riscos que permanecem abertos (até implementação autorizada)

| Risco | EV | Bloqueador go-live |
|-------|-----|-------------------|
| `invites` exposto | 01/02 | **Sim** |
| `user_subscriptions` DML grants | 11 | **Sim** |
| `revoke_expired_subscriptions` PUBLIC | 19 | **Sim** |
| Sem join code 022–025 | 16 | **Sim** (app atual) |
| Consumo 003 vs 025 | 17/18 | **Sim** |
| Username admin companies | 05 | **Sim** |
| `app_settings` | 10 | **Sim** (futuro) |
| Multi-vínculo vs índice 013 | 12 | **Sim** (pós-join) |
| Platform admin indefinido | 28 | **Sim** (troca policy) |
| Academies RLS | 04 | **Depende** coleta |

---

## 9. Pré-requisitos para implementação (matriz)

| Item | Evidência necessária | Situação (documental) | Bloqueia implementação? | Próxima ação |
|------|----------------------|----------------------|-------------------------|--------------|
| Segurança `invites` | EV-01-R atual | Confirmada (024.10); opcional re-R | **Sim** (P0) | P0 migration RLS após 040.2 |
| Segurança `user_subscriptions` | EV-11-R | Confirmada SEC | **Sim** (P0) | REVOKE grants |
| SD + EXECUTE `revoke_expired_*` | RPC-PEND + CRON-02 | Aberta | **Sim** | Coletar; job antes de REVOKE |
| `app_settings` | SEC-05 | Confirmada | **Sim** (P0) | Policy |
| RPC signup/migrate | RPC-PEND-02 | Aberta | **Sim** (P1) | Corpo + ACL Hosted |
| `platform_admin_roles` | EV-28 | Aberta | **Sim** (antes policy swap) | EV-28 + seed manual |
| Policies `academies` | EV-04 | Aberta | Condicional | EV-04-G |
| Trigger billing | G-TRG-040-B | Aberta | **Sim** (P0 apply 022) | Diff corpo |
| Índice um active | EV-12 | Confirmada | **Sim** (multi-vínculo) | Plano M-5 |
| Join code / memberships | GRID-COVERAGE | Confirmada ausência | **Sim** | Staging 022–025b |
| Consistência app | EV-16/17/18 | Confirmada divergência | **Sim** | Shim ou apply + deploy |
| Convite admin Auth | Produto 038 | Ausente | **Sim** (onboarding) | Fase produto |
| Grids H-039 arquivados | FASE_039_RESULTADOS | Ausente | Não bloqueia plano | Arquivar CSV |

**Separação de frentes:**

- **Frente A — P0 segurança legado** (invites, subscriptions, revoke, app_settings, RPC migrate): pode planejar sem apply join code.  
- **Frente B — multi-tenant 022–025b** (join code, consume, índice 013, `platform_admin_roles`): exige EV-28, G-TRG integral e staging.

---

## 10. Checklist de coleta manual (proprietário)

1. Abrir Supabase SQL Editor — projeto **produção** ou **staging** (preferir staging).  
2. Executar [FASE_040_2_HOSTED_READ_ONLY.sql](../sql/FASE_040_2_HOSTED_READ_ONLY.sql) **bloco a bloco**.  
3. Para cada ID, colar **resumo** (3–10 linhas) ou CSV em mensagem/`FASE_039_HOSTED_RESULTADOS.md`.  
4. Erros `42P01` / `permission denied` → copiar mensagem integral.  
5. **G-TRG-040-B**: anexar ficheiro **privado** se necessário para diff 022.  
6. **CRON-02**: se sem pg_cron, anotar “NV”.  
7. Não executar RPCs mutáveis nem INSERT de teste.

**Ordem recomendada:** META → GRID-COVERAGE → EV-28 → EV-04 → G-TRG-040 → G-UC-040 → CRON-02 → RPC-PEND → EV-12 → EV-01-R/11-R.

---

## 11. Mapeamento H-039 → EV (grids ausentes)

| H-039 bloco | EV relacionadas | Arquivo fonte coleta |
|-------------|-----------------|----------------------|
| H-039-01 | 16, 17, 18, 20, 21, 30 | `FASE_039` + RPC-PEND |
| H-039-04 | 07, 08, 09, 22 | `FASE_039` |
| H-039-07 | 01, 02, 03 | 039 + EV-01-R |
| H-039-08 | 23, 24 | 039 + G-TRG-040 |
| H-039-09 | 05, 06 | `FASE_039` |
| H-039-10 | 28 | **EV-28** (040.2) |
| H-039-12 | 04, 12, 13 | **EV-04**, EV-12 |

---

## 12. Atualizações posteriores (opcional pós-coleta)

Após devolução dos resultados:

- Atualizar [FASE_040_1](./FASE_040_1_RECONCILIACAO_EVIDENCIAS.md) coluna “Pendências”.  
- Reclassificar riscos em [FASE_040_MATRIZ_RISCOS.md](./FASE_040_MATRIZ_RISCOS.md) **somente** com justificativa citando ID de consulta.

---

## 13. Confirmações obrigatórias (Fase 040.2)

- **Nenhuma** consulta executada no Hosted pelo Cursor.  
- **Nenhuma** escrita no Hosted.  
- **Nenhuma** migration aplicada.  
- **Nenhum** código funcional alterado.  
- **Nenhum** deploy, commit ou push.

**Aguardar** devolução dos resultados manuais. **Não iniciar implementação** sem autorização expressa.