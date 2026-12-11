# FASE 024.10.3 — Validação final do pacote de coleta Hosted (READ-ONLY)

**Projeto:** FitCoach.IA  
**Data:** 2026-11-26  
**Modo:** Auditoria **local** (Cursor) — sem conexão ao Supabase Hosted  
**Pacote validado:** [`docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql`](../sql/FASE_024_10_2_HOSTED_READ_ONLY.sql) (revisões 024.10.2.1 + **024.10.2.2**)  
**Roteiro:** [`FASE_024_10_2_PREPARACAO_COLETA_HOSTED.md`](./FASE_024_10_2_PREPARACAO_COLETA_HOSTED.md)

---

## 1. Resumo executivo

O pacote SQL contém **apenas** operações de leitura de catálogo (`SELECT`, subconsultas `EXISTS`, CTEs). Não há DML, DDL, `GRANT`/`REVOKE`, `CALL` de RPCs de negócio nem `set_config`. O roteiro de preparação está alinhado com os IDs do SQL, orienta execução manual bloco a bloco, não prescreve apply de migrations e não declara o Hosted compatível antes da coleta.

A consulta **[E-04b-04]** está corrigida (024.10.2.2): associação correta `tc`↔`kcu` e `ccu` sem exigir igualdade entre tabelas de origem e referenciada.

**Classificação final:** **APROVADO PARA COLETA READ-ONLY**

Isso autoriza **somente** execução manual no SQL Editor para obter evidências. **Não** significa Hosted seguro, compatível com o repositório ou apto para implementação/migrations.

---

## 2. Arquivos inspecionados

| Arquivo | Ação |
|---------|------|
| `docs/sql/FASE_024_10_2_HOSTED_READ_ONLY.sql` | Leitura integral (688 linhas) |
| `docs/audits/FASE_024_10_2_PREPARACAO_COLETA_HOSTED.md` | Leitura integral |
| Migrations, serviços, Hosted | **Não** alterados, **não** acessados |

---

## 3. Integridade e segurança do SQL

### 3.1 Comandos mutáveis

| Verificação | Resultado |
|-------------|-----------|
| `INSERT` / `UPDATE` / `DELETE` / `TRUNCATE` | Ausentes |
| DDL (`CREATE` / `ALTER` / `DROP`) | Ausente |
| `GRANT` / `REVOKE` | Ausente |
| `CALL` / `SELECT * FROM rpc(...)` | Ausente |
| `set_config` / `SET` de GUCs mutáveis | Ausente |
| [H-MIG-04] | **Comentado** (evita erro se `schema_migrations` inexistente) |

Funções invocadas são **somente leitura de metadados**: `pg_get_functiondef`, `pg_get_triggerdef`, `pg_get_constraintdef`, `pg_get_viewdef`, `has_function_privilege`, `version`, `current_*`.

### 3.2 Identificação e organização

Todos os blocos principais possuem comentário `-- [ID]`. Exceções menores (mesmo ID lógico):

- **[E-04b-01]**: dois `SELECT` consecutivos (existência + colunas) — sem segundo rótulo, mas mesmo bloco.
- **[D-02]**: dois `SELECT` (flags + `function_definition`) — roteiro trata como D-02 único.

### 3.3 Catálogo e JOINs (amostra crítica)

| Consulta | Avaliação |
|----------|-----------|
| G-EXEC-01-A2 | Overloads só em `public`; ausentes com `overload_count = 0` |
| G-TRG-01-E | `pg_depend`: `classid = pg_trigger`, `refclassid = pg_proc` |
| E-04b-04 | Ver § 4 |
| D-CAT-01 / INV-B-04 | `relkind IN ('r', 'p')` |
| G-EXEC-01-A | `JOIN` em `public`; ausência não aparece (complementar a A2) |

### 3.4 RLS, políticas e privilégios

| Consulta | O que distingue |
|----------|-----------------|
| **INV-B-04** | `relrowsecurity` (habilitado), `relforcerowsecurity` (forçado) |
| **E-04b-03** | Políticas em `pg_policies` (0 linhas ≠ segurança) |
| **INV-B-05** | `role_table_grants` inclui `TRUNCATE` e `is_grantable` |
| **G-USR-01** | Grants em `users`, `companies`, `company_memberships`, `company_licenses` |

Comentários no SQL e no roteiro deixam claro: **`is_grantable = NO` ainda é privilégio concedido**.

**Lacuna não bloqueadora:** **G-USR-01** e **INV-B-05** não filtram explicitamente a role `postgres`; no painel Supabase o executor costuma ser superuser — grants efetivos de `postgres` vêm do catálogo implícito. Para reconciliação fina, o executor pode anotar `current_user` de **META-01**.

### 3.5 Funções, triggers e constraints

- **Funções:** `pg_proc` + `n.nspname = 'public'`, assinaturas, `prosecdef`, `proconfig`, owner, `has_function_privilege` (G-EXEC-01-A), flags ILIKE documentadas como indicadores.
- **Triggers:** `pg_get_triggerdef`, `tgrelid`→`users` / `invites`, dependências G-TRG-01-E.
- **Constraints em `invites`:** E-04b-02 via `pg_constraint` (todos os `contype`).
- **FK relacionadas a `invites`:** E-04b-04 (escopo FK explícito no filtro `constraint_type`).

### 3.6 Uso de nomes de objetos do repositório

Listas em **D-CAT-01/02**, **G-EXEC-01-A/A2** e comentários referem objetos **esperados** nas migrations 022–025b ou no app — com justificativa nos comentários e no roteiro. Consultas usam `EXISTS`, `LEFT JOIN` ou retornam 0 linhas quando o objeto não existe; **não assumem** que o Hosted tem o objeto.

### 3.7 Classificação de requisitos pós-coleta

O pacote permite, após execução, classificar requisitos de compatibilidade como **confirmado**, **reprovado** ou **inconclusivo** (ex.: função ausente → inconclusivo até comparar com política de apply; flags ILIKE divergentes → inconclusivo até diff de corpo).

---

## 4. Revisão específica — [E-04b-04]

### 4.1 Checklist 024.10.2.2

| Critério | Status |
|----------|--------|
| `tc.table_name = kcu.table_name` na associação `tc`↔`kcu` | **Sim** (L401) |
| **Ausência** de `ccu.table_name = tc.table_name` | **Sim** |
| Tabela referenciada pode ≠ tabela de origem | **Sim** (`ccu` via `constraint_name` + `constraint_schema`) |
| FKs **partindo** de `invites` | **Sim** (`tc.table_name = 'invites'`) |
| FKs **apontando** para `invites` | **Sim** (`ccu.table_name = 'invites'`) |
| Colunas origem e destino | **Sim** (`kcu.column_name`, `ccu.*`) |
| Ordenação com `kcu.ordinal_position` | **Sim** (L408) |

### 4.2 Consulta integral (como no arquivo)

```sql
SELECT tc.constraint_name,
       tc.table_name,
       kcu.column_name,
       ccu.table_name AS foreign_table_name,
       ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
 AND tc.table_name = kcu.table_name
LEFT JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name
 AND ccu.constraint_schema = tc.constraint_schema
WHERE tc.table_schema = 'public'
  AND tc.constraint_type = 'FOREIGN KEY'
  AND (tc.table_name = 'invites' OR ccu.table_name = 'invites')
ORDER BY tc.table_name, tc.constraint_name, kcu.ordinal_position;
```

### 4.3 `constraint_catalog` — recomendação (sem alteração no pacote)

`information_schema.table_constraints` e `constraint_column_usage` expõem `constraint_catalog`. Em PostgreSQL single-database (Supabase Hosted), join por **`constraint_name` + `constraint_schema`** é suficiente na prática.

Incluir `AND ccu.constraint_catalog = tc.constraint_catalog` seria alinhado ao SQL padrão e útil em cenários multi-catalog; **não é bloqueador** para este pacote. **Não alterar** agora salvo autorização: ganho marginal no Hosted e risco desnecessário de divergência documental.

### 4.4 Ressalva técnica (não bloqueadora)

FK **compostas**: o join `ccu` não emparelha `kcu.ordinal_position = ccu.ordinal_position`. Pode gerar combinações extras em FKs multi-coluna. Para `invites` (tipicamente FKs simples), impacto baixo na coleta; interpretar com cuidado se aparecerem muitas linhas para uma única `constraint_name`.

---

## 5. Segurança do pacote (escopo das consultas)

| Tema | Consultas | Observação |
|------|-----------|------------|
| RLS `invites` | INV-B-04, E-04b-03 | Distingue enabled/forced vs policies |
| Grants `anon` / `authenticated` / `service_role` | INV-B-05, G-USR-01 | TRUNCATE listado em `privilege_type` |
| Policies | E-04b-03 | Expressões podem conter lógica sensível — export interno |
| SECURITY DEFINER / `proconfig` | G-TRG-01-A, G-EXEC-01-A, JOIN-REDEEM-01-A, E-04b-08, D-02 | `proconfig` ≠ `search_path` efetivo (documentado) |
| Trigger billing | G-TRG-01-* | Corpo + flags + deps |
| Join code / redeem | JOIN-REDEEM-01-* | P0 conflito 022×023 |
| EXECUTE RPC | G-EXEC-01-A/C | `has_function_privilege` preferível a só `routine_privileges` |
| Integridade empresas / convites | E-04b-04, E-04b-08, D-CAT | FKs e `link_staff` |

Nenhuma consulta **altera** superfície de ataque; apenas **mede** o estado atual.

---

## 6. Coerência entre SQL e roteiro

| Critério | Status |
|----------|--------|
| IDs do índice (prep §3) cobrem o SQL | **Sim**, com nota E-04b-01/D-02 multi-bloco |
| Ordem de execução alinhada | **Sim** (§4) |
| Não instrui apply de migrations | **Sim** |
| Resultados vazios ≠ segurança | **Sim** (limitações §3, flags ILIKE) |
| Como salvar/compartilhar resultados | **Sim** (§5 — resumos, sem PII) |
| Preservar erros PostgreSQL | **Sim** (42P01, H-MIG-04 condicional) |
| Não declara Hosted compatível | **Sim** (“aguardar resultados”, pendências §9) |
| Projeto correto (produção única) | **Implícito** via auditoria 024.10; roteiro não repete URL — **ressalva menor**: executor deve confirmar projeto Supabase de produção antes de colar |

**Inconsistência documental (não bloqueadora):** o prep cita revisão **024.10.2.1** mas não **024.10.2.2** (E-04b-04). O SQL já reflete 024.10.2.2.

**Inconsistência de escopo (não bloqueadora):** **G-EXEC-01-A** lista mais RPCs que **G-EXEC-01-A2**; A2 é subconjunto “checklist P0”. Coerente com comentários, mas o roteiro poderia explicitar A ⊃ A2.

---

## 7. Inconsistências e ressalvas (sem bloqueio à coleta)

| # | Severidade | Descrição |
|---|------------|-----------|
| R1 | Baixa | Prep MD sem menção explícita à revisão 024.10.2.2 |
| R2 | Baixa | E-04b-04: FK compostas sem join por `ordinal_position` em `ccu` |
| R3 | Baixa | G-USR-01 / INV-B-05: filtro não inclui `postgres` como grantee |
| R4 | Baixa | G-EXEC-01-A vs A2: cardinalidades de lista distintas |
| R5 | Informativa | E-04b-05: varredura `pg_get_functiondef` — custo em bases grandes (já documentado) |
| R6 | Informativa | H-MIG-03 executável sempre; retorna 0 linhas se tabela ausente (sem erro) |

**Nenhum item R1–R6 impede execução READ-ONLY segura do pacote.**

---

## 8. Matriz de coleta

Prioridade: **P0** = bloqueador para decisão de implementação no Hosted (após coleta); **P1** = alto; **P2** = complementar.

| Código | Objetivo | O que comprova | Resultado esperado | Prioridade |
|--------|----------|----------------|--------------------|------------|
| META-01 | Contexto | DB, role da sessão, versão PG | 1 linha | P2 |
| G-TRG-01-A | Catálogo `protect_users_billing_columns` | Existe, SD, proconfig, owner | 0–1+ overloads | **P0** |
| G-TRG-01-B | Corpo trigger function | Texto vs migration 022 | 0 ou corpo grande | **P0** |
| G-TRG-01-C | Flags no corpo | Indícios redeem_join, academias_id, GUCs | 0 ou booleans | **P0** |
| G-TRG-01-D | Triggers em `users` | Nomes e defs (billing) | ≥0 linhas | **P0** |
| G-TRG-01-E | Deps trigger→função | Ligação pg_depend | ≥0 linhas | P1 |
| JOIN-REDEEM-01-A | Catálogo `redeem_company_join_code` | Overloads, SD, owner | 0 ou 1+ | **P0** |
| JOIN-REDEEM-01-B | Corpo redeem | 022 vs 023 no Hosted | 0 ou corpo | **P0** |
| JOIN-REDEEM-01-C | Flags redeem | gym_id, GUC redeem_join, etc. | 0 ou flags | **P0** |
| JOIN-REDEEM-01-D | `preview_company_join_code` | Par preview/redeem | 0 ou 1+ | P1 |
| G-EXEC-01-A | RPCs + `has_function_privilege` | Existência e EXECUTE por papel | Só RPCs existentes | **P0** |
| G-EXEC-01-A2 | Checklist existência | Sempre 12 linhas, overload public | 12 linhas | **P0** |
| G-EXEC-01-B | Overloads críticos | academy_consume, link_staff, etc. | 0–4 grupos | **P0** |
| G-EXEC-01-C | EXECUTE PUBLIC/anon (information_schema) | Indício grants legados | ≥0 | P1 |
| INV-B-04 | RLS `invites` | enabled / forced | 0–1 linha | **P0** |
| INV-B-05 | Grants tabela `invites` | Incl. TRUNCATE; is_grantable | 0 se sem tabela | **P0** |
| E-04b-01 | Existe + colunas `invites` | Schema vs app/025b | 1 linha + N colunas | P1 |
| E-04b-02 | Constraints em `invites` | PK/FK/CHECK/UNIQUE | ≥0 | P1 |
| E-04b-03 | Policies `invites` | RLS fino | 0+ | **P0** |
| E-04b-04 | FKs com/para `invites` | Origem/destino distintos | ≥0 | P1 |
| E-04b-05 | Funções citando invites | Deps antes de REVOKE | ≥0 | P1 |
| E-04b-06 | Triggers em invites | Automatismos | ≥0 | P2 |
| E-04b-07 | Views com invites | Superfície extra | ≥0 | P2 |
| E-04b-08 | `link_staff_company_membership` | Args, proconfig, flags | ≥0 | **P0** |
| E-04b-09 | Corpo `link_staff` (opcional) | Diff 025b | 0 ou corpo | P1 |
| D-CAT-01 | Tabelas 022–025b | exists_flag por nome | 10 linhas | **P0** |
| D-CAT-02 | Colunas esperadas | present true/false | 14 linhas | **P0** |
| D-01 | Constraints `company_monthly_usage` | UNIQUE 025 | 0 ou N | P1 |
| D-02 | `academy_consume_usage` flags + corpo | 025b consumo | 0 ou N overloads | **P0** |
| D-02b | `verificar_limite_antes_uso` | Overloads company | ≥0 | P1 |
| D-03 | Stub 013/024 | `deprecated_use_join_code` | ≥0 | P2 |
| H-MIG-01 | Schema migrations Supabase | Existe? | 1 linha boolean | P2 |
| H-MIG-02 | Tabela `schema_migrations` | Existe? | 1 linha boolean | P2 |
| H-MIG-03 | Colunas histórico | Metadado | 0+ | P2 |
| H-MIG-04 | Versões 022–025b | Histórico apply | Comentado; 0+ se descomentado | P2 |
| G-USR-01 | Grants tabelas críticas | UPDATE cliente em `users` | ≥0 | **P0** |

### Bloqueadores de implementação (após interpretar resultados — não do pacote em si)

Qualquer um destes **no Hosted**, se **reprovado** vs repo/objetivo de segurança, bloqueia implementação **até** plano de remediação:

1. **G-TRG-01** + **JOIN-REDEEM-01**: conflito trigger `redeem_join` vs UPDATE tenant em redeem.  
2. **INV-B-04/05** + **E-04b-03**: RLS off e/ou grants amplos em `invites` (histórico CRÍTICO).  
3. **G-EXEC-01-A/C**: RPC sensíveis com EXECUTE para `anon`/PUBLIC.  
4. **D-CAT** + **D-02**: apply parcial de consumo/multi-tenant sem objetos 025b.  
5. **G-USR-01**: `authenticated` com UPDATE amplo em `users` sem proteção equivalente ao repo.

---

## 9. Classificação final

| Veredito | Condição |
|----------|----------|
| **APROVADO PARA COLETA READ-ONLY** | Consultas não mutáveis; roteiro coerente; sem erro técnico bloqueador no SQL |

**Não aprovado para:** implementação, apply de migrations, go-live, ou inferência de que o banco está seguro.

---

## 10. Pendências antes / durante a coleta

| Pendência | Responsável |
|-----------|-------------|
| Confirmar projeto Supabase **produção** no painel | Proprietário |
| Executar pacote bloco a bloco; guardar erros SQL íntegros | Proprietário |
| Reconfirmar **INV-B-04/B-05** se estado atual for decisivo | Proprietário |
| Descomentar **H-MIG-04** somente se **H-MIG-02** = true | Proprietário |
| Devolver resumos por ID (sem PII) para reconciliação 024.10.4+ | Proprietário |
| Atualizar prep MD com nota 024.10.2.2 (opcional, cosmético) | Somente se autorizado |

---

## 11. Confirmações de escopo

- **Nenhum** acesso, query ou alteração foi realizado no **Supabase Hosted**.
- **Nenhum** commit ou push foi realizado nesta fase.
- **Nenhuma** migration foi aplicada.

**Aguardar autorização** para coleta manual, reconciliação fechada ou qualquer implementação.