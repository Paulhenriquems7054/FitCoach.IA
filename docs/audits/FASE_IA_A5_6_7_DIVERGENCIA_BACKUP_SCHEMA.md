# IA-A.5.6.7 — Divergência do backup local e cobertura do schema

**Data auditoria:** 2026-12-15  
**Escopo:** READ-ONLY — inspeção local do arquivo SQL e confronto com evidência documentada **IA-A.5.6.2** (Hosted, histórico).  
**Arquivo analisado:** `D:\Backup banco de dados do fitcoach\backup_supabase.sql`  
**Projeto Supabase (ref.):** `dbugchiwqwnrnnnsszel`  
**SHA-256 (5.6.6):** `E2254C6C0599D1060314D380B8C9DCDF7B715117697F8694C5058860588F0FC8` — **972 048 bytes**

**Confirmação de restrições:** Nenhum acesso ao Supabase Hosted, nenhum SQL remoto, nenhum novo backup, nenhuma restauração, nenhuma alteração do arquivo de backup, migrations, código, deploy, commit ou push. Nenhuma linha de dados (`COPY`) foi reproduzida neste relatório (PII omitida).

---

## 1. Evidências encontradas no backup

### 1.1 Metadados do dump

| Atributo | Valor |
|----------|--------|
| Formato | Plain SQL (`pg_dump -Fp`) |
| Banco de origem | PostgreSQL **17.12** |
| Ferramenta | `pg_dump` **18.4** |
| Início / fim | `Started on 2026-12-14 13:13:16` → `Completed on 2026-12-14 13:14:29` |
| Integridade superficial | Marcador `PostgreSQL database dump complete`; arquivo não vazio |
| Proteção PG 17+ | Diretivas `\restrict` / `\unrestrict` presentes (conteúdo omitido) |

### 1.2 Schemas explícitos (`CREATE SCHEMA`)

| Schema |
|--------|
| `auth` |
| `extensions` |
| `graphql` |
| `graphql_public` |
| `pgbouncer` |
| `realtime` |
| `storage` |
| `vault` |

**Nota:** `public` não aparece com `CREATE SCHEMA` separado (comportamento usual; objetos `public.*` estão presentes em massa no dump).

**Não observado no dump:** schema dedicado a migrações (`supabase_migrations` / histórico CLI) como objeto nomeado nas buscas por `CREATE SCHEMA`.

### 1.3 Contagens estruturais (amostragem por padrões `pg_dump`)

| Categoria | Contagem / achado |
|-----------|-------------------|
| `CREATE TABLE public.*` | **50** tabelas |
| `CREATE FUNCTION public.*` | **78** funções |
| `CREATE INDEX` | **209** |
| `CREATE TRIGGER` | **45** |
| `CREATE POLICY` | **56** |
| `ALTER TABLE … ENABLE ROW LEVEL SECURITY` (public) | **32** |
| Blocos `COPY` (todos os schemas) | **92** (inclui `auth.users`, `public.users`, billing, academia, etc.) |
| `CREATE EXTENSION` | **5** (`pg_cron`, `pg_stat_statements`, `pgcrypto`, `supabase_vault`, `uuid-ossp`) |
| `OWNER TO` no arquivo | **0** ocorrências |
| `GRANT` / `REVOKE` em nível de objeto (linhas dedicadas fora de corpos de função) | **5** linhas (funções `net.http_*` em bloco de extensão) |

**Leitura:** o arquivo tem aparência de **dump completo** (DDL + `DROP`/`CREATE` + carga `COPY`), típico de backup de projeto Supabase, possivelmente com opções que **omitem owners/ACLs globais** (comum em exportação operacional). Isso **não** foi validado contra a linha de comando exata do operador.

### 1.4 Lista nominal `CREATE TABLE public.*` (inventário)

`academies`, `academy_subscriptions`, `ai_events`, `ai_monthly_usage`, `ai_usage`, `ai_usage_logs`, `app_plans`, `app_settings`, `audit_logs`, `b2b_codes`, `cakto_webhooks`, `chat_messages`, `companies`, `company_licenses`, `company_memberships`, `completed_workouts`, `coupons`, `email_queue`, `email_templates`, `gyms`, `invite_usages`, `invites`, `invoices`, `join_code_attempts`, `join_code_events`, `master_claim_attempts`, `meal_analyses`, `meal_plans`, `payments`, `plans`, `platform_admin_roles`, `preconfigured_workouts`, `recargas`, `recharges`, `recipes`, `renewal_job_lock`, `spending_analysis`, `spending_logs`, `stripe_webhook_events`, `student_academy_links`, `students`, `subscription_plans`, `subscriptions`, `usage_alerts`, `usage_tracking`, `user_coupon_links`, `user_subscriptions`, `users`, `weight_history`, `wellness_plans`.

**Ausentes no inventário acima (pacote BYOK migrations 030–052):** `user_ai_credentials`, `ai_proxy_rate_buckets`, `ai_proxy_inflight`, `student_ai_individual_consent`, `student_ai_individual_consent_events`.

---

## 2. Investigação BYOK — `get_ai_credential_status`

### 2.1 Busca direta

| Padrão | Ocorrências no backup |
|--------|----------------------|
| `get_ai_credential_status` | **0** |
| `user_ai_credentials` | **0** |
| `ai_proxy_rate` / `ai_proxy_inflight` | **0** |
| `student_ai_individual` | **0** |
| `ai_credential` / `BYOK` / `byok` / `user_ai` (case-insensitive) | **0** |

**Fato:** a função **não está definida** no arquivo e **não há referência indireta** textual a objetos BYOK nas buscas realizadas.

### 2.2 Outros objetos BYOK (lista **R0-B** — `FASE_IA_A6_EVIDENCIA_APPLY.md`)

Todos os **14/14** itens com `existe_no_catalogo: true` na validação pós-apply A6 estão **ausentes** do backup (tabelas e funções do pacote 030–052).

### 2.3 Indícios de exclusão seletiva de schema/objeto

**Não evidenciado:** o dump contém dezenas de schemas Supabase, centenas de índices, RLS/policies, triggers de billing (`protect_users_billing_columns`, comentário referindo onda **053**), RPCs de academia (`preview_academy_activation_code`, `redeem_academy_activation_code`, `get_student_academy_access`), etc.

**Hipótese compatível com os fatos (não provada só pelo SQL):** snapshot do banco **antes** do apply BYOK documentado em IA-A.6 no **mesmo dia civil** 2026-12-14, ou backup distinto do estado pós-apply consultado em 5.6.2.

| Evidência | Tipo |
|-----------|------|
| Dump termina 2026-12-14 13:14:29 | **Fato** |
| IA-A.6: linha “Backup Hosted | Concluído (operador)” **antes** dos SQL 030–052 | **Fato (documento A6)** |
| Horário do apply BYOK no mesmo dia | **Não documentado** nesta cadeia |
| 5.6.2 (execução manual): `get_ai_credential_status` = **true** no catálogo Hosted | **Fato histórico (relatório 5.6.2)** |
| Este arquivo é o backup **pré** ou **pós** BYOK | **Hipótese** — requer confirmação do operador |

---

## 3. Matriz de comparação — Hosted 5.6.2 × backup local

Legenda **Resultado:** **P** = presente no backup | **A** = ausente no backup | **NV** = não verificável no backup / não colhido em 5.6.2 | **H** = presença histórica apenas no Hosted (5.6.2)

### 3.1 RPC 054 e dependências

| Objeto | Evidência Hosted 5.6.2 | Backup local | Resultado |
|--------|------------------------|--------------|-----------|
| `public.company_licenses` | Colunas OK (`user_id`, `company_id`, `status`, `seat_role`) | `CREATE TABLE` + `COPY` | **P** |
| `public.company_memberships` | Colunas OK (+ `consumes_seat`) | `CREATE TABLE` + `COPY` | **P** |
| `public.student_academy_links` | Colunas OK; `status` nullable (drift 012b) | `CREATE TABLE` + `COPY` | **P** |
| `public.academy_subscriptions` | Schema alinhado 012b | `CREATE TABLE` + `COPY` | **P** |
| `public.companies` | Existe; FK memberships | `CREATE TABLE` + `COPY` | **P** |
| `public.resolve_coach_context` | Ausente pré-deploy (`function_exists: false`) | 0 ocorrências | **P** (consistente com pré-054) |
| `SECURITY DEFINER` / `search_path` / grants EXECUTE da 054 | NV pré-deploy | NV (função inexistente) | **NV** |
| Índice `idx_student_academy_one_active` | Presente no Hosted | `CREATE UNIQUE INDEX` presente | **P** |
| RLS `student_academy_links` — sem SELECT amplo em `authenticated` | Grants: sem SELECT para `authenticated`/`anon` (consulta 5.6.2) | Política `student_academy_links_select_own` **FOR SELECT TO authenticated** | **Divergência estrutural** (policy no backup; comparação com grants Hosted — ver §4) |
| `public.get_user_company_links` | `function_exists: true` | `CREATE FUNCTION` | **P** |
| `public.get_student_academy_access` | `function_exists: true` | `CREATE FUNCTION` | **P** |
| `public.redeem_academy_activation_code` | âncora legado (matriz 5.6.2) | `CREATE FUNCTION` | **P** |

### 3.2 BYOK (piloto / `GeminiBYOKProvider`)

| Objeto | Evidência Hosted 5.6.2 / A6 | Backup local | Resultado |
|--------|-----------------------------|--------------|-----------|
| `public.get_ai_credential_status` | **H** — true em 09-E (5.6.2); pós-apply A6 | **A** | **H vs A** |
| `user_ai_credentials` | **H** — R0-B A6 | **A** | **H vs A** |
| `ai_proxy_rate_buckets` | **H** — R0-B | **A** | **H vs A** |
| `ai_proxy_inflight` | **H** — R0-B | **A** | **H vs A** |
| `student_ai_individual_consent` | **H** — R0-B | **A** | **H vs A** |
| `student_ai_individual_consent_events` | **H** — R0-B | **A** | **H vs A** |
| `assert_student_ai_individual_access` | **H** — R0-B | **A** | **H vs A** |
| `get_student_ai_individual_consent_status` | **H** — R0-B | **A** | **H vs A** |
| `set_student_ai_individual_consent` | **H** — R0-B | **A** | **H vs A** |
| `ai_proxy_rate_limit_consume` / `release` / `_ai_proxy_rate_limit_for_operation` | **H** — R0-B | **A** | **H vs A** |
| Demais funções gate consent (030–052) | **H** — pacote A6 | **A** | **H vs A** |
| Secret `AI_CREDENTIALS_ENCRYPTION_KEY` | Configurado no painel (A6) | Não faz parte de `pg_dump` | **NV** (esperado) |
| Edge Functions `ai-byok-credential`, `ai-proxy` | Deploy A6 | Fora do dump SQL | **NV** (esperado) |

### 3.3 Billing / consumo (contexto recuperação; fora do escopo estrito 5.6.2)

| Objeto | Evidência documentada | Backup local | Resultado |
|--------|----------------------|--------------|-----------|
| `consume_b2c_text_message` / `consume_b2c_voice_seconds` (016) | A35/A5.2: frequentemente **ausentes** no Hosted histórico | **A** | Alinhado ao backup; **drift repo × Hosted** pré-existente |
| `academy_consume_usage` | Idem auditorias billing | **A** | **A** |
| `protect_users_billing_columns` + trigger em `users` | Esperado pós-053 | `CREATE FUNCTION` + `CREATE TRIGGER` | **P** |
| `apply_paid_recharge` / `apply_paid_recharge_service` | Webhook/billing | `CREATE FUNCTION` | **P** |

---

## 4. Cobertura para recuperação (avaliação estática)

| Dimensão | Contemplado no arquivo? | Comentário |
|----------|-------------------------|------------|
| Schema `public` (DDL) | **Sim** | 50 tabelas, 78 funções |
| Dados de aplicação | **Sim** | 92 blocos `COPY` (conteúdo **não** auditado linha a linha) |
| Auth (`auth.*`) | **Sim** | Inclui estrutura e `COPY auth.users` (credenciais/hash — **não reproduzido**) |
| Storage / realtime / extensions | **Sim** | Schemas Supabase presentes |
| Funções SECURITY DEFINER / RPCs legadas academia MT | **Em grande parte sim** | Inclui âncoras da 054 |
| RLS e policies | **Parcialmente evidenciado** | 56 policies; pode diferir do Hosted atual (ex.: `student_academy_links_select_own`) |
| Grants/REVOKE em tabelas e RPCs | **Fraco no arquivo** | Quase ausência de ACL explícita; restauração Supabase pode exigir regrants/padrões da plataforma |
| Objetos BYOK Postgres | **Não** | Pacote inteiro ausente |
| RPC `resolve_coach_context` (054) | **Não** | Esperado pré-deploy |
| Dependências Edge/painel (secrets, functions) | **Não** | Normal fora do SQL |

**Declaração obrigatória:** este relatório **não** comprova restaurabilidade. Qualquer recuperação exige teste em ambiente isolado, validação de versão PG **17**, reconciliação de ACLs, secrets e Edge Functions, e reexecução das consultas 5.6.2 pós-restore.

---

## 5. Possíveis causas (fatos × hipóteses)

### Fatos

1. O backup **não contém** `get_ai_credential_status` nem qualquer objeto BYOK da lista R0-B.
2. O backup **contém** as cinco tabelas e as funções âncora de academia/MT usadas pela migration **054** (exceto a própria `resolve_coach_context`).
3. Metadados do dump: **2026-12-14 ~13:14**, PG **17.12**.
4. Evidência 5.6.2 no Hosted: `get_ai_credential_status` **presente** no catálogo (data relatório **2026-12-15**).
5. IA-A.6 documenta apply BYOK no calendário **2025-12-14** no cabeçalho do arquivo A6 (**possível typo de ano** vs 2026 no dump) e explicita backup operacional **antes** dos SQL 030–052.

### Hipóteses (não confirmadas apenas pelo arquivo)

1. **Ordem temporal:** backup capturado **antes** do apply 030–052 no mesmo dia; estado pós-BYOK só existe no Hosted consultado em 5.6.2.
2. **Dois artefatos distintos:** pasta `D:\Backup…` guarda o backup **pré-BYOK**; não o dump pós-apply que o operador pode ter gerado depois (A6 não amarra caminho nem hash desse segundo arquivo).
3. **Dump sem ACL (`--no-acl`) / sem owner:** explica poucos `GRANT` no texto, mas **não** explicaria ausência de `CREATE TABLE user_ai_credentials`.

**Não suportado pelos fatos:** exclusão cirúrgica só de objetos BYOK mantendo o resto do `public` intacto — ausência total de strings `byok`/`user_ai` sugere **estado de banco sem migration 030+**, não filtro de dump.

---

## 6. Riscos para recuperação

| Risco | Severidade | Notas |
|-------|------------|-------|
| Restaurar este arquivo e assumir BYOK funcional | **Alta** | Postgres BYOK inexistente no snapshot |
| Rollback / PITR usando só este backup antes de apply 054 | **Média–Alta** | Perda do pacote BYOK se Hosted já tinha A6 aplicado |
| Drift RLS `student_academy_links` vs 5.6.2 | **Média** | Policy `select_own` no backup pode não refletir endurecimento 015 no Hosted |
| ACLs omitidas no dump | **Média** | Comportamento anômalo em roles `authenticated`/`service_role` após restore |
| Dados sensíveis no `COPY` | **Operacional** | Arquivo contém auth e perfis — tratar como secreto |
| `consume_b2c_*` ausentes | **Média** (billing) | Coerente com drift histórico documentado; não específico desta investigação |

---

## 7. Recomendação para obtenção de novo backup

1. **Gerar novo dump plain SQL** do projeto `dbugchiwqwnrnnnsszel` **após** qualquer apply planejado (054 e/ou reconfirmação BYOK), com registro de: comando `pg_dump` (flags), horário UTC, hash SHA-256, e versão `server_version`.
2. **Checklist pós-dump offline** (sem Hosted na auditoria): buscar no arquivo os 14 nomes R0-B + `get_ai_credential_status` + `resolve_coach_context` (esperado ausente até apply 054).
3. **Armazenar** fora do repositório git; manter apenas hash/tamanho em auditorias.
4. **Reexecutar** bloco 09-E de `FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql` no Hosted antes de decisão P7 e comparar com hash do novo arquivo.
5. Documentar se o backup é **full cluster**, **schema-only**, ou **data-only**; incluir secrets e Edge no runbook, não no SQL.

---

## 8. Veredito

**COBERTURA PARCIAL**

**Justificativa:**

- O arquivo evidencia **cobertura estrutural ampla** de um projeto Supabase (schemas, DDL, dados via `COPY`, RLS, triggers, extensões) em um instante **2026-12-14 13:14**.
- Há **divergência material e evidenciada** em relação ao Hosted descrito em **IA-A.5.6.2** para o **pacote BYOK** (`get_ai_credential_status` e dependentes **ausentes** no backup, **presentes** no catálogo Hosted histórico).
- A divergência é **explicável por hipótese temporal/documental** (backup pré-A6 na mesma data), mas a **ordem exata backup × apply BYOK não está provada** apenas pelo conteúdo do SQL.

**Não aplicável:** **COBERTURA EVIDENCIADA** (falta BYOK vs Hosted 5.6.2); **DIVERGÊNCIA NÃO EXPLICADA** (há linha documental A6 + ausência total de objetos 030+ no dump).

---

## 9. Referências cruzadas

- `docs/audits/FASE_IA_A5_6_6_VALIDACAO_BACKUP_LOCAL.md`
- `docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md` (§4 matriz Hosted)
- `docs/audits/FASE_IA_A6_EVIDENCIA_APPLY.md` (R0-B, ordem backup → apply)
- `docs/audits/FASE_IA_A5_6_3_RUNBOOK_APLICACAO_RPC_054.md` (P2/P9)
- `supabase/migrations/054_resolve_coach_context.sql` (não aplicada no Hosted conforme 5.6.2)

---

**P7 (autorização de apply da 054):** permanece **PENDENTE** — esta fase não altera decisão humana.

**Aguardando revisão humana.**