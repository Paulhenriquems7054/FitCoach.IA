# IA-A.5.7.6 — Resultados Hosted (RPC 054) — READ-ONLY

> Evidências da execução manual no SQL Editor — projeto **fit-coach-ia** (`dbugchiwqwnrnnnsszel`).  
> Objeto: `public.resolve_coach_context(p_intent text, p_company_id_hint uuid)` — migration repo `supabase/migrations/054_resolve_coach_context.sql` (R4 / comment IA-A.5.5-R4).

---

## Metadados da sessão

| Campo | Valor |
|-------|--------|
| Project ref | `dbugchiwqwnrnnnsszel` |
| Nome do projeto | fit-coach-ia |
| Executor (iniciais ou nome) | _(preencher se arquivar oficialmente)_ |
| Data/hora início / fim | _(preencher)_ |
| Runbook | [`IA_A_5_7_6_RUNBOOK_EXECUCAO_MANUAL_READ_ONLY_RPC_054.md`](IA_A_5_7_6_RUNBOOK_EXECUCAO_MANUAL_READ_ONLY_RPC_054.md) |
| Pacote SQL | [`IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql`](IA_A_5_7_5_PACOTE_SQL_READ_ONLY_RPC_054.sql) |
| Artefato local 054 (referência) | SHA-256 `31fb7e267d04ffddba09e7d8cb35043b79f38ae6c7488a775771d2ecdac8f8e6` |

**Checklist pré-execução:**

- [x] Reference ID no Dashboard = `dbugchiwqwnrnnnsszel`
- [x] SQL Editor neste projeto (dev/prod compartilhado — risco reconhecido)

---

## Veredito único (IA-A.5.7.6 — catálogo READ-ONLY)

**Classificação documental:** **CENÁRIO B — RPC existente e compatível no catálogo Hosted (H1–H4, H3, H6 estático; H5 equivalente semântico ao 054 R4).**

**Não equivale a:**

- homologação operacional completa §18 (faltam **H7** JWT/PostgREST real e **H8** smoke);
- prova de “054 aplicada via `supabase db push`” (histórico `supabase_migrations` indisponível — H6.5 **NÃO VERIFICADO**);
- autorização para **IA-A.5.8**, re-apply da 054 ou rollout de piloto sem aprovação humana explícita.

**Síntese:** Existe **uma** função canônica (OID **166543**) com metadados de segurança, ACL e dependências alinhados à 054 R4. Corpo exportado (H5.1) e migration local são **equivalentes em lógica**; diferenças restritas a wrapper do catálogo (`::text` casts, `SET search_path TO`, `$function$`, CRLF `\r\n`). Marcadores H6.9 **12/12** presentes.

---

## H5 — Comparação corpo Hosted vs repo (P1)

| Métrica | Hosted (H5.2) | Repo (trecho `DECLARE…END` normalizado LF) |
|---------|---------------|---------------------------------------------|
| `pg_get_functiondef` completo | 13 599 chars, ~427 linhas | Arquivo migration 14 038 bytes (inclui COMMENT, REVOKE, GRANT) |
| Corpo plpgsql isolado | CRLF no `$function$` | ~12 904 chars, 418 linhas |

**Conclusão P1:** **Aceito** — equivalente semântico ao `054_resolve_coach_context.sql` R4. Não comparar hash direto arquivo vs `pg_get_functiondef`.

**Reexecução H5.1/H5.2:** evidência coletada (OID 166543, identity_args canônicos).

---

## Tabela resumo por bloco

| Bloco | Status | Conclusão |
|-------|--------|-----------|
| **0.1** | OK | PostgreSQL **17.12** |
| **0.2** | OK | DB `postgres`, sessão **postgres**, `server_version_num` **170012** |
| **H1.1** | OK | `function_exists: true` |
| **H1.2** | OK | 1 sobrecarga; assinatura canônica; **jsonb**; **plpgsql**; defaults corretos |
| **H2.1–H2.4** | OK | DEFINER, STABLE, `search_path`, comment R4, owner postgres |
| **H3.*** | OK | `authenticated` EXECUTE; **anon** sem EXECUTE efetivo; sem PUBLIC no explode |
| **H4.*** | OK | 5 tabelas; **13/13** colunas críticas; `seat_role` nullable YES |
| **H5.1–H5.2** | OK | Corpo R4 exportado; métricas acima |
| **H6.1–H6.4** | OK | `supabase_migrations` ausente; 09-C zero linhas; CHK false |
| **H6.5** | **NÃO VERIFICADO** | **Não executar** — tentativa gerou `42P01` (esperado); não inferir ausência da 054 |
| **H6.6–H6.10** | OK | Âncoras, RLS, políticas parciais, MARKERS 12/12, `FUNCTION_PRESENT_REVIEW_H5` |

---

## Resumo executivo (matriz §18 — escopo 5.7.6)

| Item | Conclusão |
|------|-----------|
| Função canônica no catálogo? | **Sim** |
| Assinatura alinhada à 054? | **Sim** |
| H2 segurança | **Sim** |
| H3 ACL | **Sim** |
| H4 dependências | **Sim** |
| H5 corpo vs repo | **Equivalente semântico (P1 fechado)** |
| H6 / 09-D | **NÃO VERIFICADO** |
| H7 invocação RPC (JWT real) | **Pendente** |
| H8 smoke / piloto | **Pendente** |

---

## Pendências (antes de homologação §18 / IA-A.5.8)

| ID | Ação | Status |
|----|------|--------|
| P1 | Diff normalizado H5 | **Concluído** (documental) |
| P2 | H7 — `.rpc('resolve_coach_context', …)` com JWT de teste | Pendente |
| P3 | H8 — smoke acordado | Pendente |
| P4 | Atualizar docs que afirmam “054 não no Hosted” | **Concluído** (ADR + runbook 5.6.3 §13; revisar outros legados sob demanda) |

---

## Observações técnicas

1. Sessão SQL Editor como `postgres` não substitui H7 com role `authenticated` via PostgREST.
2. `service_role` com EXECUTE: informativo; contrato app = `authenticated`.
3. `student_academy_links`: sem FK listada para `academy_subscriptions` em H4.4; RPC legado usa lookup por `id` + `status`.
4. Premissa legada “054 ausente no Hosted” está **obsoleta** face a este catálogo.

---

## Declaração do executor

- [x] Executei somente SELECT / WITH…SELECT do pacote 5.7.5 (exceto H6.5 contra runbook — registrado).
- [x] Não invoquei `resolve_coach_context` como teste funcional na sessão SQL.
- [x] Não apliquei migration 054 nem DDL/DML.
- [ ] Assinatura / data: _______________________

---

## Próximo passo — H7 (fora do SQL Editor)

Homologação funcional: matriz **§18** em [`FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md`](FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md) (H7 = PostgREST com JWT real).

1. Login no app (ou Supabase client) como usuário de **teste** — role `authenticated`.
2. Invocar `resolveCoachContext` / `.rpc('resolve_coach_context', { p_intent, p_company_id_hint })` via [`services/coach/resolveCoachContextService.ts`](../../services/coach/resolveCoachContextService.ts).
3. Registrar JSON (sem tokens): cenários mínimos **T1, T2, T5, T8, T12a, T13a–d, T14, T15, T16** conforme runbook §6.
4. **Não** usar SQL Editor `SELECT resolve_coach_context(...)` como substituto de H7.

**Documento gerado:** 2026-12-18 — **IA-A.5.8: bloqueada** até H7/H8 + aprovação explícita.