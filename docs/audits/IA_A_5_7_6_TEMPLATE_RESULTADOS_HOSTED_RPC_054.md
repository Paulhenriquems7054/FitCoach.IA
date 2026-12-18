# IA-A.5.7.6 — Template de resultados Hosted (RPC 054) — READ-ONLY

> Copie este arquivo para um novo documento (ex.: `IA_A_5_7_6_RESULTADOS_2026-12-17.md`) antes de preencher.  
> **Não** preencher com dados presumidos. **Não** incluir secrets, JWT ou API keys.

---

## Metadados da sessão

| Campo | Valor |
|-------|--------|
| Project ref (confirmado no Dashboard) | `dbugchiwqwnrnnnsszel` |
| Nome do projeto | fit-coach-ia |
| Executor (iniciais ou nome) | |
| Data/hora início | |
| Data/hora fim | |
| Runbook seguido | [`IA_A_5_7_6_RUNBOOK_EXECUCAO_MANUAL_READ_ONLY_RPC_054.md`](IA_A_5_7_6_RUNBOOK_EXECUCAO_MANUAL_READ_ONLY_RPC_054.md) |
| Pacote SQL | [`IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql`](IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql) |

**Checklist pré-execução (§3 do runbook):**

- [ ] Reference ID no Dashboard = `dbugchiwqwnrnnnsszel`
- [ ] SQL Editor aberto neste projeto (dev/prod compartilhado — ciente do risco)

---

## Legenda de status

| Status | Uso |
|--------|-----|
| **OK** | Executou; resultado copiado abaixo |
| **ZERO LINHAS** | Executou; retorno vazio (evidência válida) |
| **ERRO** | Código/mensagem PostgreSQL registrados |
| **NÃO EXECUTADO** | Pulado por decisão / interrupção |
| **NÃO VERIFICADO** | Pré-requisito não atendido (ex.: 09-D sem 09-B) |

---

## SEÇÃO 0 — Identificação da sessão SQL

### 0.1 — `version()`

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### 0.2 — `database_name`, `session_user`, `current_user`, `server_version_num`

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H1 — Existência e assinatura

### H1.1 — POST-054-A parte 1 (`function_exists`)

| Campo | Valor |
|-------|--------|
| Status | |
| `function_exists` | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H1.2 — POST-054-A parte 2 (sobrecargas)

| Campo | Valor |
|-------|--------|
| Status | |
| Número de linhas (sobrecargas) | |
| Linha canônica presente? (`p_intent text, p_company_id_hint uuid`) | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H2 — Propriedades de segurança

### H2.1 — POST-054-C

| Campo | Valor |
|-------|--------|
| Status | |
| `security_definer` | |
| `volatility_code` / `is_stable` | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H2.2 — POST-054-D (`proconfig`)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H2.3 — POST-054-E (owner)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H2.4 — H2 SUPP (comment)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H3 — ACL e privilégios

### H3.1 — POST-054-F0

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H3.2 — POST-054-F1 (ACL bruta)

| Campo | Valor |
|-------|--------|
| Status | |
| Linha PUBLIC + EXECUTE? | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H3.3 — POST-054-F2 (EXECUTE efetivo — 5.7.5.3)

| Campo | Valor |
|-------|--------|
| Status | |
| `canonical_signature_exists` | |
| Por papel: `role_exists` / `can_execute_effective` | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H3.4 — POST-054-F3

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H3.5 — H3 SUPP

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H4 — Dependências estruturais

### H4.1 — POST-054-G

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.2 — CONSULTA 03 (colunas)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.3 — CONSULTA 04 (`pg_constraint`)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.4 — CONSULTA 04b (FK colunas)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.5 — CONSULTA 05 (índices)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.6 — CONSULTA 10 (matriz colunas)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.7 — CONSULTA 10 (resumo contagens)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H4.8 — `company_licenses.seat_role`

| Campo | Valor |
|-------|--------|
| Status | |
| `column_presence` | |
| `is_nullable_when_present` | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H5 — Definição Hosted (comparação posterior)

### H5.1 — `pg_get_functiondef`

| Campo | Valor |
|-------|--------|
| Status | |
| Anexo externo (caminho/nome do arquivo, se usado) | |
| Observações | |

**Resultado integral** (ou referência ao anexo):

```text
(colar aqui ou: ver anexo H5-1_<data>.sql)
```

### H5.2 — Métricas de tamanho

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

---

## H6 — Histórico e contexto estrutural

### H6.1 — 09-A

| Campo | Valor |
|-------|--------|
| Status | |
| `schema_supabase_migrations_exists` | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.2 — 09-B

| Campo | Valor |
|-------|--------|
| Status | |
| `table_schema_migrations_exists` | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.3 — 09-C (colunas)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.4 — 09-C-CHK

| Campo | Valor |
|-------|--------|
| Status | |
| `has_version_col` | |
| `has_name_col` | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.5 — 09-D (histórico migration)

| Campo | Valor |
|-------|--------|
| Status | OK / ZERO LINHAS / ERRO / **NÃO EXECUTADO** / **NÃO VERIFICADO** |
| Pré-requisitos 09-B e 09-C-CHK atendidos? | |
| Observações (não inferir ausência de 054 se NÃO VERIFICADO) | |

**Resultado integral:**

```text
(colar aqui ou deixar vazio se NÃO VERIFICADO)
```

### H6.6 — 09-E (funções âncora)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.7 — 08 RLS (`pg_class`)

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.8 — 08 `pg_policies`

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.9 — H6 MARKERS

| Campo | Valor |
|-------|--------|
| Status | |
| Observações | |

**Resultado integral:**

```text
(colar aqui)
```

### H6.10 — catalog hint

| Campo | Valor |
|-------|--------|
| Status | |
| `function_present_in_catalog` | |
| `catalog_hint` | |

**Resultado integral:**

```text
(colar aqui)
```

---

## Resumo executivo (preencher ao final)

| Item | Conclusão preliminar (humano) |
|------|-------------------------------|
| Função canônica existe no catálogo? | |
| Assinatura alinhada à 054? | |
| H2 segurança (DEFINER, search_path) | |
| H3 ACL (authenticated / anon / PUBLIC) | |
| H4 deps obrigatórias (`company_licenses`, `company_memberships`) | |
| H5 corpo exportado para diff offline? | |
| H6 / 09-D | |
| Interrupções ou dúvidas | |

---

## Declaração do executor

- [ ] Executei **somente** SELECT / WITH…SELECT do pacote 5.7.5.
- [ ] **Não** invoquei `resolve_coach_context`.
- [ ] **Não** apliquei migration 054 nem DDL/DML.
- [ ] Removi/mascarrei credenciais antes de compartilhar este arquivo.

**Assinatura / data:**

---

**Template vazio — IA-A.5.7.6 — aguardando execução manual autorizada.**