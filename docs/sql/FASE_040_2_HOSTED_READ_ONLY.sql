# FitCoach.IA — FASE 040.2 — Fechamento de pendências Hosted (READ-ONLY)

**PostgreSQL 17+ / Supabase SQL Editor**

**PROIBIDO:** INSERT, UPDATE, DELETE, TRUNCATE, DDL, GRANT, REVOKE, CALL RPCs de negócio, `set_config` ou qualquer comando mutável.

Não consultar valores de `app_settings`, tokens ou PII desnecessária.

Referência: `docs/audits/FASE_040_1_RECONCILIACAO_EVIDENCIAS.md`

**Instruções de execução:**
- Executar um bloco por vez.
- Respeitar as pré-condições indicadas em cada bloco.
- Registrar erros `42P01` e `permission denied` como evidência.
- Não executar blocos cuja tabela ou coluna necessária não tenha sido confirmada.
- Não compartilhar corpos de funções ou informações sensíveis em canais abertos.

---

## META-040.2 — Contexto da sessão

**Objetivo:** identificar papel executor e versão do PostgreSQL.

```sql
-- [META-040.2]
SELECT current_database() AS database_name,
       current_user AS session_role,
       version() AS server_version;
```

---

## EV-28 — public.platform_admin_roles

### EV-28-A — Existência e schema

```sql
SELECT n.nspname AS table_schema,
       c.relname AS table_name,
       to_regclass('public.platform_admin_roles') IS NOT NULL AS table_exists
FROM pg_namespace n
LEFT JOIN pg_class c
  ON c.relnamespace = n.oid
 AND c.relname = 'platform_admin_roles'
WHERE n.nspname = 'public';
```

### EV-28-B — Colunas e tipos

```sql
SELECT column_name,
       data_type,
       udt_name,
       is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'platform_admin_roles'
ORDER BY ordinal_position;
```

### EV-28-C — RLS e FORCE RLS

```sql
SELECT c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'platform_admin_roles';
```

### EV-28-D — Policies

```sql
SELECT policyname,
       cmd,
       roles::text AS policy_roles,
       qual::text AS using_expression,
       with_check::text AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'platform_admin_roles'
ORDER BY policyname;
```

### EV-28-E — Constraints e índices

```sql
SELECT con.conname AS constraint_name,
       con.contype AS constraint_type,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'platform_admin_roles'
ORDER BY con.conname;

SELECT indexname,
       indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'platform_admin_roles'
ORDER BY indexname;
```

### EV-28-F — Grants via information_schema

```sql
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'platform_admin_roles'
ORDER BY grantee, privilege_type;
```

### EV-28-G — Triggers

```sql
SELECT tg.tgname AS trigger_name,
       pg_get_triggerdef(tg.oid, true) AS trigger_definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'platform_admin_roles'
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;
```

### EV-28-H — Contagem agregada

**PRÉ-CONDIÇÃO OBRIGATÓRIA:** executar somente depois de EV-28-B confirmar que a tabela existe e possui as colunas `status` e `role`.

Se a tabela não existir (`42P01`) ou se qualquer uma das colunas não existir, não executar este bloco. Registrar a ausência como evidência.

```sql
SELECT status,
       role,
       COUNT(*)::int AS row_count
FROM public.platform_admin_roles
GROUP BY status, role
ORDER BY status, role;
```

Interpretação: quantidade agregada de registros por status e papel, sem exposição de UUIDs ou dados individuais.

### EV-28-I — Funções de plataforma / Super Admin

```sql
SELECT p.oid::regprocedure::text AS signature,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       pg_get_userbyid(p.proowner) AS owner_name,
       p.proacl::text AS acl_raw,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'get_platform_authorization_context',
    'current_user_has_platform_role',
    'grant_platform_role_service',
    'revoke_platform_role_service',
    'update_own_profile'
  )
ORDER BY p.proname, p.oid;
```

### EV-28-J — ACL efetiva da tabela, incluindo PUBLIC

```sql
SELECT c.relname AS table_name,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       pg_get_userbyid(acl.grantor) AS grantor,
       acl.privilege_type,
       acl.is_grantable
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN LATERAL aclexplode(
  COALESCE(c.relacl, acldefault('r', c.relowner))
) AS acl
WHERE n.nspname = 'public'
  AND c.relname = 'platform_admin_roles'
ORDER BY grantee, acl.privilege_type;
```

Observação: esta consulta apresenta a ACL efetiva, incluindo privilégios padrão do proprietário quando não há ACL explícita armazenada. Não substitui a análise de RLS.

---

## EV-04 — public.academies

**Objetivo:** confirmar existência, RLS, policies, grants e dependências.

### EV-04-A — Existência

```sql
SELECT to_regclass('public.academies') IS NOT NULL AS table_exists;
```

### EV-04-B — Colunas

```sql
SELECT column_name,
       data_type,
       is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'academies'
ORDER BY ordinal_position;
```

### EV-04-C — RLS e FORCE RLS

```sql
SELECT c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'academies';
```

### EV-04-D — Policies

```sql
SELECT policyname,
       cmd,
       roles::text AS policy_roles,
       qual::text AS using_expression,
       with_check::text AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'academies'
ORDER BY policyname, cmd;
```

### EV-04-E — Grants via information_schema

```sql
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'academies'
  AND grantee IN (
    'PUBLIC',
    'anon',
    'authenticated',
    'service_role',
    'postgres'
  )
ORDER BY grantee, privilege_type;
```

### EV-04-F — Triggers

```sql
SELECT tg.tgname,
       pg_get_triggerdef(tg.oid, true) AS trigger_definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'academies'
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;
```

### EV-04-G — Funções que mencionam academies

```sql
SELECT p.proname,
       p.oid::regprocedure::text AS signature,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prokind = 'f'
  AND pg_get_functiondef(p.oid) ILIKE '%public.academies%'
ORDER BY p.proname, p.oid;
```

**Limitação:** a busca identifica referências textuais à expressão literal `public.academies`. Pode deixar de encontrar referências sem qualificação de schema, referências construídas dinamicamente, SQL dinâmico, nomes indiretos ou dependências não expressas literalmente no corpo da função.

Portanto, resultado vazio não prova ausência de dependências de `academies`.

### EV-04-H — ACL efetiva da tabela, incluindo PUBLIC

**Pré-condição:** executar somente se EV-04-A confirmar a existência da tabela.

```sql
SELECT c.relname AS table_name,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       pg_get_userbyid(acl.grantor) AS grantor,
       acl.privilege_type,
       acl.is_grantable
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN LATERAL aclexplode(
  COALESCE(c.relacl, acldefault('r', c.relowner))
) AS acl
WHERE n.nspname = 'public'
  AND c.relname = 'academies'
ORDER BY grantee, acl.privilege_type;
```

Observação: apresenta a ACL efetiva, incluindo privilégios padrão do proprietário quando não há ACL explícita armazenada. A ACL não substitui a avaliação das policies RLS.

---

## EV-23 / EV-24 — protect_users_billing_columns e triggers em users

### G-TRG-040-A — Catálogo da função

```sql
SELECT p.oid::regprocedure::text AS regprocedure_sig,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       pg_get_userbyid(p.proowner) AS owner_name,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';
```

### G-TRG-040-B — Corpo integral

**Atenção:** resultado potencialmente sensível. Preservar em arquivo privado de auditoria; não publicar integralmente em canais abertos.

```sql
SELECT pg_get_functiondef(p.oid) AS function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';
```

### G-TRG-040-C — Indicadores textuais

```sql
SELECT (pg_get_functiondef(p.oid) ILIKE '%redeem_join%') AS mentions_redeem_join,
       (pg_get_functiondef(p.oid) ILIKE '%username%') AS mentions_username,
       (pg_get_functiondef(p.oid) ILIKE '%academias_id%') AS mentions_academias_id,
       (pg_get_functiondef(p.oid) ~* 'billing_changed[\s\S]*academias_id') AS academias_id_inside_billing_changed,
       (pg_get_functiondef(p.oid) ILIKE '%app.trusted_billing_mutation%') AS mentions_trusted_billing_guc,
       (pg_get_functiondef(p.oid) ILIKE '%app.billing_trusted_uid%') AS mentions_billing_trusted_uid,
       (pg_get_functiondef(p.oid) ILIKE '%trusted_uid%') AS mentions_trusted_uid_literal
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'protect_users_billing_columns';
```

### G-TRG-040-D — Triggers em public.users

```sql
SELECT tg.tgname AS trigger_name,
       pg_get_triggerdef(tg.oid, true) AS trigger_definition
FROM pg_trigger tg
JOIN pg_class c ON c.oid = tg.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'users'
  AND NOT tg.tgisinternal
ORDER BY tg.tgname;
```

### G-TRG-040-E — Dependências trigger → protect_users_billing_columns

```sql
SELECT n_tbl.nspname AS table_schema,
       c1.relname AS dependent_table,
       t.tgname AS trigger_name
FROM pg_depend d
JOIN pg_proc p
  ON p.oid = d.refobjid
 AND d.refclassid = 'pg_proc'::regclass
JOIN pg_trigger t
  ON t.oid = d.objid
 AND d.classid = 'pg_trigger'::regclass
JOIN pg_class c1 ON c1.oid = t.tgrelid
JOIN pg_namespace n_tbl ON n_tbl.oid = c1.relnamespace
WHERE p.proname = 'protect_users_billing_columns'
ORDER BY dependent_table, trigger_name;
```

### G-UC-040 — Funções que referenciam GUCs de billing

```sql
SELECT p.proname,
       p.oid::regprocedure::text AS signature,
       p.prosecdef AS security_definer,
       (pg_get_functiondef(p.oid) ILIKE '%set_config(''app.trusted_billing_mutation''%') AS sets_trusted_billing_guc,
       (pg_get_functiondef(p.oid) ILIKE '%set_config(''app.billing_trusted_uid''%') AS sets_trusted_uid_guc,
       (pg_get_functiondef(p.oid) ILIKE '%current_setting(''app.trusted_billing_mutation''%') AS reads_trusted_billing_guc
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prokind = 'f'
  AND (
    pg_get_functiondef(p.oid) ILIKE '%app.trusted_billing_mutation%'
    OR pg_get_functiondef(p.oid) ILIKE '%app.billing_trusted_uid%'
  )
ORDER BY p.proname, p.oid;
```

**Limitações de G-UC-040:**
- É uma varredura textual dos corpos das funções visíveis no catálogo.
- Não prova que uma função possa ser invocada por um cliente.
- Não prova que o cliente consiga alterar um GUC de forma explorável.
- Pode não identificar SQL dinâmico, valores construídos por concatenação ou mecanismos indiretos.
- Resultado positivo exige inspeção do corpo e do fluxo de autorização.
- Resultado vazio não prova ausência absoluta de mecanismos de alteração ou leitura dos GUCs.

---

## CRON-02 — pg_cron e jobs

**Objetivo:** identificar jobs relevantes sem expor comandos, tokens, URLs, credenciais ou mensagens potencialmente sensíveis.

### CRON-02-01 — Extensão pg_cron

```sql
SELECT extname,
       extversion
FROM pg_extension
WHERE extname = 'pg_cron';
```

### CRON-02-02 — Schema cron acessível?

```sql
SELECT EXISTS (
  SELECT 1
  FROM information_schema.schemata
  WHERE schema_name = 'cron'
) AS schema_cron_exists;
```

### CRON-02-03 — Metadados e indicadores dos jobs

**Pré-condição:** executar somente se CRON-02-01 confirmar a extensão ou CRON-02-02 confirmar a existência do schema. Se ocorrer `relation cron.job does not exist`, registrar e interromper a coleta de CRON.

Esta consulta não retorna o conteúdo original de `command`.

```sql
SELECT jobid,
       jobname,
       schedule,
       active,
       database,
       username,
       (command ILIKE '%revoke_expired_subscriptions%') AS mentions_revoke_expired,
       (command ILIKE '%reset_daily_counters%') AS mentions_reset_daily,
       (command ILIKE '%reset_uso_mensal_alunos%') AS mentions_reset_mensal,
       (command ILIKE '%check-subscription-renewals%') AS mentions_renewal_edge
FROM cron.job
ORDER BY jobid;
```

### CRON-02-04 — Histórico recente sem mensagens de retorno

**Pré-condição:** executar somente se CRON-02-03 confirmar que `cron.job` existe e se `cron.job_run_details` estiver acessível.

Esta consulta não retorna `command` nem `return_message`.

```sql
SELECT d.jobid,
       j.jobname,
       d.status,
       d.start_time,
       d.end_time,
       (j.command ILIKE '%revoke_expired_subscriptions%') AS mentions_revoke_expired,
       (j.command ILIKE '%reset_daily_counters%') AS mentions_reset_daily,
       (j.command ILIKE '%reset_uso_mensal_alunos%') AS mentions_reset_mensal,
       (j.command ILIKE '%check-subscription-renewals%') AS mentions_renewal_edge
FROM cron.job_run_details d
JOIN cron.job j ON j.jobid = d.jobid
WHERE j.command ILIKE '%revoke_expired_subscriptions%'
   OR j.command ILIKE '%reset_daily_counters%'
   OR j.command ILIKE '%reset_uso_mensal_alunos%'
   OR j.command ILIKE '%check-subscription-renewals%'
ORDER BY d.start_time DESC
LIMIT 20;
```

Observação: os indicadores identificam correspondências textuais nos comandos dos jobs, mas não comprovam o comportamento integral do job nem a segurança do endpoint ou função executada.

---

## RPC-PEND — Overloads, SECURITY DEFINER e ACL

**Objetivo:** inventariar as funções citadas na Fase 040.1.

EXECUTE concedido não significa exploração comprovada. A autorização efetiva depende também do corpo da função, das verificações internas, do contexto de execução e das políticas aplicáveis.

### RPC-PEND-01 — Inventário por overload

```sql
SELECT p.proname AS function_name,
       p.oid::regprocedure::text AS signature,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_function_result(p.oid) AS result_type,
       p.prosecdef AS security_definer,
       p.proconfig AS proconfig,
       pg_get_userbyid(p.proowner) AS owner_name,
       p.proacl::text AS acl_raw
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'revoke_expired_subscriptions',
    'create_auth_user',
    'insert_user_profile_after_signup',
    'migrate_chat_messages_from_local',
    'migrate_weight_history_from_local',
    'validate_master_code',
    'redeem_master_code',
    'get_active_licenses_count',
    'get_student_academy_access',
    'preview_academy_activation_code',
    'redeem_academy_activation_code',
    'preview_company_join_code',
    'redeem_company_join_code',
    'link_staff_company_membership',
    'academy_consume_usage',
    'verificar_limite_antes_uso'
  )
ORDER BY p.proname, p.oid;
```

### RPC-PEND-02 — has_function_privilege

**Escopo idêntico ao RPC-PEND-01:** as mesmas 16 funções serão verificadas, incluindo todos os overloads encontrados.

```sql
SELECT p.proname,
       p.oid::regprocedure::text AS signature,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'revoke_expired_subscriptions',
    'create_auth_user',
    'insert_user_profile_after_signup',
    'migrate_chat_messages_from_local',
    'migrate_weight_history_from_local',
    'validate_master_code',
    'redeem_master_code',
    'get_active_licenses_count',
    'get_student_academy_access',
    'preview_academy_activation_code',
    'redeem_academy_activation_code',
    'preview_company_join_code',
    'redeem_company_join_code',
    'link_staff_company_membership',
    'academy_consume_usage',
    'verificar_limite_antes_uso'
  )
ORDER BY p.proname, p.oid;
```

### RPC-PEND-03 — Contagem de overloads

```sql
SELECT p.proname,
       COUNT(*)::int AS overload_count,
       string_agg(
         pg_get_function_identity_arguments(p.oid),
         ' | ' ORDER BY p.oid
       ) AS all_identity_args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'insert_user_profile_after_signup',
    'link_staff_company_membership',
    'academy_consume_usage',
    'verificar_limite_antes_uso',
    'redeem_academy_activation_code'
  )
GROUP BY p.proname
ORDER BY p.proname;
```

---

## EV-12 / EV-13 — student_academy_links

### EV-12-A — Índices

```sql
SELECT indexname,
       indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename = 'student_academy_links'
ORDER BY indexname;
```

### EV-12-B — Constraints

```sql
SELECT con.conname,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class rel ON rel.oid = con.conrelid
JOIN pg_namespace nsp ON nsp.oid = rel.relnamespace
WHERE nsp.nspname = 'public'
  AND rel.relname = 'student_academy_links'
ORDER BY con.conname;
```

---

## Reconfirmação — invites / user_subscriptions

### EV-01-R — invites RLS

```sql
SELECT c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS rls_forced,
       (
         SELECT COUNT(*)::int
         FROM pg_policies
         WHERE schemaname = 'public'
           AND tablename = 'invites'
       ) AS policy_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'invites';
```

### EV-11-R — user_subscriptions grants via information_schema

```sql
SELECT grantee,
       privilege_type,
       is_grantable
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND table_name = 'user_subscriptions'
  AND grantee IN (
    'anon',
    'authenticated',
    'service_role'
  )
ORDER BY grantee, privilege_type;
```

### EV-11-S — ACL efetiva de user_subscriptions, incluindo PUBLIC

**Pré-condição:** executar somente se a tabela existir.

```sql
SELECT c.relname AS table_name,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE pg_get_userbyid(acl.grantee)
       END AS grantee,
       pg_get_userbyid(acl.grantor) AS grantor,
       acl.privilege_type,
       acl.is_grantable
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
CROSS JOIN LATERAL aclexplode(
  COALESCE(c.relacl, acldefault('r', c.relowner))
) AS acl
WHERE n.nspname = 'public'
  AND c.relname = 'user_subscriptions'
ORDER BY grantee, acl.privilege_type;
```

Observação: a ACL efetiva inclui privilégios padrão do proprietário quando não há ACL explícita armazenada. Não confundir concessões de privilégios com autorização efetiva de acesso a linhas: a análise de RLS permanece necessária.

---

## H-039-GRID — Índice de cobertura

**Objetivo:** identificar a presença de objetos-chave. Não substitui o arquivamento dos exports H-039-01…12.

### GRID-COVERAGE

```sql
SELECT obj,
       to_regclass('public.' || obj) IS NOT NULL AS exists_in_public
FROM unnest(ARRAY[
  'platform_admin_roles',
  'academies',
  'invites',
  'companies',
  'company_licenses',
  'company_memberships',
  'company_monthly_usage',
  'join_code_events',
  'join_code_attempts',
  'student_academy_links',
  'academy_subscriptions',
  'user_subscriptions',
  'app_settings'
]) AS t(obj)
ORDER BY obj;
```

---

## FIM — Orientações para devolução das evidências

Devolver os resultados por ID ao assistente, sem PII desnecessária.

**Ordem sugerida de execução:**

1. META-040.2
2. EV-28-A até EV-28-J
3. EV-04-A até EV-04-H
4. G-TRG-040-A até G-TRG-040-E
5. G-UC-040
6. CRON-02-01 até CRON-02-04
7. RPC-PEND-01 até RPC-PEND-03
8. EV-12-A e EV-12-B
9. EV-01-R, EV-11-R e EV-11-S
10. GRID-COVERAGE

**Restrições finais:**
- Não executar migrations.
- Não executar RPCs de negócio.
- Não alterar dados ou estrutura do banco.
- Não executar GRANT ou REVOKE.
- Não executar deploy, commit ou push como parte desta fase.
- Registrar blocos não executados e respectivos motivos.
- Registrar erros sem tentar contorná-los por comandos mutáveis.

**Esta fase é exclusivamente de coleta de evidências READ-ONLY do Supabase Hosted.**