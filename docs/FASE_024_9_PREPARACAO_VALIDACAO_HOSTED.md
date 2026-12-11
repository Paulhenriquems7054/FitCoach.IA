# FASE 024.9 — Preparação e validação READ-ONLY do Supabase Hosted

**Projeto:** FitCoach.IA  
**Modo:** preparação **local**; execução SQL **manual** pelo proprietário no SQL Editor  
**Escopo:** compatibilidade Hosted vs. pacote local **024 + 025 + 025b**  
**Não é autorização** para apply, DDL ou deploy.

---

## A. Resumo executivo

Esta fase entrega um **roteiro e um script SQL** exclusivamente de leitura para o proprietário comparar o **schema real** do Supabase Hosted com o repositório, antes de qualquer decisão sobre aplicar `024_deprecate_rpc_013_student_adhesion.sql`, `025_multi_tenant_usage_and_platform_links.sql` e `025b_remediation_multiacademy_security.sql`.

**Documentos base lidos:** `FASE_024_8_3`, `FASE_024_8_4`, `FASE_024_8_5`, `MIGRATIONS_BILLING_ORDER.md`.

**Veredicto desta fase:** **PREPARAÇÃO CONCLUÍDA COM RESSALVAS** — o pacote está pronto para coleta de evidências, com ressalvas sobre tabela `invites` não versionada em `supabase/migrations/` e histórico `schema_migrations` frequentemente ausente no Hosted (relatos anteriores no repo).

---

## B. Arquivos criados (somente 024.9)

| Arquivo | Função |
|---------|--------|
| [`docs/sql/FASE_024_9_HOSTED_READ_ONLY.sql`](sql/FASE_024_9_HOSTED_READ_ONLY.sql) | Consultas READ-ONLY por blocos A–H |
| `docs/FASE_024_9_PREPARACAO_VALIDACAO_HOSTED.md` | Este guia |

**Não foram alterados:** código da aplicação, migrations existentes, nem configurações remotas.

---

## C. Ordem recomendada de execução no SQL Editor

| Ordem | Bloco | IDs | Motivo |
|-------|--------|-----|--------|
| 1 | META | META-01 | Contexto (versão PG, role) |
| 2 | A | A-01 → A-08 | Inventário geral (existência, colunas, RLS) |
| 3 | B | B-01 → B-05 | **`invites`** (bloqueador 025b) |
| 4 | C | C-01 → C-04 | RPC 013 / stub 024 vs. join_code |
| 5 | D | D-01 → D-05 | Pacote 025 (`company_monthly_usage`, consume, limite) |
| 6 | E | E-01 → E-04 | Pacote 025b (`link_staff` 3-arg, locks, voz) |
| 7 | F | F-01 → F-03 | RLS / policies (buscar `gym_id`) |
| 8 | G | G-01 → G-03 | Grants vs. RLS |
| 9 | H | H-01 → H-04 | Histórico migrations (**se existir**) |

**Regras ao executar**

1. Executar **uma consulta por vez** (ou bloco pequeno) e guardar o resultado com o **ID** (`[A-01]`, etc.).
2. Se uma query falhar com `42P01` (relação inexistente), **registrar o erro** — isso é evidência válida.
3. **Não** executar `SELECT *` em `invites`, `users`, `companies` (join codes), nem exportar colunas `code`, `join_code`, `activation_code`, e-mails.
4. **B-01** agrega apenas `COUNT(*)` por `status` (sem códigos).
5. **H-04** só rodar se **H-02** = `true`; caso contrário, marcar histórico como **INCONCLUSIVO**.

---

## D. Relação das consultas SQL (índice)

| ID | Objetivo |
|----|----------|
| META-01 | Contexto da sessão |
| A-01 | Existência das 13 tabelas alvo |
| A-02 | Catálogo de colunas |
| A-03 | Checklist de colunas esperadas pelo repo |
| A-04 | Constraints por tabela |
| A-05 | PK/UNIQUE/FK detalhados |
| A-06 | Índices |
| A-07 | Triggers |
| A-08 | RLS on/off |
| B-01 | `invites`: contagem por status |
| B-02 | Colunas críticas `invites` |
| B-03 | Constraints `invites` |
| B-04 | Policies `invites` |
| B-05 | Grants `invites` |
| C-01 | Assinaturas preview/redeem 013 |
| C-02 | Corpo indica stub 024? |
| C-03 | Grants RPC 013/024 |
| C-04 | Funções join_code / links |
| D-01 | Constraints `company_monthly_usage` |
| D-02 | `academy_consume_usage` (overload + indícios) |
| D-03 | `verificar_limite_antes_uso` |
| D-04 | Helpers licença / platform context |
| D-05 | Grants consumo |
| E-01 | `link_staff_company_membership` (2-arg vs 3-arg) |
| E-02 | Corpo consume: FOR UPDATE + `saldo_voz_extra` |
| E-03 | Grants `link_staff` |
| E-04 | Matriz apply 025b (invites + assinaturas) |
| F-01 | Policies tabelas críticas |
| F-02 | Policies com `gym_id` |
| F-03 | Contagem policies `company_memberships` |
| G-01 | Grants tabelas |
| G-02 | SECURITY DEFINER amostra |
| G-03 | EXECUTE PUBLIC/anon em RPCs sensíveis |
| H-01–04 | Histórico `supabase_migrations` |

---

## E. Matriz de compatibilidade (preencher após execução Hosted)

**Instrução:** coluna **Hosted** = *Pendente* até o proprietário devolver resultados. Coluna **Repositório** = expectativa local (não prova Hosted).

| Objeto | Repositório (expectativa local) | Hosted | Compatibilidade | Evidência |
|--------|----------------------------------|--------|-----------------|-----------|
| `companies` | Tabela base B2B; pós-022: `join_code`, limites `limite_*` | Pendente | Pendente | A-01, A-03 |
| `company_licenses` | Licenças; pós-023: `seat_role`; SELECT authenticated; mutação só RPC | Pendente | Pendente | A-01, F-01, G-01 |
| `company_memberships` | 022: tabela + `unique_company_membership_user`; RLS on | Pendente | Pendente | A-01, A-05, F-03 |
| `invites` | **Doc** + app: `academy_id`, `code`, `status`, `invited_role`, `expires_at`, `created_by_user_id`; **sem** migration numerada | Pendente | Pendente | B-01–B-05 |
| `company_monthly_usage` | 025: UNIQUE `(user_id, company_id, periodo_mes)`; RLS; só RPC muta | Pendente | Pendente | D-01, A-05 |
| `join_code_events` / `join_code_attempts` | 022: auditoria; sem SELECT cliente | Pendente | Pendente | A-01, G-01 |
| `student_academy_links` | Legado 013–015; RLS restrita | Pendente | Pendente | A-01, F-01 |
| `users` | Perfil + billing; trigger protect billing (012+) | Pendente | Pendente | A-02, A-07 |
| `academy_subscriptions` | Legado B2B; RLS 013+ | Pendente | Pendente | A-01 |
| `coupons` / `user_coupon_links` | 020–021 | Pendente | Pendente | A-01 |
| `invite_usages` | `supabase/migration_criar_tabela_invite_usages.sql` (legado); RLS com `gym_id` | Pendente | Pendente | A-01, F-02 |
| RPC 013 preview/redeem | 013 original **ou** 024 stub `deprecated_use_join_code` | Pendente | Pendente | C-01, C-02 |
| Migration 024 (stub) | Corpo com `deprecated_use_join_code` | Pendente | Pendente | C-02 |
| Migration 025 — consume | `(text, int, uuid)`; `p_company_id`; `company_monthly_usage` | Pendente | Pendente | D-02 |
| Migration 025 — verificar | `(uuid, text, int, uuid)` | Pendente | Pendente | D-03 |
| Migration 025 — `link_staff` | **(uuid, text)** sem convite — substituído por 025b | Pendente | Pendente | E-01, E-04 |
| Migration 025b — `link_staff` | **(uuid, text, text)** + tabela `invites` | Pendente | Pendente | E-01, E-04 |
| Migration 025b — consume | `FOR UPDATE` + débito `saldo_voz_extra` | Pendente | Pendente | E-02 |
| RLS `company_licenses` | Policies legadas em `migration_criar_companies_licenses.sql` usam **`gym_id`**; 023 não reescreve policy | Pendente | Pendente | F-01, F-02 |
| Histórico migrations | Arquivos: `024_deprecate_rpc_013_student_adhesion.sql`, `025_multi_tenant_usage_and_platform_links.sql`, `025b_remediation_multiacademy_security.sql` | Pendente | Pendente | H-01–H-04 |

---

## F. Expectativa por migration (referência rápida)

| # | Arquivo local | Objetos principais |
|---|---------------|-------------------|
| 013 | `013_academy_activation_security.sql` | RPC ativação academia, RLS `academy_subscriptions` |
| 016 | `016_usage_consumption_security.sql` | `academy_consume_usage(text,int)`, B2C `consume_b2c_*` |
| 017 | `017_platform_authorization_foundation.sql` | Autorização plataforma |
| 022 / 022b | join_code, `company_memberships`, redeem/preview |
| 023 / 023b | `seat_role`, `get_user_company_links`, master owner |
| 024 | `024_deprecate_rpc_013_student_adhesion.sql` | Stub 013 → join_code |
| 025 | `025_multi_tenant_usage_and_platform_links.sql` | `company_monthly_usage`, consume/limite + `p_company_id`, `link_staff` 2-arg |
| 025b | `025b_remediation_multiacademy_security.sql` | `link_staff` 3-arg + consume com locks/voz |

**Nome real 025b no repositório:** `025b_remediation_multiacademy_security.sql` (ordem **19** em `MIGRATIONS_BILLING_ORDER.md`).

---

## G. Objetos que dependem de confirmação Hosted

1. **Tabela `invites`** — sem CREATE em `supabase/migrations/`; 025b referencia `public.invites`.
2. **Assinatura `link_staff`:** só 3-arg é segura (025b); coexistência com 2-arg indica 025 sem 025b.
3. **`company_monthly_usage`:** inexistência implica 025 não aplicada.
4. **Stub 024 em RPC 013** — `is_likely_024_stub` em C-02.
5. **Policies `company_licenses`** — isolamento multiacademia vs. `gym_id`.
6. **`supabase_migrations.schema_migrations`** — pode não existir; nesse caso usar só A–G.

---

## H. Riscos conhecidos (pré-Hosted)

| ID | Prioridade | Risco |
|----|------------|--------|
| R-024.9-1 | P0 | Hosted sem 024 → RPC 013 ainda adere aluno fora do join_code |
| R-024.9-2 | P0 | Hosted com 025 e **sem** 025b → `link_staff` arbitrary |
| R-024.9-3 | P1 | Apply 025b sem `invites` → falha SQL ou RPC quebrada |
| R-024.9-4 | P1 | RLS `company_licenses` por `gym_id` → staff multi sem listagem cloud |
| R-024.9-5 | P2 | Múltiplas assinaturas `academy_consume_usage` (016 + 025) |
| R-024.9-6 | P2 | Histórico migrations ausente → versão Hosted inconclusiva |

---

## I. Incompatibilidades já identificadas **no repositório** (não no Hosted)

1. **`invites` não versionada** nas migrations 010–025 — divergência doc (`CODIGOS_CONVITE_ACADEMIA.md`) vs. pipeline numerado.
2. **`invite_usages`** e policies com **`gym_id`** em script legado — conflita com multiacademia.
3. **025 e 025b** alteram o mesmo corpo de `academy_consume_usage` — apply deve ser **sequencial** (025 depois 025b).
4. **025b** faz `DROP` da assinatura `link_staff(uuid,text)` — incompatível com app **antes** de 024.8.4 (app exige 3-arg).
5. **`company_memberships`:** migrations 022 habilitam RLS mas **não** definem policy — leitura direta pode ser vazia (por design; dados via RPC).

---

## J. Como devolver resultados ao Cursor (sem PII)

1. Criar pasta ou mensagem com **um arquivo de texto por bloco** (ex.: `resultados-A.txt`).
2. Para cada query, colar:
   - ID (`[E-04]`);
   - status (`OK` / `ERRO 42P01` + mensagem);
   - tabela de resultados **sem** colunas sensíveis.
3. **Não enviar:** linhas de `invites.code`, `companies.join_code`, `activation_code`, e-mails, tokens JWT, service role keys.
4. Para **C-02 / D-02 / E-02**, basta enviar colunas booleanas (`is_likely_024_stub`, `mentions_for_update`, etc.), **não** o corpo completo da função se contiver dados embutidos (improvável).
5. Opcional: classificar cada migration 024/025/025b como na seção **L** (abaixo).

---

## K. Classificação de migrations após resultados (template)

| Migration | Histórico (H) | Objetos (A–E) | Classificação |
|-----------|---------------|---------------|---------------|
| 024 | | | confirmada / divergente / não registrada / inconclusiva |
| 025 | | | confirmada / divergente / não registrada / inconclusiva |
| 025b | | | confirmada / divergente / não registrada / inconclusiva |

**Regra:** histórico **não substitui** inspeção de funções e tabelas.

---

## L. Critérios de “pronto para preparação de staging” (após análise dos resultados)

Somente **após** receber os outputs, a próxima análise poderá indicar:

- se falta **baseline** `invites` antes de 025b;
- se é seguro aplicar **024 → 025 → 025b** em staging;
- se RLS precisa de migration adicional **antes** do pacote.

**Esta fase não autoriza apply.**

---

## M. Confirmação operacional (024.9)

- Nenhuma conexão ao Hosted pelo Cursor.
- Nenhum SQL remoto executado pelo agente.
- Nenhuma migration aplicada.
- Nenhum commit, push ou deploy.
- Nenhum secret solicitado ou registrado.

---

## N. Veredicto — FASE 024.9

**PREPARAÇÃO CONCLUÍDA COM RESSALVAS**

O kit de validação está completo; a **compatibilidade real Hosted permanece indeterminada** até o proprietário executar o script e devolver os resultados.

**O sistema não está pronto para produção.**