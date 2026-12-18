# IA-A.5.7.5 — Relatório de preparação do pacote SQL READ-ONLY (RPC 054)

| Campo | Valor |
|-------|--------|
| **Fase** | IA-A.5.7.5 (+ revisões **5.7.5.1**, **5.7.5.2**, **5.7.5.3**) |
| **Continuidade** | Diagnóstico IA-A.5.7.4 — **CENÁRIO D** (inconclusivo) |
| **Pacote gerado** | [`IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql`](IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql) |
| **Classificação desta fase** | **PACOTE READ-ONLY CORRIGIDO — AGUARDANDO REVISÃO HUMANA** |

---

## 1. Arquivos-fonte consultados

| # | Caminho solicitado | Status |
|---|-------------------|--------|
| 1 | `docs/audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md` | Lido (§5 POST-054-A–G) |
| 2 | `docs/audits/FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql` | Lido integralmente |
| 3 | `supabase/migrations/054_resolve_coach_context.sql` | Lido (referência H5; hash recalculado) |
| 4 | `services/coach/resolveCoachContextService.ts` | Lido |
| 5 | `docs/IA_A_5_7_ESPECIFICACAO_UNIFICACAO_COACH_VIRTUAL.md` | Existe (níveis H1–H8 §18 — alinhamento de escopo) |
| 6 | `docs/adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md` | Existe (homologação 054 pendente) |

Nenhum arquivo-fonte foi alterado.

### Classificação H4 / POST-054-G (corpo migration 054)

| Tabela | Classificação no pacote | Base na 054 |
|--------|-------------------------|-------------|
| `company_licenses` | **obrigatoria_054** | `v_has_cl`; intents `student_company` / `student_self` (MT) |
| `company_memberships` | **obrigatoria_054** | `v_has_cm`; intent `staff_company` |
| `student_academy_links` | **opcional_054** | `v_has_legacy` — ramo legado omitido se ausente |
| `academy_subscriptions` | **opcional_054** | `v_has_academy_sub` — fail-closed legado |
| `companies` | **contextual_opcional** | **Não** referenciada no corpo; inspeção FK/RLS |

**Não** são “quatro tabelas obrigatórias”: são **duas obrigatórias**, **duas opcionais** (legado) e **uma contextual**.

---

## 2. Blocos originais encontrados

### Runbook `FASE_IA_A5_6_3` §5

| Identificador | Conteúdo |
|---------------|----------|
| POST-054-A | Existência + assinatura (2 SELECTs) |
| POST-054-B | Retorno JSONB (indireto via A) |
| POST-054-C | `prosecdef`, `provolatile` |
| POST-054-D | `proconfig` / search_path |
| POST-054-E | Owner + `rolsuper` / `rolbypassrls` |
| POST-054-F0 | OID + identity_args |
| POST-054-F1 | ACL `aclexplode` |
| POST-054-F2 | `has_function_privilege` (anon, authenticated, service_role) |
| POST-054-F3 | `information_schema.routine_privileges` |
| POST-054-G | `to_regclass` em 4 tabelas (legado no runbook; pacote **5.7.5.1** estende classificação + `companies`) |

### `FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`

| Consulta | Tema |
|----------|------|
| 01 | Identificação sessão |
| 02 | Tabelas (inclui `companies`) |
| 03 | Colunas |
| 04 | Constraints / FK |
| 05 | Índices |
| 06 | Função (combinada — parcialmente duplica A/C/D) |
| 07 | Privilégios (F3-like + `has_function_privilege` por OID) |
| 08 | RLS / políticas |
| 09 | Histórico `supabase_migrations` (09-D estava comentada no original) |
| 10 | Matriz colunas + resumo |

### Cliente TypeScript

- `resolveCoachContext` chama `supabase.rpc('resolve_coach_context', { p_intent, p_company_id_hint })` — documentado no rodapé do pacote SQL; **não** faz parte da execução SQL.

---

## 3. Consultas reaproveitadas (seleção — estado atual do pacote)

| Pacote 5.7.5.x | Origem | Nota |
|----------------|--------|------|
| SEÇÃO 0 | CONSULTA 01 | Inalterada |
| H1 A1–A2 | POST-054-A + CONSULTA 06 | Sobrecargas, defaults, assinatura canônica documentada |
| H2 C–E, SUPP | POST-054-C/D/E | **5.7.5.1:** `volatility_code`, `is_stable`; filtros assinatura canônica; `obj_description` |
| H3 F0, F1, F3 | POST-054-F0/F1/F3 | F1: ACL bruta + comentários PUBLIC/EXECUTE; `identity_args` na saída |
| H3 F2 | POST-054-F2 (**5.7.5.2** + **5.7.5.3**) | `to_regprocedure`; papéis via `pg_roles`; `role_exists`; `has_function_privilege(r.oid, func_oid)` |
| H3 SUPP | CONSULTA 07 (adaptado **5.7.5.2**) | Mesmo `to_regprocedure`; roles por `pg_roles.oid` |
| H4 G | POST-054-G + classificação 054 | Cinco objetos com `obrigatoria_054` / `opcional_054` / `contextual_opcional` |
| H4 03–05 | CONSULTA 03–05 | Colunas, índices |
| H4 04 / 04b | Substituto CONSULTA 04 | **5.7.5.1:** `pg_constraint` + FK por `pg_attribute` |
| H4 10 | CONSULTA 10 | `COLUMN_PRESENT` / `COLUMN_MISSING`; seat_role + `is_nullable_when_present` |
| H5-1, H5-2 | Complementar | `pg_get_functiondef` (assinatura canônica) + métricas |
| H6 09-A–E | CONSULTA 09 | 09-C-CHK; 09-D com `version::text` / `name::text` (**5.7.5.2**) |
| H6 08 | CONSULTA 08 | `relkind IN ('r','p')` (**5.7.5.2**); `pg_policies` |
| H6 MARKERS | Novo | Marcadores no texto de `pg_get_functiondef` |
| H6 catalog hint | Trecho CONSULTA 10 | Presença da função no catálogo |

---

## 4. Consultas corrigidas / ajustadas (histórico consolidado)

| Revisão | Ajuste | Motivação |
|---------|--------|-----------|
| 5.7.5 | H1-A2 unificado | Defaults e sobrecargas (CONSULTA 06) |
| 5.7.5 | H2 SUPP `obj_description` | Metadado COMMENT ON FUNCTION |
| 5.7.5.1 | POST-054-G classificação | **Duas** obrigatórias + **duas** opcionais + **companies** contextual — alinhado ao corpo 054 |
| 5.7.5.1 | CONSULTA 04 → pg_catalog | Evitar colisão de nomes de constraint |
| 5.7.5.1 | seat_role / CONSULTA 10 | Sem inferência “tolerado”; nulidade separada |
| 5.7.5.1 | H2 volatilidade | `volatility_code`, `is_stable` |
| 5.7.5.1 | H3 F1 comentários | PUBLIC vs EXECUTE |
| 5.7.5.1 | 09-C-CHK + regras 09-D | NÃO VERIFICADO ≠ ausência de migration |
| 5.7.5.1 | H1/H5 canônica | Sobrecargas vs `(text, uuid)` |
| **5.7.5.2** | **H3 F2** | `to_regprocedure` + privilégio por OID; `canonical_signature_exists` |
| **5.7.5.2** | **H3 SUPP** | Alinhado a `to_regprocedure` |
| **5.7.5.2** | **09-D** | `version::text`, `name::text` em ILIKE |
| **5.7.5.2** | **H6 08** | Tabelas particionadas (`relkind` `p`) |
| **5.7.5.3** | **H3 F2** | `pg_roles` + `role_exists`; `has_function_privilege(r.oid, func_oid)` | Papéis ausentes → NULL |

F1 permanece fonte de **grants diretos**; F2 de **privilégio efetivo** por OID de papel e de função (R2 runbook).

---

## 5. Consultas descartadas ou não incluídas

| Item | Motivo |
|------|--------|
| CONSULTA 06 como bloco duplicado isolado | Absorvida em H1-A2 / H2 |
| CONSULTA 08 `role_table_grants` (3º SELECT) | Fora do mínimo H4/H6 |
| CONSULTA 10 `deploy_readiness_hint` pré-054 | Substituído por `catalog hint` |
| Matriz funcional runbook §6 (T1–T16) | Invoca RPC — homologação H7 |
| `set_config` / harness JWT | Proibido |

---

## 6. Divergência runbook vs pacote (privilégios)

| Aspecto | Runbook §5.F | Pacote 5.7.5.2 |
|---------|--------------|----------------|
| ACL direta | F1 `proacl` | Igual |
| EXECUTE efetivo | F2 texto no runbook legado | F2 **`to_regprocedure`** + `pg_roles` + `role_exists` + `has_function_privilege(r.oid, func_oid)` |
| Auxiliar | F3 `information_schema` | Igual + **H3 SUPP** |

---

## 7. Inspeção estática do pacote SQL (local)

| Verificação | Resultado |
|-------------|-----------|
| Somente SELECT / WITH…SELECT executável | **Sim** |
| DDL/DML/SET/RESET/DO/CALL/COPY/GRANT/REVOKE | **Ausente** (menções só em comentários) |
| Invocação `SELECT resolve_coach_context(...)` | **Ausente** |
| RPC: catálogo, `to_regprocedure`, `has_function_privilege`, comentários | **Sim** |
| Credenciais | **Ausentes** |
| Blocos isoláveis com pré-requisitos documentados | **Sim** |

---

## 8. SHA-256 migration local 054

| Campo | Valor |
|-------|--------|
| Arquivo | `supabase/migrations/054_resolve_coach_context.sql` |
| Bytes | 14 038 |
| SHA-256 | `31fb7e267d04ffddba09e7d8cb35043b79f38ae6c7488a775771d2ecdac8f8e6` |

Arquivo **não** modificado.

---

## 9. Matriz de rastreabilidade H1–H6 (pacote SQL atual)

| Requisito | Blocos no `.sql` | Evidência esperada | Limitação |
|-----------|------------------|-------------------|-----------|
| **H1** | SEÇÃO 0; H1 A1, A2; POST-054-B (implícito) | `function_exists`; todas as sobrecargas; canônica = `p_intent text, p_company_id_hint uuid` | Ref Dashboard manual |
| **H2** | POST-054-C/D/E; H2 SUPP | `security_definer`; `volatility_code`/`is_stable`; `proconfig`; owner; comment | Só linhas assinatura canônica em C/D/E/SUPP |
| **H3** | F0, F1, F2, F3, SUPP | ACL F1; F2: `canonical_signature_exists`, `role_exists`, EXECUTE efetivo; F3 auxiliar | F2 NULL = função ou papel ausente; `false` = sem privilégio; OpenAPI ≠ H3 |
| **H4** | POST-054-G; CONSULTA 03–05; **04**, **04b**; CONSULTA 10 + seat_role | Existência/classificação; colunas; constraints/FK; índices; matriz estrutural | `companies` contextual; legado opcional |
| **H5** | H5-1, H5-2 | `pg_get_functiondef` + tamanho | Diff offline; zero linhas ≠ ausência geral (ver comentários H5) |
| **H6** | 09-A,B,C, **C-CHK**, D, E; **08** (2 SELECTs); MARKERS; catalog hint | Histórico (se pré-reqs); RLS; marcadores texto; âncoras | 09-D: pular → **NÃO VERIFICADO**; markers ≠ runtime |

**H7/H8:** fora do pacote (runbook §6/§7).

---

## 10. Instruções para execução manual futura

1. Confirmar projeto **`dbugchiwqwnrnnnsszel`** / **fit-coach-ia** no Dashboard.
2. Executar **um bloco** por vez, na ordem de cada seção.
3. **09-D:** somente se **09-B** = true **e** **09-C-CHK** (`has_version_col`, `has_name_col`) = true; senão pular e registrar **NÃO VERIFICADO** (não inferir ausência da 054).
4. Exportar saídas para análise **IA-A.5.7.6**.
5. **H5:** exportar `hosted_function_definition` completo para diff offline.
6. Não invocar a RPC nem testes T1–T16.

**Não autoriza** apply 054, homologação §18 nem IA-A.5.8.

---

## 11. Pendências para IA-A.5.7.6

1. Execução humana do pacote e arquivo de evidências.
2. Fechamento H1–H6 (CENÁRIO D da 7.4).
3. Comparação H5 normalizada.
4. H7/H8 em fase autorizada.

---

## 12. Integridade (preparação documental)

| Declaração | 5.7.5 / 5.7.5.1 / 5.7.5.2 |
|------------|----------------------------|
| Consulta Hosted executada | **Não** |
| RPC invocada | **Não** |
| Migration aplicada | **Não** |
| Objeto/dado Hosted alterado | **Não** |
| Commit / push / deploy | **Não** |
| Arquivos alterados nesta trilha | Somente pacote `.sql` + este relatório |

---

## 13. Revisão corretiva IA-A.5.7.5.1

| # | Problema | Correção | Consulta(s) |
|---|----------|----------|-------------|
| 1 | FK/constraints `information_schema` | `pg_constraint` + 04b | H4 |
| 2 | POST-054-G genérico “4 tabelas” | Classificação por objeto 054 | H4 G |
| 3 | `COLUMN_MISSING_054_TOLERATES_NULL` | `COLUMN_PRESENT` / `COLUMN_MISSING` | H4 10 |
| 4 | Volatilidade ambígua | `volatility_code`, `is_stable` | H2 C |
| 5 | Comentários F1 PUBLIC | Expandidos | H3 F1 |
| 6 | 09-D sem 09-C-CHK | C-CHK + regras | H6 |
| 7 | Assinatura canônica H1/H5 | Documentação + filtros | H1, H2, H5 |
| 8 | Integridade textual SQL | Revisão `--` | Arquivo |

---

## 14. Revisão corretiva IA-A.5.7.5.2

| # | Problema | Correção | Consulta(s) | Justificativa |
|---|----------|----------|-------------|---------------|
| 1 | F2 usava literal textual em `has_function_privilege` | CTE `to_regprocedure('public.resolve_coach_context(text, uuid)')`; privilégio por `func_oid`; colunas `canonical_func_oid`, `canonical_signature_exists`; `NULL` se ausente | H3 F2 | Evita erro com função ausente; OID canônico explícito |
| 2 | SUPP desalinhado de F2 | Mesmo `to_regprocedure` | H3 SUPP | Consistência H3 |
| 3 | 09-D ILIKE em tipos não textuais | `version::text`, `name::text` | H6 09-D | Compatibilidade de tipos no Hosted |
| 4 | H6 08 só `relkind = 'r'` | `IN ('r','p')` | H6 08 | Particionadas |
| 5 | Relatório §§3–4–9 vs SQL | Seções reescritas; matriz H1–H6; classificação **2+2+1** tabelas | Relatório | Consistência SQL × doc |

**Hosted nesta revisão:** nenhuma operação executada.

**Inspeção estática 5.7.5.2:** conforme §7.

---

## 15. Revisão corretiva IA-A.5.7.5.3

| Item | Detalhe |
|------|---------|
| **Problema** | F2 (5.7.5.2) passava **nome** de papel a `has_function_privilege` — comportamento indefinido ou erro se o papel não existir no cluster. |
| **Correção** | Lista `expected_roles` + `LEFT JOIN pg_roles`; coluna **`role_exists`**; privilégio só com `has_function_privilege(r.oid, func_oid, 'EXECUTE')`. |
| **Consulta afetada** | H3 / POST-054-F2 **somente** (F1, F3, H3 SUPP **inalterados**). |
| **Semântica** | Função ausente → `canonical_signature_exists = false`, `can_execute_effective = NULL`. Papel ausente → `role_exists = false`, `can_execute_effective = NULL`. Ambos presentes e `false` → privilégio não concedido (≠ ausência de objeto). |
| **READ-ONLY** | Sem DDL/DML; sem invocação da RPC; sem acesso Hosted nesta revisão. |

---

## Matriz final consistência SQL × relatório

| Item | SQL | Relatório | OK |
|------|-----|-----------|-----|
| Tabelas obrigatórias 054 | 2 (`company_licenses`, `company_memberships`) | §1 tabela classificação | ✓ |
| Tabelas opcionais legado | 2 | §1 | ✓ |
| `companies` | contextual_opcional | §1 | ✓ |
| H3 F2 `to_regprocedure` + `role_exists` | Sim | §3, §4, §6, §9, **§15** | ✓ |
| 09-D pré-reqs | 09-B + 09-C-CHK | §9, §10 | ✓ |
| 09-D casts | `::text` | §4, §9 | ✓ |
| H6 08 relkind | `r`,`p` | §3, §4, §9 | ✓ |
| H2 volatilidade | `volatility_code`, `is_stable` | §3, §9 | ✓ |
| H4 constraints | 04 + 04b pg_catalog | §3, §9 | ✓ |

---

**Classificação:** **IA-A.5.7.5.3 — CORREÇÃO LOCAL CONCLUÍDA, AGUARDANDO REVISÃO HUMANA**

**FIM IA-A.5.7.5 — revisões 5.7.5.1 / 5.7.5.2 / 5.7.5.3 — aguardar revisão humana. Não executar SQL Editor. Não iniciar IA-A.5.8.**