# IA-A.5.7.6 — Runbook de execução manual READ-ONLY (RPC 054)

| Campo | Valor |
|-------|--------|
| **Fase** | IA-A.5.7.6 |
| **Base** | Pacote [`IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql`](IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql) (revisões 5.7.5.1–5.7.5.3) |
| **Relatório de preparação** | [`IA_A_5_7_5_RELATORIO_PREPARACAO_SQL_READ_ONLY.md`](IA_A_5_7_5_RELATORIO_PREPARACAO_SQL_READ_ONLY.md) |
| **Template de coleta** | [`IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md`](IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md) |
| **Classificação deste documento** | **Preparação operacional — não constitui autorização automática de execução** |

---

## 1. Objetivo e escopo

### Objetivo

Permitir que um **responsável humano** execute, no **SQL Editor** do Supabase, as consultas **H1–H6** do pacote READ-ONLY e devolva evidências para análise documental (fechamento do diagnóstico iniciado em IA-A.5.7.4).

### Escopo incluído

- Coleta de metadados do catálogo PostgreSQL (`pg_proc`, ACL, dependências, `pg_get_functiondef`, histórico opcional).
- Evidências para homologação **parcial** H1–H6 (ainda **sem** H7 PostgREST com JWT real e **sem** H8 smoke).

### Escopo excluído

- Invocar `SELECT resolve_coach_context(...)` ou `supabase.rpc('resolve_coach_context', ...)`.
- Matriz funcional T1–T16 do runbook de apply (`FASE_IA_A5_6_3`).
- Apply da migration `054_resolve_coach_context.sql`.
- Qualquer DDL, DML, `GRANT`, `REVOKE`, `SET`, migration up/push.
- Homologação final §18 / liberação IA-A.5.8.

### Contrato cliente (referência apenas)

O app chama a RPC via PostgREST com `p_intent` e `p_company_id_hint` (`services/coach/resolveCoachContextService.ts`). **Esta execução não testa o cliente.**

---

## 2. Identificação do projeto correto

| Item | Valor obrigatório |
|------|-------------------|
| Nome do projeto | **fit-coach-ia** |
| Project ref | **`dbugchiwqwnrnnnsszel`** |
| API URL | `https://dbugchiwqwnrnnnsszel.supabase.co` |

**Atenção:** ambiente **compartilhado** desenvolvimento/produção. Erro de projeto impacta dados reais.

**Não** usar variáveis de ambiente locais (`DATABASE_URL`, etc.) como prova de destino — validar **visualmente** no Dashboard.

Migration de referência local: `supabase/migrations/054_resolve_coach_context.sql` (SHA-256: `31fb7e267d04ffddba09e7d8cb35043b79f38ae6c7488a775771d2ecdac8f8e6`).

---

## 3. Verificação visual antes de qualquer consulta

Executar **checklist mental** (anotar no template):

1. URL do navegador contém o ref **`dbugchiwqwnrnnnsszel`** (ou nome **fit-coach-ia** no seletor de projetos).
2. **Settings → General → Reference ID** = `dbugchiwqwnrnnnsszel`.
3. Não há outro projeto Supabase aberto em outra aba com SQL Editor ativo.
4. Você está na rota **SQL** / **SQL Editor** deste projeto (não em outro serviço).

Se **qualquer** item falhar → **interromper** (§10).

---

## 4. Abrir o SQL Editor

1. Acesse [https://supabase.com/dashboard](https://supabase.com/dashboard) e faça login.
2. Selecione o projeto **fit-coach-ia** / ref **`dbugchiwqwnrnnnsszel`**.
3. Menu lateral: **SQL Editor** (ou **SQL**).
4. Abra uma **nova query** (aba em branco).
5. Tenha à mão o arquivo [`IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql`](IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql) e o [`IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md`](IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md).

---

## 5. Regra de execução: um bloco por vez

**Não** colar o arquivo `.sql` inteiro e executar de uma vez.

Motivos:

- Resultados misturados dificultam arquivamento H1–H6.
- Um erro em bloco intermediário pode impedir identificar qual consulta falhou.
- Alguns blocos são condicionais (ex.: **H6 / 09-D**).

Para cada bloco:

1. Copiar **somente** o `SELECT` / `WITH … SELECT` (sem comentários obrigatório, mas recomendado manter o rótulo no template).
2. Colar na query do Editor.
3. Executar (**Run**).
4. Salvar saída no template (§6).
5. Prosseguir para o próximo bloco na ordem abaixo.

---

## 6. Ordem de execução e mapa H1–H6

Legenda de dependências:

- **→ H1** = anotar em A2 se assinatura canônica existe antes de interpretar H2/H5.
- **09-D** = executar **somente** se 09-B e 09-C-CHK satisfeitos (detalhe na seção H6).

### SEÇÃO 0 (pré-H1, recomendado)

| ID | Rótulo no `.sql` | # de queries |
|----|------------------|--------------|
| 0.1 | `version()` | 1 |
| 0.2 | `current_database`, `session_user`, … | 1 |

### H1 — Existência e assinatura

| ID | Rótulo | Notas |
|----|--------|--------|
| H1.1 | POST-054-A parte 1 — `function_exists` | |
| H1.2 | POST-054-A parte 2 — sobrecargas, defaults | **Registrar** todas as linhas; canônica = `p_intent text, p_company_id_hint uuid` |
| H1.B | POST-054-B | Implícito: `return_type` = `jsonb` na H1.2 |

### H2 — Segurança (somente se canônica existir em H1.2)

| ID | Rótulo |
|----|--------|
| H2.1 | POST-054-C — DEFINER, `volatility_code`, `is_stable` |
| H2.2 | POST-054-D — `proconfig` / search_path |
| H2.3 | POST-054-E — owner, `rolsuper`, `rolbypassrls` |
| H2.4 | H2 SUPP — `obj_description` (comment) |

Se H1.2 **não** tiver linha canônica: executar mesmo assim (zero linhas em H2) e anotar **função canônica ausente**.

### H3 — ACL (ordem F0 → F1 → F2 → F3 → SUPP)

| ID | Rótulo | Interpretação rápida |
|----|--------|----------------------|
| H3.1 | POST-054-F0 | OID(s) / assinaturas |
| H3.2 | POST-054-F1 | ACL direta; PUBLIC+EXECUTE = falha |
| H3.3 | POST-054-F2 | `role_exists`, `can_execute_effective` (NULL = função ou papel ausente) |
| H3.4 | POST-054-F3 | Auxiliar `information_schema` |
| H3.5 | H3 SUPP | `postgres` + demais por OID |

### H4 — Dependências

| ID | Rótulo |
|----|--------|
| H4.1 | POST-054-G — existência + classificação (`obrigatoria_054` / `opcional_054` / `contextual_opcional`) |
| H4.2 | CONSULTA 03 — colunas |
| H4.3 | CONSULTA 04 — `pg_constraint` |
| H4.4 | CONSULTA 04b — FK colunas |
| H4.5 | CONSULTA 05 — índices |
| H4.6 | CONSULTA 10 — matriz colunas (1º SELECT) |
| H4.7 | CONSULTA 10 — resumo contagens (2º SELECT / WITH) |
| H4.8 | CONSULTA 10 — `company_licenses.seat_role` + `is_nullable_when_present` |

### H5 — Definição Hosted (canônica)

| ID | Rótulo |
|----|--------|
| H5.1 | H5-1 — `pg_get_functiondef` (**exportar texto completo** em arquivo separado se muito grande) |
| H5.2 | H5-2 — métricas de tamanho |

Zero linhas: anotar se função ausente **ou** assinatura divergente (ver H1.2).

### H6 — Contexto estrutural e histórico

| ID | Rótulo | Condição |
|----|--------|----------|
| H6.1 | 09-A | sempre |
| H6.2 | 09-B | sempre |
| H6.3 | 09-C | sempre |
| H6.4 | 09-C-CHK | sempre |
| H6.5 | 09-D | **Somente** se 09-B = true **e** 09-C-CHK (`version`+`name`) = true |
| H6.6 | 09-E | sempre |
| H6.7 | 08 — RLS `pg_class` | sempre (`relkind` r/p) |
| H6.8 | 08 — `pg_policies` | sempre |
| H6.9 | H6 MARKERS | requer função canônica (senão zero linhas) |
| H6.10 | catalog hint (trecho CONSULTA 10) | sempre |

**09-D pulada:** status = **NÃO VERIFICADO** — **não** concluir que migration 054 nunca foi aplicada.

---

## 7. Como salvar resultados

1. Preencher [`IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md`](IA_A_5_7_6_TEMPLATE_RESULTADOS_HOSTED_RPC_054.md) (copiar para novo arquivo com data, ex.: `IA_A_5_7_6_RESULTADOS_<AAAA-MM-DD>.md`).
2. Para cada bloco (H1.1, H1.2, …):
   - Colar **tabela/resultado integral** do SQL Editor (CSV ou copiar grid).
   - Registrar **status**: OK | ZERO LINHAS | ERRO | NÃO EXECUTADO | NÃO VERIFICADO.
3. **H5-1:** se o resultado for muito grande, salvar o campo `hosted_function_definition` em arquivo `.sql` anexo (somente leitura, sem executar) e referenciar caminho no template.
4. Anotar **data/hora** (fuso local) e **executor** (nome ou iniciais — sem credenciais).

---

## 8. Zero linhas e erros

| Situação | Ação |
|----------|------|
| **Zero linhas** | Registrar como evidência (ex.: H5 com função ausente; H2 sem canônica). |
| **42P01** (relation does not exist) | Anotar objeto; comum em 09-D se pré-requisito ignorado — voltar à regra condicional. |
| **42501** (permission denied) | Status **NÃO VERIFICADO** para aquele bloco; não repetir com credencial diferente no mesmo Editor sem autorização. |
| **Erro de sintaxe** | Parar; não “corrigir” SQL no Hosted — reportar possível divergência de versão PG ou cópia incompleta. |
| **H3 F2** `canonical_signature_exists = false` | Esperado se RPC ausente; `can_execute_effective` deve ser NULL. |
| **H3 F2** `role_exists = false` | Papel não existe no cluster; `can_execute_effective` = NULL (≠ negação de privilégio). |

---

## 9. Identificação H1–H6 no material devolvido

Usar **exatamente** os IDs deste runbook (H1.1, H3.3, H4.6, …) no template, para cruzamento com a matriz §9 do relatório 5.7.5.

Não renomear blocos (ex.: “consulta 6”) sem o ID Hn.

---

## 10. Privacidade e compartilhamento

Antes de enviar resultados (chat, e-mail, repositório):

- **Remover** tokens, API keys, strings de conexão, `service_role`, `anon` keys.
- **Não** colar conteúdo de `.env`, JWT de usuários reais, nem dumps completos de tabelas de negócio.
- Este pacote **não** deve retornar linhas de alunos/academias; se alguma consulta customizada foi adicionada por engano, **não** compartilhar.
- `pg_get_functiondef` contém lógica da função, não dados de tenant — geralmente seguro para análise interna.

---

## 11. Critérios de interrupção (fail-closed operacional)

**Interromper** a sessão e **não** continuar se:

1. Project ref **≠** `dbugchiwqwnrnnnsszel`.
2. Dúvida se o SQL Editor é do projeto correto.
3. Aparecer prompt ou script sugerindo **apply** de migration / DDL.
4. Resultado inesperado de escrita (mensagem “INSERT/UPDATE”, “CREATE”, etc.) — reportar imediatamente.
5. Tentação de “testar” a RPC com `SELECT resolve_coach_context(...)` — **proibido** nesta fase.

Após interrupção: documentar o que foi executado até o ponto de parada no template.

---

## 12. Pós-execução (humano → análise)

1. Entregar template preenchido + anexo H5-1 (se aplicável).
2. Aguardar análise IA-A.5.7.6+ (classificação A/B/C/D documental, comparação H5 offline).
3. **Não** iniciar IA-A.5.8, apply 054 ou homologação H7/H8 sem autorização explícita.

---

## 13. O que o Cursor **não** faz nesta fase

- Não executa SQL no Hosted.
- Não usa Supabase CLI contra o remoto.
- Não invoca RPC nem aplica migration.

---

**IA-A.5.7.6 — RUNBOOK PREPARADO — AGUARDANDO AUTORIZAÇÃO HUMANA PARA EXECUÇÃO MANUAL.**