-- ============================================================================
-- FITCOACH.IA — IA-A.5.7.5 / revisões 5.7.5.1, 5.7.5.2, 5.7.5.3
-- Pacote SQL READ-ONLY — evidências catálogo PostgreSQL
-- Objeto: public.resolve_coach_context(TEXT, UUID)
-- Migration de referência: supabase/migrations/054_resolve_coach_context.sql
--
-- Projeto esperado: fit-coach-ia
-- Project ref:     dbugchiwqwnrnnnsszel
-- URL esperada:    https://dbugchiwqwnrnnnsszel.supabase.co
-- Finalidade:      coleta MANUAL no SQL Editor (Dashboard) — NÃO é autorização
--                  de apply nem homologação. NÃO invocar a RPC.
--
-- SHA-256 local (referência H5 — arquivo no repositório, revisar na 5.7.5):
--   31fb7e267d04ffddba09e7d8cb35043b79f38ae6c7488a775771d2ecdac8f8e6
--
-- REGRAS:
--   • Executar UM bloco por vez no SQL Editor do projeto acima.
--   • Confirmar na URL do Dashboard o ref dbugchiwqwnrnnnsszel antes de colar.
--   • Somente SELECT / WITH … SELECT — sem DDL, DML, SET, CALL, DO.
--   • Nunca: SELECT resolve_coach_context(...); supabase.rpc(...); set_config JWT.
--   • Erro 42P01: objeto ausente — anotar como evidência.
--   • Erro 42501: permissão negada — marcar item NÃO VERIFICADO.
--   • Salvar resultados (export/cópia) para análise IA-A.5.7.6.
-- ============================================================================


-- ============================================================================
-- SEÇÃO 0 — Identificação da sessão SQL (pré-requisito operacional)
-- Origem: FASE_IA_A5_6_2 CONSULTA 01
-- Objetivo: confirmar que a sessão é PostgreSQL Supabase (não prova project ref).
-- Comprova: versão PG, database name, role do Editor.
-- NÃO comprova: project ref (validar manualmente no Dashboard).
-- Limitação: current_database() ≠ project ref.
-- ============================================================================
SELECT version() AS server_version;

SELECT current_database() AS database_name,
       session_user,
       current_user,
       current_setting('server_version_num', true) AS server_version_num;


-- ============================================================================
-- H1 — Existência e assinatura
-- POST-054-A (runbook FASE_IA_A5_6_3 §5.A) + extensão CONSULTA 06 (5.6.2)
-- Ordem: executar A1, depois A2 (sobrecargas/defaults).
-- Assinatura canônica 054 (única alvo de H2–H5):
--   pg_get_function_identity_arguments = 'p_intent text, p_company_id_hint uuid'
-- Regras:
--   • A2 deve listar TODAS as sobrecargas com o mesmo proname.
--   • Se existir mais de uma linha, registrar divergência antes de H2–H5.
--   • H2, H3, H5-1/H5-2 e H6-MARKERS filtram pela assinatura canônica.
--   • Sobrecarga extra não invalida A1, mas bloqueia homologação até análise.
-- ============================================================================

-- H1 / POST-054-A (parte 1) — existência nominal
-- Esperado pós-054: function_exists = true; pré-apply: false.
-- Comprova: presença de pelo menos uma função com proname resolve_coach_context em public.
-- NÃO comprova: assinatura única, corpo, segurança, ACL.
SELECT EXISTS (
  SELECT 1
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'resolve_coach_context'
) AS function_exists;

-- H1 / POST-054-A (parte 2) — identidade por OID (todas as sobrecargas)
-- Esperado (054): uma linha com identity_args canônico (ver cabeçalho H1);
--   return_type jsonb; language plpgsql; args_with_defaults com DEFAULT da 054.
-- Comprova: todas as assinaturas publicadas no catálogo.
-- NÃO comprova: EXECUTE (H3), igualdade de corpo (H5).
-- Se identity_args ≠ canônico em alguma linha: registrar antes de prosseguir.
SELECT p.oid,
       p.proname,
       pg_catalog.pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_catalog.pg_get_function_arguments(p.oid) AS args_with_defaults,
       pg_catalog.pg_get_function_result(p.oid) AS result_type_sql,
       pg_catalog.format_type(p.prorettype, NULL) AS return_type,
       l.lanname AS language,
       p.pronargs AS nargs,
       p.pronargdefaults AS nargs_with_defaults
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
ORDER BY identity_args;

-- H1 / POST-054-B (implícito) — retorno JSONB
-- Interpretação: validado por return_type = jsonb na consulta A2.
-- Não é necessária consulta adicional (runbook §5.B).


-- ============================================================================
-- H2 — Propriedades de segurança
-- POST-054-C, POST-054-D, POST-054-E (runbook §5.C–E)
-- Ordem: C → D → E. Complemento: comentário de catálogo (obj_description).
-- ============================================================================

-- H2 / POST-054-C — SECURITY DEFINER e volatilidade
-- Esperado (054, assinatura canônica): security_definer = true; volatility_code = s; is_stable = true.
-- Comprova: prosecdef e provolatile no catálogo.
-- NÃO comprova: conteúdo lógico de auth.uid() (H5/H6 texto).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.prosecdef AS security_definer,
       p.provolatile AS volatility_code,
       (p.provolatile = 's') AS is_stable
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
  AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid';

-- H2 / POST-054-D — search_path (proconfig)
-- Esperado (054): proconfig contém search_path=pg_catalog, public
-- Comprova: configuração de search_path fixada na função.
-- NÃO comprova: ausência de hijack em objetos não qualificados sem revisar corpo (H5).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
  AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid';

-- H2 / POST-054-E — owner e postura informativa (rolsuper / rolbypassrls)
-- Esperado típico Supabase: function_owner = postgres; owner_is_superuser pode ser true.
-- Comprova: owner e flags do papel owner (contexto DEFINER + BYPASSRLS).
-- NÃO comprova: filtros tenant no corpo; aceitação operacional exige H3 + testes funcionais futuros.
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_userbyid(p.proowner) AS function_owner,
       owner_role.rolsuper AS owner_is_superuser,
       owner_role.rolbypassrls AS owner_bypassrls
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles owner_role ON owner_role.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
  AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid';

-- H2 — SUPP — COMMENT ON FUNCTION (metadado; não substitui H5)
-- Esperado (054): texto contém IA-A.5.5-R4 e referência auth.uid().
-- Comprova: comentário armazenado no catálogo (coincide com PostgREST summary se publicado).
-- NÃO comprova: SECURITY DEFINER nem corpo.
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       obj_description(p.oid, 'pg_proc') AS function_comment
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
  AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid';


-- ============================================================================
-- H3 — ACL e privilégios EXECUTE
-- POST-054-F0, F1, F2, F3 (runbook §5.F — fonte canônica)
-- Ordem: F0 → F1 → F2 → F3. Opcional: H3-SUPP (5.6.2 CONSULTA 07, por OID).
-- ============================================================================

-- H3 / POST-054-F0 — OID alvo e contagem de assinaturas
-- Esperado: uma linha com identity_args = p_intent text, p_company_id_hint uuid.
-- Comprova: OID usado implicitamente em ACL; detecta sobrecargas homônimas.
-- NÃO comprova: privilégio efetivo de authenticated (F2).
SELECT p.oid,
       n.nspname,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context';

-- H3 / POST-054-F1 — ACL bruta (PUBLIC = grantee OID 0)
-- Se houver várias sobrecargas, F1 pode retornar várias funções (proname); cruzar com F0.
-- Interpretação PUBLIC (runbook R2):
--   • is_public_acl_entry = true ⇒ linha da ACL destinada ao pseudo-papel PUBLIC (grantee OID 0).
--   • privilege_type lista o privilégio da linha; para contrato 054 o relevante é privilege_type = 'EXECUTE'.
--   • Falha de segurança: existe linha com is_public_acl_entry = true E privilege_type = 'EXECUTE'.
--   • Outros privilege_type em PUBLIC (se aparecerem) devem ser anotados, mas não substituem a checagem EXECUTE.
-- Esperado (054): grant EXECUTE a authenticated (via F1/F2); NENHUMA linha PUBLIC+EXECUTE.
-- Comprova: grants DIRETOS na ACL da função (não confundir com privilégio efetivo — usar F2).
-- NÃO comprova: OpenAPI PostgREST; acesso com service_role (≠ authenticated).
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       p.proacl AS acl_raw,
       acl.grantee AS grantee_oid,
       (acl.grantee = 0) AS is_public_acl_entry,
       CASE
         WHEN acl.grantee = 0 THEN 'PUBLIC'
         ELSE grantee_role.rolname
       END AS grantee_name,
       acl.privilege_type,
       acl.is_grantable
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
LEFT JOIN LATERAL aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) acl ON true
LEFT JOIN pg_roles grantee_role ON grantee_role.oid = acl.grantee AND acl.grantee <> 0
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
ORDER BY grantee_name, acl.privilege_type;

-- H3 / POST-054-F2 — EXECUTE efetivo (roles PostgREST relevantes) — revisão 5.7.5.3
-- Resolve assinatura canônica via to_regprocedure (OID da função); papéis via pg_roles (OID do papel).
-- Não invoca a RPC. Diferenciar: F2 = privilégio EFETIVO (OIDs); F1 = grants DIRETOS na ACL.
-- Interpretação can_execute_effective:
--   • NULL + canonical_signature_exists = false → função canônica ausente (não é “sem privilégio”).
--   • NULL + role_exists = false           → papel não existe no catálogo (não é erro SQL).
--   • false + função e papel existem       → privilégio EXECUTE efetivo não concedido.
--   • true                                 → EXECUTE efetivo concedido.
-- Esperado (054): authenticated true; anon false; service_role apenas anotar.
-- NÃO comprova: chamada com JWT real (H7 futuro).
WITH canonical AS (
  SELECT to_regprocedure('public.resolve_coach_context(text, uuid)') AS func_oid
),
expected_roles(rolname) AS (
  VALUES
    ('anon'),
    ('authenticated'),
    ('service_role')
)
SELECT c.func_oid AS canonical_func_oid,
       (c.func_oid IS NOT NULL) AS canonical_signature_exists,
       er.rolname AS check_role,
       (r.oid IS NOT NULL) AS role_exists,
       CASE
         WHEN c.func_oid IS NULL THEN NULL
         WHEN r.oid IS NULL THEN NULL
         ELSE has_function_privilege(r.oid, c.func_oid, 'EXECUTE')
       END AS can_execute_effective
FROM canonical c
CROSS JOIN expected_roles er
LEFT JOIN pg_roles r ON r.rolname = er.rolname
ORDER BY er.rolname;

-- H3 / POST-054-F3 — information_schema (auxiliar; pode omitir ACL)
-- Comprova: visão simplificada de routine_privileges.
-- NÃO substitui F1/F2 (runbook R1).
SELECT grantee,
       privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'resolve_coach_context'
ORDER BY grantee, privilege_type;

-- H3 / SUPP — CONSULTA 07 (5.6.2) — has_function_privilege por OID de papel + função (to_regprocedure)
-- Esperado: alinhar com F2; postgres=true (owner); service_role anotar separado.
SELECT r.rolname AS role_name,
       c.func_oid AS canonical_func_oid,
       (c.func_oid IS NOT NULL) AS canonical_signature_exists,
       CASE
         WHEN c.func_oid IS NULL THEN NULL
         ELSE has_function_privilege(r.oid, c.func_oid, 'EXECUTE')
       END AS can_execute_by_role_oid
FROM pg_roles r
CROSS JOIN (
  SELECT to_regprocedure('public.resolve_coach_context(text, uuid)') AS func_oid
) AS c
WHERE r.rolname IN ('anon', 'authenticated', 'postgres', 'service_role')
ORDER BY r.rolname;


-- ============================================================================
-- H4 — Dependências estruturais
-- POST-054-G (runbook §5.G) + CONSULTAS 02–05 e 10 (5.6.2)
-- Ordem sugerida: G → 02 → 03 → 04 → 05 → 10 (consolidado).
-- ============================================================================

-- H4 / POST-054-G — existência de relações referenciadas no corpo da 054
-- Classificação (migration 054 — to_regclass / ramos):
--   obrigatoria_054     — intents staff_company / student_company degradam ou falham sem a tabela.
--   opcional_054        — legado: v_has_legacy / v_has_academy_sub; caminhos omitidos se ausente.
--   contextual_opcional — não aparece no corpo da 054; só inspeção FK/RLS (pode pular se indisponível).
-- NÃO afirmar “N tabelas devem existir”: interpretar linha a linha.
SELECT objeto,
       to_regclass('public.' || objeto) IS NOT NULL AS existe,
       classificacao_054,
       nota
FROM (
  VALUES
    ('company_licenses', 'obrigatoria_054',
     'student_company e student_self (MT); L191+ e filtros seat_role em cl.'),
    ('company_memberships', 'obrigatoria_054',
     'staff_company; L59+ — sem tabela retorna MEMBERSHIP_TABLE_UNAVAILABLE.'),
    ('student_academy_links', 'opcional_054',
     'Legado B2B; v_has_legacy — ramo omitido se objeto ausente.'),
    ('academy_subscriptions', 'opcional_054',
     'Legado fail-closed status; v_has_academy_sub — omitido se ausente.'),
    ('companies', 'contextual_opcional',
     'Não referenciada no corpo 054; útil para FK de memberships/licenses.')
) AS t(objeto, classificacao_054, nota)
ORDER BY objeto;

-- H4 / CONSULTA 03 — colunas
SELECT table_name,
       column_name,
       data_type,
       udt_name,
       is_nullable,
       column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY table_name, ordinal_position;

-- H4 / CONSULTA 04 — constraints via pg_catalog (conrelid; evita colisão de nomes)
-- Comprova: PK, UNIQUE, CHECK, FK por OID da constraint na tabela proprietária.
-- NÃO comprova: semântica de negócio dos CHECK além do texto pg_get_constraintdef.
SELECT n.nspname AS table_schema,
       c.relname AS table_name,
       con.oid AS constraint_oid,
       con.conname AS constraint_name,
       CASE con.contype
         WHEN 'p' THEN 'PRIMARY KEY'
         WHEN 'u' THEN 'UNIQUE'
         WHEN 'f' THEN 'FOREIGN KEY'
         WHEN 'c' THEN 'CHECK'
         WHEN 'x' THEN 'EXCLUDE'
         ELSE con.contype::text
       END AS constraint_type,
       pg_get_constraintdef(con.oid, true) AS constraint_definition
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY c.relname, constraint_type, con.conname;

-- H4 / CONSULTA 04b — FOREIGN KEY: colunas origem e destino (pg_attribute)
SELECT c.relname AS table_name,
       con.conname AS constraint_name,
       a_src.attname AS source_column,
       c_dst.relname AS foreign_table_name,
       a_dst.attname AS foreign_column,
       src.ordinality AS key_ordinal
FROM pg_constraint con
JOIN pg_class c ON c.oid = con.conrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
JOIN pg_class c_dst ON c_dst.oid = con.confrelid
JOIN pg_namespace n_dst ON n_dst.oid = c_dst.relnamespace
JOIN LATERAL unnest(con.conkey) WITH ORDINALITY AS src(attnum, ordinality) ON true
JOIN LATERAL unnest(con.confkey) WITH ORDINALITY AS dst(attnum, ordinality)
  ON dst.ordinality = src.ordinality
JOIN pg_attribute a_src
  ON a_src.attrelid = c.oid AND a_src.attnum = src.attnum AND NOT a_src.attisdropped
JOIN pg_attribute a_dst
  ON a_dst.attrelid = c_dst.oid AND a_dst.attnum = dst.attnum AND NOT a_dst.attisdropped
WHERE con.contype = 'f'
  AND n.nspname = 'public'
  AND c.relname IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY c.relname, con.conname, key_ordinal;

-- H4 / CONSULTA 05 — índices (performance; não bloqueante para 054)
SELECT schemaname,
       tablename,
       indexname,
       indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions'
  )
  AND (
    indexdef ILIKE '%user_id%'
    OR indexdef ILIKE '%company_id%'
    OR indexdef ILIKE '%student_user_id%'
    OR indexdef ILIKE '%academy_subscription_id%'
    OR indexdef ILIKE '%status%'
    OR indexdef ILIKE '%seat_role%'
  )
ORDER BY tablename, indexname;

-- H4 / CONSULTA 10 — matriz colunas mínimas 054
WITH expected_columns AS (
  SELECT *
  FROM (
    VALUES
      ('company_licenses'::text, 'user_id'::text),
      ('company_licenses', 'company_id'),
      ('company_licenses', 'status'),
      ('company_licenses', 'seat_role'),
      ('company_memberships', 'user_id'),
      ('company_memberships', 'company_id'),
      ('company_memberships', 'role'),
      ('company_memberships', 'status'),
      ('student_academy_links', 'student_user_id'),
      ('student_academy_links', 'academy_subscription_id'),
      ('student_academy_links', 'status'),
      ('academy_subscriptions', 'id'),
      ('academy_subscriptions', 'status')
  ) AS e(table_name, column_name)
),
catalog AS (
  SELECT table_name, column_name
  FROM information_schema.columns
  WHERE table_schema = 'public'
    AND table_name IN (SELECT DISTINCT table_name FROM expected_columns)
)
SELECT e.table_name,
       e.column_name,
       to_regclass('public.' || quote_ident(e.table_name)) IS NOT NULL AS table_exists,
       CASE
         WHEN to_regclass('public.' || quote_ident(e.table_name)) IS NULL THEN 'TABLE_MISSING'
         WHEN EXISTS (
           SELECT 1
           FROM catalog c
           WHERE c.table_name = e.table_name
             AND c.column_name = e.column_name
         ) THEN 'COLUMN_PRESENT'
         ELSE 'COLUMN_MISSING'
       END AS structural_status
FROM expected_columns e
ORDER BY e.table_name, e.column_name;

WITH structural AS (
  SELECT *
  FROM (
    SELECT e.table_name,
           e.column_name,
           CASE
             WHEN to_regclass('public.' || quote_ident(e.table_name)) IS NULL THEN 'TABLE_MISSING'
             WHEN EXISTS (
               SELECT 1
               FROM information_schema.columns c
               WHERE c.table_schema = 'public'
                 AND c.table_name = e.table_name
                 AND c.column_name = e.column_name
             ) THEN 'COLUMN_PRESENT'
             ELSE 'COLUMN_MISSING'
           END AS structural_status
    FROM (
      VALUES
        ('company_licenses', 'user_id'),
        ('company_licenses', 'company_id'),
        ('company_licenses', 'status'),
        ('company_licenses', 'seat_role'),
        ('company_memberships', 'user_id'),
        ('company_memberships', 'company_id'),
        ('company_memberships', 'role'),
        ('company_memberships', 'status'),
        ('student_academy_links', 'student_user_id'),
        ('student_academy_links', 'academy_subscription_id'),
        ('student_academy_links', 'status'),
        ('academy_subscriptions', 'id'),
        ('academy_subscriptions', 'status')
    ) AS e(table_name, column_name)
  ) AS x
)
SELECT structural_status,
       COUNT(*) AS item_count
FROM structural
GROUP BY structural_status
ORDER BY structural_status;

-- seat_role: coluna referenciada no corpo 054 (cl.seat_role). Ausência com tabela presente = COLUMN_MISSING.
-- Nulabilidade: consultar is_nullable separadamente (não confundir NULL permitido com coluna ausente).
SELECT 'company_licenses.seat_role' AS check_item,
       CASE
         WHEN to_regclass('public.company_licenses') IS NULL THEN 'TABLE_MISSING'
         WHEN EXISTS (
           SELECT 1
           FROM information_schema.columns
           WHERE table_schema = 'public'
             AND table_name = 'company_licenses'
             AND column_name = 'seat_role'
         ) THEN 'COLUMN_PRESENT'
         ELSE 'COLUMN_MISSING'
       END AS column_presence,
       (
         SELECT c.is_nullable
         FROM information_schema.columns c
         WHERE c.table_schema = 'public'
           AND c.table_name = 'company_licenses'
           AND c.column_name = 'seat_role'
       ) AS is_nullable_when_present;


-- ============================================================================
-- H5 — Definição Hosted para comparação posterior com migration local
-- Complementar: pg_get_functiondef (não hash-comparável diretamente ao arquivo .sql)
-- Ordem: H5-1 (definição) → H5-2 (tamanho/linhas para auditoria).
-- Pré-requisito: H1 confirmar assinatura canônica (uma linha em A2 com identity_args canônico).
--   • Zero linhas em H5-1/H5-2: função ausente OU assinatura divergente — NÃO significa “corpo igual”.
--   • Zero linhas não substitui H1 (pode existir sobrecarga não canônica).
--   • Qualquer identity_args diferente do canônico: registrar divergência antes de homologar.
-- Procedimento pós-execução:
--   1. Exportar resultado de hosted_function_definition (texto completo).
--   2. Comparar offline com supabase/migrations/054_resolve_coach_context.sql
--      (SHA-256 do arquivo: 31fb7e267d04ffddba09e7d8cb35043b79f38ae6c7488a775771d2ecdac8f8e6).
--   3. Normalizar (espaços, $$) antes de diff — hash do arquivo ≠ hash do pg_get_functiondef.
-- NÃO declarar igualdade nesta fase.
-- ============================================================================

-- H5-1 — Corpo como armazenado no catálogo (OID canônico text,uuid)
SELECT p.oid,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_get_functiondef(p.oid) AS hosted_function_definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context'
  AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid';

-- H5-2 — Métricas do texto (apoio à comparação manual)
WITH def AS (
  SELECT pg_get_functiondef(p.oid) AS src
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'resolve_coach_context'
    AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid'
)
SELECT length(src) AS definition_char_length,
       (length(src) - length(replace(src, E'\n', ''))) + 1 AS approx_line_count
FROM def;


-- ============================================================================
-- H6 — Histórico de migrations e contexto estrutural (análise estática catálogo)
-- CONSULTA 09 (5.6.2) + CONSULTA 08 (RLS) + marcadores no texto da função
-- Ordem: 09-A → 09-B → 09-C → 09-C-CHK → (09-D somente se pré-requisitos OK) → 09-E → 08 → H6-MARKERS
-- ============================================================================

-- H6 / CONSULTA 09-A
SELECT EXISTS (
  SELECT 1
  FROM information_schema.schemata
  WHERE schema_name = 'supabase_migrations'
) AS schema_supabase_migrations_exists;

-- H6 / CONSULTA 09-B
SELECT EXISTS (
  SELECT 1
  FROM information_schema.tables
  WHERE table_schema = 'supabase_migrations'
    AND table_name = 'schema_migrations'
) AS table_schema_migrations_exists;

-- H6 / CONSULTA 09-C
SELECT column_name,
       data_type
FROM information_schema.columns
WHERE table_schema = 'supabase_migrations'
  AND table_name = 'schema_migrations'
ORDER BY ordinal_position;

-- H6 / CONSULTA 09-C-CHK — colunas exigidas por 09-D
-- Esperado para executar 09-D: has_version_col = true AND has_name_col = true.
SELECT EXISTS (
         SELECT 1
         FROM information_schema.columns
         WHERE table_schema = 'supabase_migrations'
           AND table_name = 'schema_migrations'
           AND column_name = 'version'
       ) AS has_version_col,
       EXISTS (
         SELECT 1
         FROM information_schema.columns
         WHERE table_schema = 'supabase_migrations'
           AND table_name = 'schema_migrations'
           AND column_name = 'name'
       ) AS has_name_col;

-- H6 / CONSULTA 09-D — histórico (SELECT ativo; pré-requisitos OBRIGATÓRIOS)
-- Executar 09-D SOMENTE se:
--   1) 09-B: table_schema_migrations_exists = true
--   2) 09-C-CHK: has_version_col AND has_name_col = true
-- Se qualquer pré-requisito falhar: PULAR 09-D; registrar NÃO VERIFICADO.
-- NÃO concluir ausência de migration 054 apenas por ter pulado 09-D.
-- Erro 42P01 se executado sem tabela: anotar NÃO VERIFICADO (não inferir ausência).
SELECT version,
       name
FROM supabase_migrations.schema_migrations
WHERE version::text ILIKE '%054%'
   OR name::text ILIKE '%resolve_coach%'
   OR name::text ILIKE '%054_resolve%'
   OR version::text ILIKE '%023%'
   OR version::text ILIKE '%040%'
ORDER BY version;

-- H6 / CONSULTA 09-E — funções âncora (proxy de pacotes; não substitui H4)
SELECT anchor_function,
       EXISTS (
         SELECT 1
         FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public'
           AND p.proname = anchor_function
       ) AS exists_in_catalog
FROM (
  VALUES
    ('get_user_company_links'),
    ('get_student_academy_access'),
    ('redeem_academy_activation_code'),
    ('get_ai_credential_status'),
    ('resolve_coach_context')
) AS t(anchor_function)
ORDER BY anchor_function;

-- H6 / CONSULTA 08 — RLS nas tabelas base (contexto DEFINER; sem ler dados)
-- relkind IN ('r','p'): tabela comum e particionada (pai).
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY c.relname;

SELECT schemaname,
       tablename,
       policyname,
       cmd,
       roles::text AS policy_roles,
       qual IS NOT NULL AS has_using_expression,
       with_check IS NOT NULL AS has_with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'company_licenses',
    'company_memberships',
    'student_academy_links',
    'academy_subscriptions',
    'companies'
  )
ORDER BY tablename, policyname;

-- H6 / MARKERS — presença de códigos/intents no TEXTO do catálogo (não executa a RPC)
-- Esperado se corpo = 054 R4: marcadores true para intents/erros listados.
-- Comprova: análise estática do pg_get_functiondef.
-- NÃO comprova: comportamento em runtime (H7/H8 futuros).
WITH def AS (
  SELECT pg_get_functiondef(p.oid) AS src
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'resolve_coach_context'
    AND pg_get_function_identity_arguments(p.oid) = 'p_intent text, p_company_id_hint uuid'
),
markers(marker) AS (
  VALUES
    ('auth.uid()'),
    ('NOT_AUTHENTICATED'),
    ('student_self'),
    ('student_company'),
    ('staff_company'),
    ('PERSONAL_CLIENT_LINK_NOT_PROVEN'),
    ('AMBIGUOUS_COMPANY'),
    ('LICENSE_NOT_FOUND'),
    ('MEMBERSHIP_NOT_FOUND'),
    ('STAFF_ROLE_NOT_ALLOWED'),
    ('LEGACY_SUBSCRIPTION_INACTIVE'),
    ('NO_ACTIVE_STUDENT_LICENSE')
)
SELECT m.marker,
       (position(m.marker in d.src) > 0) AS present_in_definition
FROM def d
CROSS JOIN markers m
ORDER BY m.marker;

-- H6 / CONSULTA 10 (trecho) — presença da função no catálogo (hint de deploy)
SELECT 'resolve_coach_context' AS objeto,
       EXISTS (
         SELECT 1
         FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public'
           AND p.proname = 'resolve_coach_context'
       ) AS function_present_in_catalog,
       CASE
         WHEN EXISTS (
           SELECT 1
           FROM pg_proc p
           JOIN pg_namespace n ON n.oid = p.pronamespace
           WHERE n.nspname = 'public'
             AND p.proname = 'resolve_coach_context'
         ) THEN 'FUNCTION_PRESENT_REVIEW_H5'
         ELSE 'FUNCTION_ABSENT'
       END AS catalog_hint;


-- ============================================================================
-- FIM IA-A.5.7.5 — Salvar resultados para docs/audits/ (análise IA-A.5.7.6).
-- Cliente app (referência contrato PostgREST, sem testar aqui):
--   services/coach/resolveCoachContextService.ts → rpc p_intent, p_company_id_hint
-- ============================================================================