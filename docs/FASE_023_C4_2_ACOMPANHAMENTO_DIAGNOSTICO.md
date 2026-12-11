# FASE 023-C.4.2 — Acompanhamento do diagnóstico manual READ-ONLY (Hosted)

**Projeto:** FitCoach.IA  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Classificação do ambiente:** **PRODUÇÃO**  
**Data de abertura da fase:** 2026-11-24  
**Subfase:** 023-C.4.2.2 (2026-11-24) — colunas Bloco 3 confirmadas; Grupo 2 liberado  
**Pacote SQL (fonte):** [`FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`](./FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md) — §8 (instruções) e §10 (blocos)

---

## Aviso de produção

- Executar **somente** os blocos READ-ONLY do documento C4.1 — um bloco por execução no SQL Editor.
- **Não** aplicar migrations **020a**, **020b**, **021** nem qualquer DDL/DML nesta fase.
- **Não** invocar RPCs de cupom (`validate_and_apply_coupon`, `preview_coupon_code`, etc.).
- Anexar resultados **agregados**; redigir trechos sensíveis de `pg_get_functiondef` (Bloco 4).
- O agente **não** conecta ao Hosted — toda evidência deve ser **informada pelo usuário**.

**Classificação (C4.2.2):** **COLUNAS GATE CONFIRMADAS — GRUPO 2 (6.1–6.7) ELEGÍVEL. AGUARDANDO EXECUÇÃO E RESULTADOS DO GRUPO 2 + CONCLUSÃO GRUPO 1 (Blocos 4–5).**

**Nenhuma operação de escrita em produção está autorizada** nesta fase.

---

## 1. Como usar este documento

1. Confirmar visualmente o Project Ref no Dashboard (Settings → General).
2. Executar **Grupo 1** (Blocos 0–5) e colar/resumir resultados na §4.
3. O agente (ou revisor humano) preenche §5–§6 com base **apenas** no que foi informado.
4. Derivar elegibilidade do **Grupo 2** (§7) a partir dos Blocos 2 e 3 — **sem presumir** schema.
5. Executar **Grupo 2** (6.1–6.7) somente para consultas **elegíveis**; registrar na §8.
6. Atualizar §9–§11 conforme evidências.

**Proibição:** não preencher §5–§8 com suposições do repositório local.

---

## 2. Checklist — Grupo 1 (Blocos 0–5)

| # | Item | Feito pelo usuário? | Notas |
|---|------|---------------------|-------|
| G1.1 | Project Ref `dbugchiwqwnrnnnsszel` confirmado visualmente no Dashboard | ☐ | Não usar `current_database()` como prova |
| G1.2 | Bloco 0 executado (opcional) | ☑ | `server_version_num` 170006, `tx_read_only` on |
| G1.3 | Bloco 1a–c executado | ☑ | `table_schema_migrations_exists: false` |
| G1.4 | Bloco 1d executado (somente se 1b = true e colunas OK) | ☐ **N/A** | Não executar — tabela inexistente |
| G1.5 | Bloco 2 executado | ☑ parcial | Constraints informadas; falta 1ª query (`relkind`) |
| G1.6 | Bloco 3 executado | ☑ | Colunas `information_schema` + triggers (C4.2.2) |
| G1.7 | Bloco 4 executado (catálogo; sem executar RPCs) | ☑ parcial | Trecho `%coupon%` informado; falta bloco completo |
| G1.8 | Bloco 5 executado | ☑ parcial | Privilégios efetivos informados; falta RLS/policies |
| G1.9 | Resultados colados/resumidos na §4 | ☑ parcial | Atualizado em C4.2.1 |

---

## 3. Acompanhamento — Grupo 1 (Blocos 0–5)

Preencher a coluna **Resultado informado pelo usuário** após cada execução.  
**Classificação** sugerida: `CONFIRMADO` | `AUSENTE` | `PARCIAL` | `ERRO DE EXECUÇÃO` | `NÃO EXECUTADO` | `NÃO VERIFICADO`

| Bloco | Objetivo | Resultado informado pelo usuário | Classificação | Divergências | Pendências |
|-------|----------|-----------------------------------|---------------|--------------|------------|
| **0** | Confirmar sessão READ ONLY / versão servidor | PG 17, READ ONLY on | **CONFIRMADO** | — | — |
| **1a–c** | Existência `supabase_migrations.schema_migrations` e colunas | `table_schema_migrations_exists: false` | **CONFIRMADO** | Sem histórico CLI | 1d **N/A** |
| **1d** | Registros `version`, `name` (se aplicável) | Não executado (erro 42P01 esperado) | **N/A** | vs. repo local | Evidência via Bloco 4 + objetos |
| **2** | Existência `coupons`, `user_coupon_links`, `users`; constraints | Constraints nas 3 tabelas (usuário) | **PARCIAL** | Falta query de existência | Gate tabelas 6.x |
| **3** | Colunas, índices, triggers cupom/vínculos/users | Colunas gate §6 + triggers §4.1 | **CONFIRMADO** (colunas); índices/constraints opcionais | Cakto: `cakto_customer_id` | Gates 6.x **OK** |
| **4** | Funções alvo, ACL, `search_path`, owner (catálogo) | Parcial — §4; próxima coleta §14 | **PARCIAL** | | Redigir `definition` |
| **5** | RLS, policies, ACL explícita vs efetiva em tabelas cupom | `has_table_privilege` parcial | **PARCIAL** | anon/auth CRUD true | Impacto 021 |

---

## 4. Registro bruto — resultados fornecidos pelo usuário

> Cole resumos, contagens de linhas retornadas ou export CSV **sem PII**.  
> Para Bloco 4, preferir metadados (nome, `security_definer`, `search_path_from_proconfig`) em vez do corpo completo das funções.

### Bloco 0

```json
[{ "server_version_num": 170006, "tx_read_only": "on" }]
```

### Bloco 1 (1a–c / 1d)

```json
[{ "table_schema_migrations_exists": false }]
```

1d: **não executar** — relação `supabase_migrations.schema_migrations` inexistente (42P01).

### Bloco 2

Constraints informadas (resumo): PK/FK/CHECK em `coupons`, `user_coupon_links`, `users`, incluindo `unique_user_coupon_link`, `UNIQUE (code)`, `plan_type`, `plan_linked`.

_Pendência:_ primeira consulta do Bloco 2 (`table_name`, `kind`, `kind_label`).

### Bloco 3 — geral

**C4.2.2:** consulta `information_schema.columns` recebida — 19 colunas `coupons`, 8 `user_coupon_links`, 62 `users` (listagem completa fornecida pelo usuário; gate em §6).  
Triggers: §4.1 (inalterado).

### Bloco 3.1 — Triggers (evidência C4.2.1)

| table_name | tgname | trigger_def (resumo) |
|------------|--------|----------------------|
| `coupons` | `update_coupons_updated_at` | `BEFORE UPDATE` → `update_updated_at_column()` |
| `user_coupon_links` | `trigger_decrement_coupon_usage` | `AFTER DELETE` → `decrement_coupon_usage()` |
| `user_coupon_links` | `trigger_increment_coupon_usage` | `AFTER INSERT` → `increment_coupon_usage()` |
| `user_coupon_links` | `update_user_coupon_links_updated_at` | `BEFORE UPDATE` → `update_updated_at_column()` |

_Definições completas conforme informado pelo usuário no Dashboard:_

- `coupons` / `update_coupons_updated_at`: `CREATE TRIGGER update_coupons_updated_at BEFORE UPDATE ON public.coupons FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`
- `user_coupon_links` / `trigger_decrement_coupon_usage`: `CREATE TRIGGER trigger_decrement_coupon_usage AFTER DELETE ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION decrement_coupon_usage()`
- `user_coupon_links` / `trigger_increment_coupon_usage`: `CREATE TRIGGER trigger_increment_coupon_usage AFTER INSERT ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION increment_coupon_usage()`
- `user_coupon_links` / `update_user_coupon_links_updated_at`: `CREATE TRIGGER update_user_coupon_links_updated_at BEFORE UPDATE ON public.user_coupon_links FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()`

#### Análise técnica (C4.2.1 — sem extrapolação)

- Existem **dois** triggers associados à **utilização** de cupons (`increment` / `decrement` em `user_coupon_links`).
- **INSERT** em `user_coupon_links` aciona `increment_coupon_usage()`.
- **DELETE** em `user_coupon_links` aciona `decrement_coupon_usage()`.
- Existem **dois** triggers de manutenção de `updated_at` (`coupons`, `user_coupon_links`).
- **Não confirmado** o corpo de `increment_coupon_usage` / `decrement_coupon_usage` (requer Bloco 4 — catálogo).
- **Não confirmado** se essas funções alteram diretamente `coupons.current_uses`.
- **Não** concluir aplicação ou não de **020a/020b/021** com base **somente** nestes triggers.

### Bloco 4 (parcial)

Trecho informado (descoberta `%coupon%`): `check_coupon_payment_access`, `decrement_coupon_usage`, `increment_coupon_usage`, `validate_and_apply_coupon` (`security_definer: true`).  
`preview_coupon_code` **não** apareceu neste trecho — **não verificado** ausência no Hosted até bloco 4 completo.

### Bloco 5 (parcial)

`has_table_privilege`: `anon` e `authenticated` com SELECT/INSERT/UPDATE/DELETE **true** em `coupons` e `user_coupon_links`.  
_Pendência:_ `rls_enabled`, `pg_policies`, ACL explícita (`relacl`).

---

## 5. Matriz de existência — tabelas (Bloco 2)

Preencher **somente** após o usuário informar o resultado do Bloco 2.

| Tabela `public.*` | Presente no Hosted? | `relkind` / `kind_label` | Observação |
|-------------------|---------------------|--------------------------|------------|
| `coupons` | **PRESENTE** | _não verificado_ | Evidência indireta: constraints Bloco 2 |
| `user_coupon_links` | **PRESENTE** | _não verificado_ | Idem + triggers Bloco 3.1 |
| `users` | **PRESENTE** | _não verificado_ | Evidência indireta: constraints Bloco 2 |

**Situações:** `PRESENTE` | `AUSENTE` | `NÃO VERIFICADO`

---

## 6. Matriz de existência — colunas (Bloco 3)

Preencher **somente** após o usuário informar a **primeira consulta** do Bloco 3 (`information_schema.columns` — §14.1).

**C4.2.2:** gates confirmados via `information_schema.columns` (evidência usuário).

| Tabela | Coluna | Requerida por | Presente? | Observação |
|--------|--------|---------------|-----------|------------|
| `coupons` | `code` | 6.1 | **SIM** | `text NOT NULL` |
| `coupons` | `id` | 6.3, 6.4a, 6.7 | **SIM** | `uuid` |
| `coupons` | `current_uses` | 6.4a, 6.4b, 6.5 | **SIM** | default 0 |
| `coupons` | `max_uses` | 6.5 | **SIM** | default 1 |
| `coupons` | `is_active` | 6.6 | **SIM** | default true |
| `coupons` | `valid_until` | 6.6 | **SIM** | nullable |
| `coupons` | `plan_linked` | 6.7 | **SIM** | `text NOT NULL` |
| `user_coupon_links` | `user_id` | 6.2, 6.3, 6.7 | **SIM** | |
| `user_coupon_links` | `coupon_id` | 6.2, 6.3, 6.4a, 6.7 | **SIM** | |
| `user_coupon_links` | `id` | 6.4a | **SIM** | |
| `users` | `id` | 6.3, 6.7 | **SIM** | |
| `users` | `plan_type` | 6.7 | **SIM** | default `free` |

**Outras colunas observadas no Bloco 3** (ex.: Cakto):

- `coupons.cakto_customer_id` — **presente**
- `coupons.linked_accounts_count`, `max_linked_accounts` — presentes (legado Cakto; fora dos gates 6.x)

---

## 7. Matriz de elegibilidade — consultas 6.x

Derivar **após** §5 e §6 estarem preenchidos.  
**Não executar** SQL de uma linha marcada **BLOQUEADA**.

| Consulta | Tabelas OK? | Colunas OK? | Elegibilidade | Motivo de bloqueio (se houver) |
|----------|-------------|-------------|---------------|--------------------------------|
| **6.1** | **SIM** | **SIM** | **ELEGÍVEL** | — |
| **6.2** | **SIM** | **SIM** | **ELEGÍVEL** | — |
| **6.3** | **SIM** | **SIM** | **ELEGÍVEL** | — |
| **6.4a** | **SIM** | **SIM** | **ELEGÍVEL** | exploratório |
| **6.4b** | **SIM** | **SIM** | **ELEGÍVEL** | exploratório |
| **6.5** | **SIM** | **SIM** | **ELEGÍVEL** | — |
| **6.6** | **SIM** | **SIM** | **ELEGÍVEL** | informativo |
| **6.7** | **SIM** | **SIM** | **ELEGÍVEL** | exploratório |

**Valores de elegibilidade:** `ELEGÍVEL` | `BLOQUEADA` | `AGUARDANDO BLOCOS 2–3` | `RESULTADO NÃO VERIFICADO` (elegível mas SQL não rodado)

**Referência de pré-requisitos:** C4.1 §6 (matriz Bloco 6).

---

## 8. Grupo 2 — Registro por consulta (6.1–6.7)

Preencher **somente** para consultas executadas ou formalmente bloqueadas com motivo documentado.

| Consulta | Executável? | Resultado informado | Qtd. / métricas | Anomalias | Interpretação | Impacto 020a / 020b / 021 | Investigação adicional? |
|----------|-------------|---------------------|-----------------|-----------|---------------|---------------------------|-------------------------|
| **6.1** | **sim** | _aguardando_ | _aguardando_ | — | exploratório | _aguardando_ | _aguardando_ |
| **6.2** | **sim** | _aguardando_ | _aguardando_ | — | bloqueador pré-020a se > 0 | _aguardando_ | _aguardando_ |
| **6.3** | **sim** | _aguardando_ | _aguardando_ | — | órfãos agregados | _aguardando_ | _aguardando_ |
| **6.4a** | **sim** | _aguardando_ | _aguardando_ | — | **exploratório** — não STOP único | _aguardando_ | _aguardando_ |
| **6.4b** | **sim** | _aguardando_ | _aguardando_ | — | **exploratório** | _aguardando_ | _aguardando_ |
| **6.5** | **sim** | _aguardando_ | _aguardando_ | — | indicador; não prova CHECK | _aguardando_ | _aguardando_ |
| **6.6** | **sim** | _aguardando_ | _aguardando_ | — | informativo | _aguardando_ | _aguardando_ |
| **6.7** | **sim** | _aguardando_ | _aguardando_ | — | **exploratório** | _aguardando_ | _aguardando_ |

### Detalhe de resultados (opcional)

```
6.1: (aguardando)
6.2: (aguardando)
6.3 orphan_links_missing_profile / orphan_links_missing_coupon: (aguardando)
6.4a coupons_with_uses_link_count_mismatch: (aguardando)
6.4b sum_current_uses / total_links: (aguardando)
6.5 rows_current_uses_gt_max_uses: (aguardando)
6.6 inactive_count / expired / total: (aguardando)
6.7 links_with_plan_type_mismatch: (aguardando)
```

---

## 9. Anomalias consolidadas

_Listar somente após evidências do usuário. Não inferir._

| ID | Anomalia | Fonte (bloco) | Gravidade | Exploratório? |
|----|----------|---------------|-----------|---------------|
| A-C4.2.1-01 | Triggers `increment`/`decrement` ativos em `user_coupon_links` | Bloco 3.1 | Informativo | Não implica 020b aplicada |
| A-C4.2.1-02 | `anon`/`authenticated` com CRUD efetivo em tabelas cupom (trecho Bloco 5) | Bloco 5 parcial | Alta (pré-021) | Investigar RLS/policies |

---

## 10. Pendências

| ID | Descrição | Responsável | Bloqueia próxima fase? |
|----|-----------|-------------|------------------------|
| C4.2-P1 | Executar Grupo 1 no SQL Editor (produção) | Usuário | Sim |
| C4.2-P2 | Informar resultados na §4 deste documento | Usuário | Sim |
| C4.2-P3 | Validar elegibilidade §7 e executar Grupo 2 | Usuário | Sim (parcial) |
| C4.2-P4 | Análise agente/humana §8–§11 com evidências | Agente / revisor | Sim |
| C4.2-P5 | Backup / PITR (administrativo, fora SQL) | Ops | Recomendado antes de GO 020a–021 |
| C4.2-P6 | Executar **Bloco 3 — 1ª consulta** (`information_schema.columns`) — §14.1 | Usuário | **Concluído** (C4.2.2) |
| C4.2-P6b | Executar **Grupo 2** — 6.1 a 6.7 (C4.1 §10), um bloco por vez | Usuário | **Sim** |
| C4.2-P7 | Completar **Bloco 4** (metadados + ACL; não executar RPCs) — §14.2 | Usuário | Sim |
| C4.2-P8 | Completar **Bloco 5** (RLS + policies + `relacl`) | Usuário | Sim |

---

## 11. Conclusão técnica

**Estado atual (C4.2.2):** **COLUNAS GATE CONFIRMADAS — GRUPO 2 ELEGÍVEL.**

| Critério | Status |
|----------|--------|
| Grupo 1 completo | **PARCIAL** (Blocos 4–5 incompletos) |
| Triggers Bloco 3 registrados (4) | **CONFIRMADO** (§4.1) |
| Matriz colunas gate | **CONFIRMADO** (§6) |
| Matriz tabelas | **PRESENTE** |
| Grupo 2 elegível | **SIM** — executar 6.1–6.7 |
| Grupo 2 resultados | **PENDENTE** |
| Migrations 020a–021 “aplicadas” | **NÃO VERIFICADO** (sem `schema_migrations`) |
| Prontidão para decisão GO 020a/020b/021 | **NÃO VERIFICADO** |
| Escrita em produção nesta fase | **Não autorizada** |

```
C4.2.2: Todas as colunas exigidas pelos gates 6.1–6.7 existem no Hosted.
Schema alinhado ao esperado para integridade agregada (incl. Cakto em coupons).
Próximo passo: executar 6.1–6.7 (READ ONLY) e informar contagens.
6.4a/6.4b/6.7: interpretação exploratória; cruzar com triggers §4.1.
```

---

## 12. Próximos passos (condicionados às evidências)

| Condição | Ação |
|----------|------|
| Grupo 1 **incompleto** | Completar Blocos 2–3 como prioridade; não executar 6.x |
| Tabela ou coluna **ausente** vs. gates C4.1 | Marcar 6.x como **BLOQUEADA**; registrar gap; **não** adaptar SQL automaticamente |
| **6.2** `duplicate_user_coupon_pairs` > 0 | Investigar antes de 020a; possível bloqueador |
| **6.4a/6.4b** mismatch | Cruzar com Bloco 3 (triggers) e Bloco 4 (`validate_and_apply_coupon` no catálogo); interpretação **exploratória** |
| Bloco 4 sem `preview_coupon_code` / apply antigo | Documentar drift Hosted × repo; revisar plano de deploy 020a→020b |
| Bloco 5 RLS desalinhado com 021 local | Planejar 021 somente após evidência e janela aprovada |
| Todas as evidências **OK** e riscos aceitos | Abrir fase humana de GO staging/implantação — **fora** do escopo C4.2 automático |

---

## 13. Confirmações de conformidade (C4.2 — preparação)

| Item | Status |
|------|--------|
| Agente conectou ao Hosted | **Não** |
| SQL executado pelo agente | **Não** |
| Credenciais solicitadas | **Não** |
| Migrations 020a/020b/021 alteradas | **Não** |
| App / `.env` alterados | **Não** |
| Commit / push / deploy | **Não** |
| Resultados presumidos neste doc | **Não** — evidências só nas §4 / §4.1 |
| Subfase C4.2.1 — agente no Hosted | **Não** |

---

## 14. Próxima coleta manual (C4.2.1)

Origem única: [`FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`](./FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md) **§10**.

**Regra:** copiar somente SQL entre `BEGIN TRANSACTION READ ONLY;` e `ROLLBACK;` — **sem** ` ``` ` ou títulos markdown.

### 14.1 — Bloco 3: listagem de colunas (prioridade)

**Localização:** C4.1 §10 → **### Bloco 3** → **primeira** consulta `SELECT` (antes de constraints/índices/triggers).

Executar **um** dos fluxos:

- **Opção A:** colar o **Bloco 3 inteiro** de C4.1 (já contém triggers; repetir é idempotente em READ ONLY).
- **Opção B:** executar só o trecho abaixo (extraído textualmente do C4.1):

```sql
BEGIN TRANSACTION READ ONLY;

SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('coupons', 'user_coupon_links', 'users')
ORDER BY table_name, ordinal_position;

ROLLBACK;
```

**Entrega:** exportar resultado para preencher §6 (`Presente?` por coluna gate).

Colunas gate a conferir (todas **pendentes** até o resultado):

- `coupons`: `id`, `code`, `current_uses`, `max_uses`, `is_active`, `valid_until`, `plan_linked`
- `user_coupon_links`: `id`, `user_id`, `coupon_id`
- `users`: `id`, `plan_type`

### 14.2 — Bloco 4: funções e segurança (catálogo)

**Localização:** C4.1 §10 → **### Bloco 4** — bloco SQL único com várias consultas na mesma transação.

| Ordem no bloco | Objetivo | Funções / papéis cobertos |
|----------------|----------|---------------------------|
| 1ª | Roles Supabase | `anon`, `authenticated`, `service_role`, `postgres` |
| 2ª | Metadados + `pg_get_functiondef` | `preview_coupon_code`, `check_coupon_payment_access`, `validate_and_apply_coupon`, `increment_coupon_usage`, `decrement_coupon_usage`, `protect_users_billing_columns` — **owner**, **SECURITY DEFINER**, **`search_path_from_proconfig`** |
| 3ª | ACL explícita (`aclexplode`) | Mesma lista de funções |
| 4ª | EXECUTE a PUBLIC (ACL) | Mesma lista |
| 5ª | EXECUTE efetivo (`has_function_privilege`) | Papéis reais; mesma lista |
| 6ª | Descoberta `%coupon%` | Complementar |

**Não** executar RPCs — apenas colar o bloco e exportar resultados.  
Para compartilhar com o agente: preferir colunas `name`, `identity_args`, `security_definer`, `owner`, `search_path_from_proconfig`; **redigir** `definition`.

### 14.3 — Bloco 5 e Grupo 2

- **Bloco 5:** completar consultas de RLS, `pg_policies` e `relacl` (C4.1 §10 Bloco 5).
- **Grupo 2 (6.x):** somente após §6 com colunas gate confirmadas.

---

## 15. Histórico de subfases

| Subfase | Data | Resumo |
|---------|------|--------|
| C4.2 | 2026-11-24 | Abertura do acompanhamento |
| **C4.2.1** | 2026-11-24 | Registro dos 4 triggers; colunas pendentes; §14 próxima coleta |
| **C4.2.2** | 2026-11-24 | `information_schema.columns` recebido; gates §6 OK; §7 ELEGÍVEL |

---

## Referências

- Pacote SQL: [`FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md`](./FASE_023_C4_1_REVISAO_SQL_READ_ONLY.md)
- Diagnóstico Hosted (contexto): [`FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md`](./FASE_023_C4_DIAGNOSTICO_HOSTED_READ_ONLY.md) (se existir)