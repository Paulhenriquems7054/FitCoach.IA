# FASE 1.2.8 — Runbook de execução manual (Hosted READ-ONLY)

**Projeto:** FitCoach.IA  
**Supabase Project Ref:** `dbugchiwqwnrnnnsszel`  
**Pacote SQL:** [`docs/sql/FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.sql`](../sql/FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.sql)  
**Data de referência:** 23/12/2026  

---

## 1. Antes de começar

1. Confirme que está no projeto correto no [Supabase Dashboard](https://supabase.com/dashboard).
2. Confirme visualmente o **Project Ref:** `dbugchiwqwnrnnnsszel` (Settings → General).
3. Abra **SQL Editor** (não use API, CLI linkada nem migrations apply).
4. Leia o cabeçalho do arquivo SQL (regras READ-ONLY).
5. **Não** execute RPCs de negócio, webhooks, `set_config`, `SET ROLE`, DDL ou DML.
6. **Não** cole SQL de outras fontes nesta sessão de homologação.

**Ambiente compartilhado (dev/prod):** qualquer SQL que não seja SELECT de catálogo é proibido neste runbook.

---

## 2. Como executar

1. Abra o arquivo `FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.sql` no editor local.
2. Copie **um bloco por vez** (H1-A, H1-B, …, H8-E), na ordem sugerida.
3. Cole no SQL Editor e execute (**Run**).
4. Se o resultado for grande (H1-C, H3-D, H8-D), use **Download CSV** ou copie o texto completo para arquivo de evidência.
5. Se uma consulta falhar, **anote o erro exato** e passe para a próxima (salvo dependência explícita).
6. **H5-C:** execute somente se **H5-B** listar colunas de `supabase_migrations.schema_migrations`. Se falhar com `relation does not exist`, registre: `HISTÓRICO DE MIGRATIONS NÃO CONFIRMADO`.

---

## 3. Tabela de acompanhamento

| Bloco | Objetivo | Resultado |
|-------|----------|-----------|
| H1 | Definição do trigger `protect_users_billing_columns` | Pendente |
| H2 | Triggers em `public.users` | Pendente |
| H3 | Compatibilidade 053 / 060 / 061 (texto no catálogo) | Pendente |
| H4 | `prepare_student_ai_byok_profile` e permissões | Pendente |
| H5 | Histórico de migrations | Pendente |
| H6 | RLS e policies em `users` | Pendente |
| H7 | GRANTS tabela/coluna em `users` | Pendente |
| H8 | Funções Trusted Billing / GUCs | Pendente |

**Status geral da Fase 1.2.8:** `PACOTE PREPARADO — HOMOLOGAÇÃO HOSTED PENDENTE`

---

## 4. Modelo de registro por sub-bloco

Preencha uma linha (ou seção) por execução:

| Campo | Valor |
|-------|--------|
| Bloco executado | Ex.: H3-B |
| Data e horário (UTC-3) | |
| Executor | Nome |
| Sucesso? | Sim / Não |
| Erro (se houver) | Mensagem completa |
| Observação | Ex.: função ausente; trigger desabilitado |
| Evidência anexada | Caminho do arquivo ou link interno |

### Exemplo

| Campo | Valor |
|-------|--------|
| Bloco executado | H1-C |
| Data e horário | 2026-12-23 14:30 |
| Executor | João |
| Sucesso? | Sim |
| Erro | — |
| Observação | Corpo contém `profile_update` e `profile_billing_cols` |
| Evidência | `evidencias/2026-12-23_H1-C_protect_def.txt` |

---

## 5. Ordem recomendada e dependências

| Ordem | Bloco | Dependência |
|-------|-------|-------------|
| 1 | H1-A → H1-D | — |
| 2 | H2-A → H2-D | H1 opcional |
| 3 | H3-A → H3-D | H1-C ajuda interpretação |
| 4 | H4-A → H4-D | — |
| 5 | H5-A → H5-D; depois H5-C se aplicável | H5-B |
| 6 | H6-A → H6-D | — |
| 7 | H7-A → H7-F | H6 para leitura conjunta |
| 8 | H8-A → H8-E | H4/H1 |

---

## 6. O que enviar na revisão

1. Tabela de acompanhamento (§3) atualizada.
2. Registros por sub-bloco (§4) com erros documentados.
3. Arquivos de evidência para: **H1-C**, **H3-B**, **H3-D**, **H4-D**, **H6-B**, **H7-A**, **H8-A** (mínimo).
4. Referência ao documento de análise: [`FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.md`](FASE_1_2_8_HOMOLOGACAO_HOSTED_READ_ONLY.md) (seção C — Evidências Hosted).

**Não** interpretar sozinho como “homologação aprovada”; a classificação de riscos será feita após revisão dos resultados.

---

## 7. Proibições (checklist rápido)

- [ ] Não executei `prepare_student_ai_byok_profile()` nem outras RPCs de negócio.
- [ ] Não executei UPDATE/INSERT/DELETE em `users` ou outras tabelas.
- [ ] Não apliquei migrations.
- [ ] Não alterei policies, GRANTs ou funções.
- [ ] Não disparei Edge Functions / webhooks.

---

*Fim do runbook FASE 1.2.8.*