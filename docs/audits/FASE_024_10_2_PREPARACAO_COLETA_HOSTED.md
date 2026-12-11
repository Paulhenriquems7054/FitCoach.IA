# FASE 024.10.2 — Preparação da coleta complementar Hosted

**Projeto:** FitCoach.IA  
**Data:** 2026-11-26  
**Modo:** READ-ONLY (preparação — **nenhuma** execução no Supabase pelo Cursor)

**Pacote SQL:** [`docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql`](../sql/FASE_024_10_2_HOSTED_READ_ONLY.sql)  
**Revisão técnica:** FASE **024.10.2.1** (contagem `public` em G-EXEC-01-A2, `pg_depend` em G-TRG-01-E, JOIN FK em E-04b-04, `relkind` em D-CAT-01/INV-B-04, colunas extras em E-04b-08; comentários sobre limitação de flags/`proconfig`).  
**Auditoria de referência:** [`FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md`](./FASE_024_10_AUDITORIA_FINAL_COMPATIBILIDADE_HOSTED.md)

O proprietário confirmou que **nenhuma** consulta pendente da FASE 024.9.7 foi executada (exceto evidência histórica **B-04/B-05** em `invites`, documentada na FASE 024.10 / 024.10.1).

---

## 1. Objetivo da coleta

Fechar pendências que **só** o catálogo Hosted resolve:

| Pergunta de auditoria | Consultas |
|----------------------|-----------|
| Conflito trigger × adesão (P0) | G-TRG-01, JOIN-REDEEM-01 |
| Proteção `academias_id` / billing (P0) | G-TRG-01-C, G-USR-01 |
| RPCs, EXECUTE vs existência (P0/P1) | G-EXEC-01 |
| `invites` + `link_staff` (P1) | E-04b, INV-B-04/B-05 |
| Apply 022–025b vs realidade (P0/P1) | D-CAT, D-01, D-02, H-MIG |
| Stub RPC 013 / 024 | D-03 |

---

## 2. Evidência já confirmada (não substitui reconfirmação)

| ID | Status |
|----|--------|
| **INV-B-04** / B-04 | Histórico: RLS **off**, 0 policies em `invites` |
| **INV-B-05** / B-05 | Histórico: grants amplos `anon`/`authenticated`/`service_role` |

**Reexecutar** INV-B-04 e INV-B-05 no início da sessão se for necessário atestar estado **atual** antes de apply.

---

## 3. Índice de consultas

| ID | Objetivo | Falha se ausente? |
|----|----------|-------------------|
| META-01 | Contexto sessão | Não |
| G-TRG-01-A … E | Função + triggers + deps `protect_users_billing_columns` | Retorna 0 linhas |
| JOIN-REDEEM-01-A … D | `redeem_company_join_code` + preview | 0 linhas se RPC ausente |
| G-EXEC-01-A … C | EXECUTE, overloads, PUBLIC/anon | Sempre retorna para existentes |
| G-EXEC-01-A2 | RPCs esperadas: existe? | Sempre 1 linha por nome |
| INV-B-04 / INV-B-05 | Reconfirmação invites | 0 linhas se tabela ausente (INV-B-05) |
| E-04b-01 … 09 | Schema, deps, `link_staff` | Catálogo only |
| D-CAT-01/02 | Tabelas/colunas 022–025b | Sempre |
| D-01, D-02, D-02b, D-03 | Consumo, constraints, RPC 013 | Vazio se objeto ausente |
| H-MIG-01 … 03 | Histórico migrations | H-MIG-03 vazio se sem tabela |
| H-MIG-04 | Versões (comentado) | Descomentar se H-MIG-02 true |
| G-USR-01 | Grants `users` | Sempre |

**Limitações:**

- `pg_get_functiondef` em [G-TRG-01-B], [JOIN-REDEEM-01-B], [D-02] corpo: saída **grande** — export interno; não publicar integral.
- [E-04b-05] varre corpos de funções (pode demorar em bancos grandes); só leitura de catálogo.
- **H-MIG-04** comentado para evitar erro se `schema_migrations` não existir (já reportado ausente em FASE 024.3).
- Histórico **não** prova objetos corretos — cruzar com D-CAT + G-EXEC.
- Consultas com colunas booleanas ILIKE ([G-TRG-01-C], [JOIN-REDEEM-01-C], flags em E-04b-08/D-02) são **indicadores**; decisão P0 exige corpo (`pg_get_functiondef`) ou diff com migrations.
- `proconfig` / `search_path_config` mostram configuração declarada na função, não o `search_path` efetivo herdado da role/sessão.

---

## 4. Ordem recomendada de execução

1. **META-01**
2. **INV-B-04**, **INV-B-05** (reconfirmação `invites`)
3. **D-CAT-01**, **D-CAT-02** (mapa apply parcial)
4. **G-TRG-01-A** → **C** → **D** → **E**; depois **B** (corpo integral) se flags indicarem função presente
5. **JOIN-REDEEM-01-A** → **C** → **B** (corpo) se existir
6. **G-EXEC-01-A2** → **A** → **B** → **C**
7. **E-04b-01** … **09**
8. **D-01**, **D-02**, **D-02b**, **D-03**
9. **G-USR-01**
10. **H-MIG-01** → **02** → (se true) **03** e descomentar **H-MIG-04**

Executar **um bloco por vez** no SQL Editor.

---

## 5. Como devolver resultados ao Cursor

Para cada ID:

1. **1–3 linhas** de resumo (sem PII, sem valores de `code`/`join_code`).
2. Para funções: preferir **flags** de G-TRG-01-C, JOIN-REDEEM-01-C, D-02 antes de colar corpo completo.
3. Se corpo for necessário (conflito 022×023): anexar **arquivo privado** ou indicar trechos (`redeem_join` + trecho UPDATE `users`).
4. Erros **42P01**: registrar como “tabela/função ausente”, não como falha do pacote.

**Modelo:**

```text
[G-TRG-01-C] mentions_redeem_join=true, academias_id_inside_billing_changed=false, ...
[JOIN-REDEEM-01-C] sets_redeem_join_guc=true, mentions_gym_id=true, ...
[G-EXEC-01-A2] redeem_company_join_code exists=true overload=1; link_staff overload=?
[D-CAT-01] company_monthly_usage=false, join_code_events=false, ...
```

---

## 6. Mapeamento consulta → risco (FASE 024.10)

| Consulta | Fecha risco |
|----------|-------------|
| G-TRG-01 | R1 trigger, R2 `academias_id` |
| JOIN-REDEEM-01 | R1 adesão aluno |
| G-EXEC-01 | R3, R5, apply 022–025b |
| E-04b | R3 convites, dependências antes de REVOKE |
| D-CAT / D-02 | R5 consumo, migrations |
| G-USR-01 | R2 UPDATE cliente |
| H-MIG | R7 (complementar) |
| INV-B-04/05 | Revalida CRÍTICO `invites` |

---

## 7. Coerência com B-04/B-05

- O pacote **não** altera diagnóstico: combinação RLS off + grants amplos = **CRÍTICO** (ver auditoria § C.1).
- **INV-B-04/B-05** permitem detectar **regressão ou correção** posterior (RLS habilitado, REVOKE parcial).
- Endurecimento futuro deve considerar **E-04b-05** (funções que leem `invites`) antes de revogar privilégios de tabela.

---

## 8. Validação do pacote (Cursor)

Revisão **024.10.2.1**: consultas G-EXEC-01-A2, G-TRG-01-E, E-04b-04, D-CAT-01 (e `exists_flag` relacionado), E-04b-08 corrigidas; comentários G-TRG-01-C, JOIN-REDEEM-01-C, E-04b-05, D-02, G-EXEC-01-C ampliados. Cobertura de IDs preservada.

| Critério | Status |
|----------|--------|
| Somente SELECT / EXISTS / CTEs em catálogo | Sim |
| Sem RPCs de negócio | Sim |
| Sem DDL/DML | Sim |
| Objetos ausentes → 0 linhas, não erro (exceto H-MIG-04 se descomentado sem tabela) | Sim |
| PostgreSQL 17 (Supabase) | Sintaxe padrão `pg_proc` / `information_schema` |
| Código app / migrations não alterados | Sim (apenas este doc + SQL novo) |
| Conexão Hosted pelo Cursor | **Não realizada** |

---

## 9. Pendências somente resolvíveis no Supabase

- Existência e corpo real de `protect_users_billing_columns` e `redeem_company_join_code`.
- Overloads `academy_consume_usage` / `link_staff_company_membership`.
- Presença de `company_monthly_usage`, `join_code_*`, colunas `companies.join_code`.
- EXECUTE efetivo por papel (`has_function_privilege`).
- Estado **atual** de `invites` (pós-evidência histórica).

---

## 10. Próximo passo

1. Proprietário executa o pacote SQL.  
2. Devolve resumos por ID.  
3. **FASE 024.10.3** (reconciliação fechada) — **sem implementação** até autorização expressa.

**Aguardar resultados SQL. Não iniciar implementação.**