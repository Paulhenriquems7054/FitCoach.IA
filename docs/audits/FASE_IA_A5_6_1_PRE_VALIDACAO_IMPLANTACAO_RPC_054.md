# FASE IA-A.5.6.1 — Pré-validação de implantação da RPC 054

**Data:** 2025-12-15  
**Modo:** READ-ONLY — nenhum SQL remoto, nenhuma alteração de implementação ou da migration 054.  
**Projeto Supabase:** compartilhado dev/prod (`dbugchiwqwnrnnnsszel` — referência documental em `FASE_IA_A5_HOSTED_READONLY.sql`).  
**Função:** `public.resolve_coach_context(TEXT, UUID)` — migration `supabase/migrations/054_resolve_coach_context.sql` (versão R4).

---

## 1. Resumo executivo

| Pergunta | Resposta |
|----------|----------|
| A migration 054 está **correta e testada localmente**? | **Sim** — 25 cenários SQL (R4), harness; Jest/build (fases anteriores). |
| Está **comprovada no Hosted**? | **Não** — função **ausente** por definição do escopo; tabelas com **evidência histórica parcial** em pacotes READ-ONLY antigos, **não revalidada nesta fase**. |
| Pode aplicar sem risco em produto único? | **Somente com janela controlada**, backup, checklist pós-apply e **decisão humana** — não nesta fase. |
| Impacto imediato pós-apply | **Baixo** no chat legado; **médio** em `getAICoachTip` / `completeAI` (passa a resolver contexto real). |

**Veredito final:** **DEPENDE DE DECISÃO HUMANA** — migration **preparada localmente** (COMPROVADO LOCALMENTE); pré-requisitos Hosted e pós-apply **NÃO VERIFICADOS** nesta sessão.

---

## 2. Escopo e limitações

- **Feito:** inspeção da 054, dependências 012b/013–015/023/040/049, docs Hosted READ-ONLY existentes, testes locais já documentados (R4/R3/5.6).
- **Não feito:** SQL Editor, `db push`, consultas ao projeto remoto, leitura de `supabase_migrations.schema_migrations` no Hosted.
- **Não presumido:** igualdade Hosted ↔ `fitcoach_054_r2`; estado pós-apply BYOK 030–052 (runbook A6 marca apply em 2025-12-14 — **não reconfirmado aqui**).

---

## 3. Migration 054 analisada

| Aspecto | Evidência (arquivo) | Classificação |
|---------|---------------------|---------------|
| Assinatura | `(p_intent TEXT DEFAULT 'student_self', p_company_id_hint UUID DEFAULT NULL)` L8–11 | COMPROVADO LOCALMENTE |
| Retorno | `JSONB` (`ok`, `code`, campos de contexto/erro) | COMPROVADO LOCALMENTE |
| Linguagem | `plpgsql`, `STABLE` | COMPROVADO LOCALMENTE |
| `SECURITY DEFINER` | L15 | COMPROVADO LOCALMENTE |
| `search_path` | `pg_catalog, public` L16 | COMPROVADO LOCALMENTE |
| Identidade | `uid := auth.uid()` L19; sem `p_user_id` | COMPROVADO LOCALMENTE |
| Objetos qualificados | `public.company_*`, `public.student_academy_links`, etc. | COMPROVADO LOCALMENTE |
| Tabelas ausentes | `to_regclass` → flags `v_has_*` L42–45 | COMPROVADO LOCALMENTE |
| Fail-closed legado R4 | L365–405 — nega sem `academy_subscriptions` / registro / `active` | COMPROVADO LOCALMENTE |
| Staff R3 | `STAFF_ROLE_NOT_ALLOWED` vs `NO_ACTIVE_MEMBERSHIP` L71–116 | COMPROVADO LOCALMENTE |
| Grants | `REVOKE` PUBLIC/anon; `GRANT EXECUTE` authenticated L442–444 | COMPROVADO LOCALMENTE |
| Conflito de nome | Grep repo — só migration 054 define `resolve_coach_context` | COMPROVADO LOCALMENTE |
| Registro em `MIGRATIONS_BILLING_ORDER.md` | **054 não listada** (doc termina em 053) | INCOMPATÍVEL (processo) / DEPENDE DE DECISÃO |

**Incompatibilidades de código:** nenhuma detectada na inspeção estática.  
**Incompatibilidade de processo:** 054 fora da ordem oficial documentada → atualizar ordem **antes** do apply (decisão editorial, não SQL).

---

## 4. Dependências estruturais

### 4.1 Matriz de objetos

| Objeto | Origem (migration) | Uso na RPC 054 | Evidência Hosted |
|--------|-------------------|----------------|------------------|
| `auth.uid()` | Supabase Auth | Identidade | NÃO VERIFICADO (sessão) |
| `public.company_licenses` | Legado + **023** (`seat_role`, GRANT SELECT authenticated) | Aluno MT; filtro `user_id`, `status`, `seat_role` | NÃO VERIFICADO — consultas modelo em `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`, `FASE_024_9_HOSTED_READ_ONLY.sql` |
| `public.company_memberships` | **022/040** (roles CHECK) | `staff_company`; roles `owner/admin/instructor/personal_trainer` | NÃO VERIFICADO — mesmo |
| `public.student_academy_links` | **012b**, **013** RLS, **015** REVOKE SELECT cliente | Legado aluno; `student_user_id = uid` | NÃO VERIFICADO — **015** implica leitura só via DEFINER/RPC (compatível com 054) |
| `public.academy_subscriptions` | **012b**, **013/014** RLS | Validação `status = 'active'` legado | NÃO VERIFICADO |
| `public.companies` | Legado / 022+ | **Não consultada** diretamente | N/A para 054 |
| `public.users` | Várias | **Não consultada** (só FKs indiretas) | N/A |

### 4.2 Colunas críticas (054)

| Tabela | Colunas usadas | Drift Hosted possível |
|--------|----------------|----------------------|
| `company_licenses` | `user_id`, `company_id`, `status`, `seat_role` | **043** permite banco sem `seat_role` — 054 trata `NULL` como aluno L194–195 |
| `company_memberships` | `user_id`, `company_id`, `role`, `status` | Role fora do CHECK 040 → improvável se 040 aplicada |
| `student_academy_links` | `student_user_id`, `status`, `academy_subscription_id` | 012b NOT NULL + FK |
| `academy_subscriptions` | `id`, `status` | Valores não-`active` em produção → `LEGACY_SUBSCRIPTION_INACTIVE` |

### 4.3 Migrations citadas na auditoria

| Migration | Relevância para 054 |
|-----------|---------------------|
| **012b** | Baseline `academy_subscriptions`, `student_academy_links` |
| **013** | RLS legado; índice um active/aluno |
| **014** | Hardening `activation_code`; RPCs legado |
| **015** | REVOKE SELECT em `student_academy_links` para authenticated — **054 lê como DEFINER** (padrão esperado) |
| **023** | `seat_role`, `get_user_company_links`, privilégios `company_licenses` |
| **040** | `company_memberships` + CHECK roles alinhado ao array da 054 |
| **049** | `plan_type` / redeem — **sem dependência direta** da 054 |

---

## 5. Compatibilidade com migrations anteriores

- **054 é aditiva:** `CREATE OR REPLACE FUNCTION` + grants; não altera tabelas.
- **Ordem sugerida:** após **023** (licenças) e **040** (memberships); legado **012b–015** se ambiente B2B academia.
- **Não depende** de 030–052 BYOK (ortogonal); pode aplicar em janela separada da 053.
- **Hotfixes Hosted** (`docs/sql/FASE_JOIN_CODE_HOTFIX_*.sql`) não definem `resolve_coach_context` — sem colisão de nome documentada.

---

## 6. Análise SECURITY DEFINER

| Tema | Análise | Classificação |
|------|---------|---------------|
| Owner esperado | Padrão migrator (`postgres` / supabase_admin) — evidência local R4 | NÃO VERIFICADO no Hosted |
| `BYPASSRLS` do owner | Superuser/owner **ignora RLS** do invocador | COMPROVADO LOCALMENTE (comportamento PG) |
| Mitigação | Todos os SELECT filtram `uid` / `student_user_id = uid` | COMPROVADO LOCALMENTE + SQL R2–R4 |
| Risco cross-tenant | Hint só restringe entre vínculos **já do uid** | COMPROVADO LOCALMENTE (teste 99) |
| `search_path` fixo | Reduz hijack de objetos em `public` | COMPROVADO LOCALMENTE |
| SQL dinâmico | Ausente | COMPROVADO LOCALMENTE |
| Leitura `student_academy_links` | Necessária para DEFINER após **015** REVOKE cliente | COMPROVADO LOCALMENTE (desenho) |

**Segurança comprovada na migration:** filtros + grants.  
**Segurança no Hosted:** owner/grants efetivos — **NÃO VERIFICADO**.

---

## 7. RLS e permissões

| Camada | Efeito na RPC 054 |
|--------|-------------------|
| RLS `authenticated` em `company_licenses` | Invocador pode ter SELECT own (023); **irrelevante** dentro DEFINER |
| RLS / REVOKE em `student_academy_links` (015) | Cliente **não** lê tabela; RPC **sim** como owner |
| RLS `academy_subscriptions` (014) | Cliente sem SELECT amplo; RPC lê `status` por id do link do aluno |
| EXECUTE | Só `authenticated` — alinhado a `supabase.rpc` com JWT |

**Pós-apply:** confirmar ausência de `GRANT EXECUTE` para `anon`/`PUBLIC` (query modelo §10).

---

## 8. Compatibilidade Hosted — cenários (análise, não medidos)

| # | Cenário | Comportamento 054 | Risco / nota |
|---|---------|-------------------|--------------|
| 1 | Todas as tabelas + colunas OK | RPC plena | **NÃO VERIFICADO** |
| 2 | Drift de coluna (ex. sem `seat_role`) | MT ainda funciona com NULL=aluno | DEPENDE DE DECISÃO — validar colunas antes |
| 3 | Migrations parciais | `to_regclass` degrada paths (`LICENSE_TABLE_UNAVAILABLE`, legado off) | Médio — pode mascarar B2B |
| 4 | RLS diferente do harness | DEFINER contorna RLS do caller; não do owner | Baixo se owner inalterado |
| 5 | Owner com privilégios diferentes | Leitura de tabelas pode falhar em runtime | **NÃO VERIFICADO** |
| 6 | Legados com assinatura inativa | `LEGACY_SUBSCRIPTION_INACTIVE` | Desejado (R4) |
| 7 | Usuários multi-vínculo | `AMBIGUOUS_COMPANY` / hints | Desejado |
| 8 | Sem `student_academy_links` | `student_self` → **B2C** se sem licença MT | **DEPENDE DE DECISÃO** — ver §8.1 |
| 9 | Sem `academy_subscriptions` | Legado **negado**; MT inalterado | Fail-closed R4 |
| 10 | Função homônima existente | `CREATE OR REPLACE` substitui | **NÃO VERIFICADO** no Hosted |

### 8.1 Decisão R4 — ausência de `student_academy_links`

Se `v_has_legacy = false` e sem licença MT, **`student_b2c`** (054 L423–435).

| Interpretação | Recomendação |
|---------------|----------------|
| Instalação só MT / sem legado | **Correto** |
| Aluno só B2B legado mas tabela ausente no Hosted | **Subdeclaração** — usuário aparece B2C no Coach; **não é bypass de segurança** |
| Produto exige Coach legado | **Pré-requisito:** 012b–015 aplicadas antes de confiar no legado |

**Não alterar a regra na 054** nesta fase; na implantação, **medir** `to_regclass` das quatro tabelas e decidir se B2C fallback é aceitável para a base real.

---

## 9. Riscos identificados

| ID | Risco | Criticidade | Classificação |
|----|-------|-------------|---------------|
| H1 | Hosted ≠ schema local (tabelas/colunas) | Alta | NÃO VERIFICADO |
| H2 | Apply em prod único sem backup | Alta | Mitigação no checklist |
| H3 | `getAICoachTip` muda semântica pós-054 (D1: 1 licença → `student_company`) | Média | DEPENDE DE DECISÃO produto |
| H4 | Chat legado **sem** 054 — divergência autorização | Alta (arquitetural) | Documentado em A5.6 |
| H5 | Owner/grants não auditados remotamente | Média | NÃO VERIFICADO |
| H6 | Histórico de migrations Hosted desconhecido | Média | NÃO VERIFICADO |
| H7 | Personal aluno (`PERSONAL_CLIENT_LINK_NOT_PROVEN`) | Média | Comportamento esperado |

---

## 10. Checklist A — Pré-requisitos (antes do apply)

Itens **agora** (READ-ONLY / documental) vs **na janela** (exige autorização).

| # | Item | Quando | Status |
|---|------|--------|--------|
| A1 | Autorização explícita + janela de manutenção | Decisão | PENDENTE |
| A2 | Backup / PITR Supabase documentado | Janela | PENDENTE |
| A3 | Incluir **054** em `MIGRATIONS_BILLING_ORDER.md` | Repo (futuro) | PENDENTE |
| A4 | Rodar pacote READ-ONLY: existência `company_licenses`, `company_memberships`, `student_academy_links`, `academy_subscriptions`, colunas `seat_role`, `status` | Janela — SQL Editor | NÃO VERIFICADO |
| A5 | Confirmar `get_user_company_links` (023) se MT usado | Janela | NÃO VERIFICADO |
| A6 | Confirmar ausência de `resolve_coach_context` prévia | `SELECT EXISTS (... proname = 'resolve_coach_context')` | NÃO VERIFICADO |
| A7 | Revisar impacto `getAICoachTip` / usuários multi-academia | Produto | DEPENDE DE DECISÃO |
| A8 | Plano rollback: `DROP FUNCTION IF EXISTS public.resolve_coach_context(TEXT, UUID);` | Documentado | COMPROVADO LOCALMENTE |
| A9 | Não misturar com outras migrations na mesma janela sem runbook | Processo | DEPENDE DE DECISÃO |

**Consultas READ-ONLY sugeridas (modelo — não executadas nesta fase):** blocos H-039-03/04 em `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`; inventário tabelas em `FASE_024_9_HOSTED_READ_ONLY.sql`.

---

## 11. Checklist B — Implantação futura

| # | Passo |
|---|--------|
| B1 | Copiar conteúdo **integral** de `supabase/migrations/054_resolve_coach_context.sql` para SQL Editor |
| B2 | Executar **uma vez**; anotar Success/erro (sem secrets) |
| B3 | Se erro: **parar**; não prosseguir; avaliar rollback A8 |
| B4 | Não usar `supabase db push` sem runbook aprovado (restrição de projeto) |
| B5 | Registrar horário, operador, hash git do arquivo 054 |

---

## 12. Checklist C — Pós-implantação

| # | Verificação | Como |
|---|-------------|------|
| C1 | Função existe | `pg_proc` / Dashboard Database Functions |
| C2 | Assinatura `(text, uuid)` | `\df+` ou `information_schema.routines` |
| C3 | `prosecdef = true` | `pg_proc` |
| C4 | `proconfig` contém `search_path` | `pg_proc.proconfig` |
| C5 | Owner | `pg_get_userbyid(proowner)` |
| C6 | EXECUTE: `authenticated` sim; `anon`/PUBLIC não | `information_schema.routine_privileges` / `has_function_privilege` |
| C7 | Smoke JWT usuário teste: `student_self` → JSON `ok`/`code` esperado | Cliente ou SQL com `set_config('request.jwt.claim.sub',...)` **somente** em sessão de teste autorizada |
| C8 | Smoke multi-vínculo / legado inativo (amostra) | Matriz reduzida do harness |
| C9 | `getAICoachTip` em conta piloto | App manual |
| C10 | BYOK: `invokeAiWithPolicy` + Edges inalterados | Teste consent + uma chamada BYOK |
| C11 | Monitorar erros `COACH_CONTEXT_RPC_UNAVAILABLE` (deve cair a zero) | Logs cliente |

---

## 13. Pendências — decisão humana

1. **Aceitar** fallback `student_b2c` quando legado MT ausente no catálogo (§8.1).  
2. **Janela de apply** no projeto único (com ou sem BYOK/053 na mesma semana).  
3. **Comunicar** mudança de contexto do piloto `getAICoachTip` (D1).  
4. **Atualizar** `MIGRATIONS_BILLING_ORDER.md` com entrada 054.  
5. **Executar** pacote READ-ONLY Hosted antes do apply (A4–A6).  
6. **Não** integrar chat completo até fase posterior (A5.6).

---

## 14. Testes locais (referência, não repetidos destrutivamente)

| Artefato | Resultado documentado | Prova Hosted? |
|----------|----------------------|---------------|
| Harness `resolve_coach_context_054_r2_harness.sql` | **25/25** PASS (R4) | **Não** |
| Jest Gateway/coach/BYOK | **54** PASS (A5.6) | **Não** |
| `npm run build` | PASS | **Não** |

---

## 15. Veredito final

| Classificação | **DEPENDE DE DECISÃO HUMANA** |
|---------------|-------------------------------|
| Migration 054 pronta para **revisão de deploy** | **Sim** (COMPROVADO LOCALMENTE) |
| Autorização para **apply no Hosted** | **Não** concedida nesta fase |
| Próxima etapa recomendada | 1) Rodar checklist **A4–A6** (READ-ONLY) no SQL Editor com autorização; 2) Decisão §8.1 e D1; 3) Apply **054** em janela única (checklist B–C); 4) **Depois**, fase de integração conversacional (não IA-A.5.7 automática). |

---

## Anexo — Arquivos inspecionados

`054_resolve_coach_context.sql`, `012b_academy_tables_baseline.sql`, `013_academy_activation_security.sql`, `014_academy_activation_code_protection.sql`, `015_academy_links_select_privilege_hardening.sql`, `023_join_code_seat_role.sql`, `040_company_memberships_baseline.sql`, `049_redeem_apply_plan_type_safe.sql`, `MIGRATIONS_BILLING_ORDER.md`, `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql`, `docs/sql/FASE_039_HOSTED_READ_ONLY.sql`, `docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql`, `resolveCoachContextService.ts`, `GeminiBYOKProvider.ts`, relatórios A5.5-R4, A5.6.

---

*Nenhuma operação remota realizada. Aguardar revisão humana e autorização expressa para apply.*