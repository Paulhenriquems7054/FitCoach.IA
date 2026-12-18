# FASE IA-A.5.6.3 — Runbook de implantação controlada da RPC 054

**Data documental:** 2026-12-15 (revisões **IA-A.5.6.3-R1** … **R4**)  
**Objeto:** `public.resolve_coach_context(TEXT, UUID)` — `supabase/migrations/054_resolve_coach_context.sql` (R4)  
**Projeto:** Supabase único dev/prod — ref. documental `dbugchiwqwnrnnnsszel`  
**Base de validação:** [IA-A.5.6.2](./FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md) (schema **COMPATÍVEL**; RPC **ausente**; Alternativa A / B2C R4)

**Escopo (5.6.3 / R1–R4):** somente documentação local.  
**Não executado pelo Cursor:** SQL remoto, apply, rollback, deploy, alteração de código ou da migration.  
**Autorização de apply (P7):** **pendente** — não concedida por revisões documentais R1–R4.

---

## 1. Resumo executivo

| Item | Estado |
|------|--------|
| Migration 054 revisada vs Hosted | **Alinhada** — deps presentes (PG 17) |
| Apply autorizado nesta fase | **Não** — aguarda autorização humana **específica para implantação** |
| Método de apply | SQL Editor — arquivo **integral**, sem edição |
| Pós-validação | Consultas READ-ONLY (§5, incl. **proacl**) + matriz §6 + smoke §7 |
| Rollback | Manual — **erro no apply ≠ rollback automático** (§8) |
| Após apply | Piloto `getAICoachTip` **depende** da RPC; remoção futura quebra o piloto |

---

## 2. Conferência da migration 054 (inspeção local)

Correspondência com Hosted (A.5.6.2) e comportamento documentado R4:

| Aspecto | Migration 054 | Hosted / decisão |
|---------|---------------|------------------|
| Assinatura | `resolve_coach_context(p_intent TEXT DEFAULT 'student_self', p_company_id_hint UUID DEFAULT NULL)` | Compatível |
| Retorno | `JSONB` (`ok`, `code`, campos de contexto/erro) | N/A até runtime |
| `SECURITY DEFINER` | Sim (L15) | Owner esperado: role do migrator (`postgres`) |
| `search_path` | `pg_catalog, public` (L16) | Validar pós-apply |
| Identidade | `auth.uid()` apenas (L19) | JWT `authenticated` nos testes |
| Intents | `student_self`, `student_company`, `staff_company`; nega `personal_client` / alias | Conforme Gateway hints |
| Licenças MT | `status = 'active'`, `seat_role` NULL ou `'student'` | `seat_role` nullable no Hosted — OK |
| Staff | `role` ∈ owner/admin/instructor/personal_trainer; R3 `STAFF_ROLE_NOT_ALLOWED` | CHECK 040 compatível |
| Legado R4 | Exige `academy_subscriptions.status = 'active'` | Tabela presente |
| Ambiguidade | `AMBIGUOUS_COMPANY`, `AMBIGUOUS_LEGACY_ACADEMY` | Harness R4 |
| Fallback B2C | **Alternativa A** — sem vínculo MT/legado comprovado | Tabelas legado **presentes** no Hosted |
| REVOKE / GRANT | REVOKE PUBLIC/anon; GRANT EXECUTE `authenticated` (L442–444) | Validar §5-F (F1/F2) |

**Não reescrever** o arquivo da migration no apply.

---

## 3. Pré-requisitos (pré-implantação)

**Se qualquer item obrigatório falhar → INTERROMPER** (não aplicar).

| # | Pré-requisito | Como confirmar | Evidência A.5.6.2 |
|---|---------------|----------------|-------------------|
| P1 | Projeto correto | Dashboard → Settings → ref `dbugchiwqwnrnnnsszel` | Responsável |
| P2 | Backup recente e recuperável | Snapshot PITR / backup lógico + horário anotado | **Obrigatório antes do apply** |
| P3 | Janela de manutenção | Comunicação interna (prod único) | Decisão ops |
| P4 | Versão exata da migration | Hash Git ou conteúdo de `054_resolve_coach_context.sql` no repo; anotar commit/branch | Registro §11 |
| P5 | RPC ainda ausente | Consulta 06: `function_exists = false` | **Comprovado** |
| P6 | Sem alterações concorrentes | Nenhum outro SQL de schema/RLS/Edge na mesma janela | Checklist verbal |
| P7 | Autorização humana **para apply** | Assinatura/registro §11 — **distinta** das revisões documentais R1–R4 | **Pendente** |
| P8 | Schema deps | Tabelas/colunas 054 | **Comprovado** A.5.6.2 |
| P9 | BYOK — **presença estrutural** | `get_ai_credential_status` no catálogo (09-E A.5.6.2) | **Comprovado** (estrutural) |
| P9b | BYOK — **operação efetiva** | Smoke **S1–S4** (§7): credencial configurada, proxy responde, sem expor segredos | **Somente pós-apply**; não substitui P9 |

**P9 vs P9b:** existência da RPC `get_ai_credential_status` **não** prova que o piloto BYOK funciona para a conta de teste; a comprovação operacional é **exclusivamente** o smoke §7, sem logar chaves ou tokens no relatório.

**Recomendado (não bloqueante):** reexecutar blocos 02 e 06 de [`FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`](./FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql) imediatamente antes do apply.

---

## 4. Procedimento de aplicação manual (executor humano)

O **Cursor não executa** estas etapas.

1. Entrar no [Supabase Dashboard](https://supabase.com/dashboard) com conta autorizada.
2. Selecionar o projeto **`dbugchiwqwnrnnnsszel`** (confirmar ref na URL/config).
3. Abrir **SQL Editor** → nova query.
4. No repositório local, abrir **`supabase/migrations/054_resolve_coach_context.sql`**.
5. **Copiar o arquivo inteiro** (do cabeçalho ao último `GRANT`), **sem modificar**.
6. Colar no Editor; reler:
   - `CREATE OR REPLACE FUNCTION public.resolve_coach_context`
   - `SECURITY DEFINER` + `SET search_path = pg_catalog, public`
   - Três linhas finais `REVOKE` / `GRANT`
7. **Parar** se qualquer dúvida ou diff em relação ao repo → escalar.
8. Executar **somente** após **P7** (autorização específica para implantação).
9. Anotar resultado:
   - **Success** → horário UTC/local, executor, mensagem do Editor (sem secrets).
   - **Erro** → texto completo do erro → **INTERROMPER** §10; **inspecionar estado real** (POST-054-A/F) antes de qualquer nova ação — §8.2.

**Proibido:** `supabase db push`, `migration up`, versão “simplificada” da 054, apply parcial.

---

## 5. Pós-checks SQL (READ-ONLY — sem invocar a RPC)

Executar no SQL Editor **após** apply bem-sucedido. Cada bloco independente.

### 5.A — Existência e assinatura

```sql
-- POST-054-A
SELECT EXISTS (
  SELECT 1 FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context'
) AS function_exists;

SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args,
       pg_catalog.format_type(p.prorettype, NULL) AS return_type,
       l.lanname AS language
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context';
```

**Esperado:** `function_exists = true`; `identity_args` = `p_intent text, p_company_id_hint uuid`; `return_type` = `jsonb`; `language` = `plpgsql`.

### 5.B — Retorno JSONB

Validado indiretamente por `prorettype` = `jsonb` em 5.A. Não chamar a função nesta fase de catálogo.

### 5.C — SECURITY DEFINER

```sql
-- POST-054-C
SELECT p.proname,
       p.prosecdef AS security_definer,
       p.provolatile AS volatility_stable_is_s
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context';
```

**Esperado:** `security_definer = true`; `volatility` = `s` (STABLE).

### 5.D — search_path

```sql
-- POST-054-D
SELECT p.proname, p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context';
```

**Esperado:** `proconfig` contém entrada equivalente a `search_path=pg_catalog, public`.

### 5.E — Owner e postura de segurança (READ-ONLY)

```sql
-- POST-054-E — proprietário
SELECT p.proname,
       pg_get_userbyid(p.proowner) AS function_owner,
       owner_role.rolsuper AS owner_is_superuser,
       owner_role.rolbypassrls AS owner_bypassrls
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles owner_role ON owner_role.oid = p.proowner
WHERE n.nspname = 'public' AND p.proname = 'resolve_coach_context';
```

**Esperado:** anotar `function_owner` (tipicamente `postgres`). Em Supabase, o owner costuma ser superuser e pode ter `rolbypassrls = true`.

**Relação segurança (não alterar owner/grants nesta fase):**

| Mecanismo | Implicação |
|-----------|------------|
| `SECURITY DEFINER` | Corpo executa com privilégios do **owner**, não do invocador. |
| Owner com `BYPASSRLS` | RLS das tabelas base **não** protege contra leituras dentro da função. |
| `search_path = pg_catalog, public` | Reduz hijack de objetos não qualificados. |
| Filtros `auth.uid()` na 054 | **Obrigatórios** — única barreira lógica contra cross-tenant; devem permanecer na migration tal como aplicada. |

A verificação de `rolsuper` / `rolbypassrls` é **informativa**; a aceitação operacional depende de POST-054-C/D/F + testes de isolamento (T14/T15).

### 5.F — Privilégios EXECUTE (ACL canônica + vistas auxiliares)

`information_schema.routine_privileges` **pode omitir ou simplificar** ACLs em PostgreSQL.

| Bloco | Papel |
|-------|--------|
| **POST-054-F1** | **Fonte primária** da ACL (`proacl` + `aclexplode`), inclusive **PUBLIC** (`grantee = 0`). |
| **POST-054-F2** | Privilégio **efetivo** só para **roles reais** (`anon`, `authenticated`, `service_role`) via `has_function_privilege`. **Não** passar `PUBLIC` a essa função. |
| **POST-054-F3** | **Auxiliar** (`information_schema`); não substitui F1. |

```sql
-- POST-054-F0 — oid alvo (confirma assinatura única)
SELECT p.oid,
       n.nspname,
       p.proname,
       pg_get_function_identity_arguments(p.oid) AS identity_args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'resolve_coach_context';

-- POST-054-F1 — ACL bruta (fonte primária; PUBLIC = grantee OID 0)
SELECT p.proname,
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

-- POST-054-F2 — EXECUTE efetivo (somente roles reais; PUBLIC só via F1)
SELECT check_role,
       has_function_privilege(
         check_role,
         'public.resolve_coach_context(text, uuid)',
         'EXECUTE'
       ) AS can_execute
FROM (
  VALUES
    ('anon'),
    ('authenticated'),
    ('service_role')
) t(check_role);

-- POST-054-F3 — information_schema (auxiliar; não substitui F1)
SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'resolve_coach_context'
ORDER BY grantee, privilege_type;
```

**Esperado (alinhado à migration 054):**

| Papel | Onde verificar | EXECUTE esperado |
|-------|----------------|------------------|
| `authenticated` | **F2** | **true** |
| `anon` | **F2** | **false** |
| `service_role` | **F2** | Anotar **separadamente** (true/false). Não é definido pela 054 — **não** usar como prova do contrato cliente PostgREST. |
| `PUBLIC` (`grantee = 0`) | **F1** apenas | **Sem** linha com `privilege_type` = `EXECUTE` (ou equivalente aceitável: nenhum grant EXECUTE em `is_public_acl_entry = true`) |

Se **F1** mostrar `EXECUTE` com `is_public_acl_entry = true`, ou **F2** mostrar `anon` = true → **falha** de pós-check; seguir §10 (não liberar piloto).

### 5.G — Integridade das dependências (catálogo)

```sql
-- POST-054-G (reuso lógico A.5.6.2 consulta 02 + 10)
SELECT objeto, to_regclass('public.' || objeto) IS NOT NULL AS existe
FROM (
  VALUES
    ('company_licenses'),
    ('company_memberships'),
    ('student_academy_links'),
    ('academy_subscriptions')
) t(objeto);
```

**Esperado:** quatro linhas `existe = true` (inalterado pelo apply).

---

## 6. Matriz de testes funcionais controlados (planejamento — não executar agora)

Usar **contas de teste** criadas/autorizadas para QA. **Nunca** dados de alunos reais sem consentimento.  
Invocação: app (`supabase.rpc`) ou SQL com `set_config('request.jwt.claim.sub', …)` **somente** em sessão de teste dedicada — **fora** desta fase documental.

| # | Cenário | Intent / hint | Resultado esperado (`code` ou `context_kind`) |
|---|---------|---------------|-----------------------------------------------|
| T1 | Aluno B2C legítimo (sem licença MT, sem link legado active) | `student_self`, hint null | `ok`, `student_b2c`, `link_source: none` |
| T2 | Uma licença MT active | `student_self` | `ok`, `student_company` (D1) |
| T3 | Duas licenças MT, sem hint | `student_self` | `AMBIGUOUS_COMPANY` |
| T4 | Duas licenças, hint válido | `student_company`, `company_id` | `ok`, `student_company`, company_id = hint |
| T5 | Legado 1 link active + sub active | `student_self` | `ok`, `legacy_b2b_academy` |
| T6 | Legado sub não active | `student_self` | `LEGACY_SUBSCRIPTION_INACTIVE` |
| T7 | Dois links legado active | `student_self` | `AMBIGUOUS_LEGACY_ACADEMY` |
| T8 | Owner empresa | `staff_company`, hint empresa | `ok`, `staff_company`, `permitted_actions` inclui `coach.view_company_students_meta` |
| T9 | Instructor | `staff_company`, hint | `ok`, sem `coach.view_company_students_meta` |
| T10 | Personal trainer (staff) | `staff_company` | `ok`, `personal_trainer` |
| T11 | Personal client (aluno de PT) | `personal_client` | `PERSONAL_CLIENT_LINK_NOT_PROVEN` |
| T12a | Cliente **anon** (sem JWT de usuário / papel anon no PostgREST) | `student_self` via API | **Negação por ACL** — RPC não executa (`permission denied` / 401 conforme cliente). **Não** conceder EXECUTE a `anon` para “testar”. |
| T12b | Papel `authenticated` mas **sem** `auth.uid()` resolvido (sessão SQL/harness extremo) | `student_self` | JSON **`NOT_AUTHENTICATED`** **dentro** da função (L38–39). Distinto de T12a. |
| T13a | Licença MT **revogada/expirada** (`status` ≠ `active`), intent explícito aluno empresa | `student_company` | `NO_ACTIVE_STUDENT_LICENSE` |
| T13b | Só licenças MT inativas, sem link legado `active`, intent pessoal | `student_self` | `ok`, **`student_b2c`** (R4 / Alternativa A — ausência de vínculo ativo) |
| T13c | Link legado **não active** (`blocked`/`expired`/NULL) e sem licença MT active | `student_self` | `ok`, **`student_b2c`** (contagem legado 0) |
| T13d | Link legado `active` mas assinatura **não active** (R4 fail-closed) | `student_self` | `LEGACY_SUBSCRIPTION_INACTIVE` |
| T14 | Hint empresa alheia (outro tenant) | `student_self`, hint UUID outra empresa | `LICENSE_NOT_FOUND` (sem vazamento) |
| T15 | Staff hint empresa **sem** membership ativa nessa empresa | `staff_company`, `company_id_hint` | `MEMBERSHIP_NOT_FOUND` (054 L127–133 — hint sem linha `user_id`+`company_id`+`status=active`) |
| T16 | Membership **ativa** com papel `student`, intent staff | `staff_company` (hint da empresa do vínculo, se necessário) | `STAFF_ROLE_NOT_ALLOWED` (054 R3 L91–96, L106–112, L152–158 — vínculo existe mas papel ∉ staff) |

**Isolamento multi-tenant:** em T14/T15, resposta **não** deve expor dados de outro `company_id` além do hint e códigos de erro.  
**Autorização staff:** T15/T16 validam negação por membership e por papel — obrigatórios no mínimo §9.

Referência local: harness `supabase/tests/resolve_coach_context_054_r2_harness.sql` (25 cenários R4).

---

## 7. Smoke test — `getAICoachTip` (pós-apply) — comprovação **operacional** BYOK (P9b)

Fluxo: **Home** → card dica Coach → `getAICoachTip` → `completeAI` → `GeminiBYOKProvider` → RPC → `invokeAiWithPolicy`.

| Passo | Verificação |
|-------|-------------|
| S1 | Conta teste elegível (`tenantRole`/`gymRole` student) + BYOK **configurado na conta** (não basta P9 catálogo) |
| S2 | Online; abrir Home; aguardar dica personalizada (não só texto genérico) |
| S3 | DevTools → rede: chamada RPC `resolve_coach_context` **200**; payload sem secrets BYOK |
| S4 | Resposta Gemini via proxy BYOK existente; sem troca para outro `providerId` |
| S5 | Desligar RPC (simular 404) **não** fazer em prod — comportamento conhecido pré-apply: dica genérica |

### 7.1 Comportamentos a observar (sem correção nesta fase)

| Situação | Comportamento atual (`geminiService.ts`) |
|----------|------------------------------------------|
| `COACH_CONTEXT_RPC_UNAVAILABLE` | `CoachContextError` → catch genérico → **dica motivacional genérica** (usuário não vê código) |
| Outros `CoachContextError` (`AMBIGUOUS_*`, `LICENSE_NOT_FOUND`, …) | Idem — **fallback silencioso** para texto estático |
| `StudentAiPolicyError` / BYOK não configurado | Mensagens específicas já tratadas |
| Sucesso | Texto IA + `scopeInstruction` conforme `context_kind` (B2C vs empresa vs legado) |

**Não há fallback** para provider não-BYOK no piloto.

---

## 8. Rollback e impacto

### 8.1 Quando considerar rollback

- Pós-checks **5.C–5.F** falham após apply aparentemente bem-sucedido, por exemplo:
  - `SECURITY DEFINER` false (POST-054-C);
  - **`anon` com EXECUTE** (POST-054-**F2**);
  - **`PUBLIC` com EXECUTE** (`grantee = 0` em POST-054-**F1**).
- Testes T14 indicam possível cross-tenant (escalar **P0**).
- Regressão crítica BYOK no smoke **P9b** S1–S4.

### 8.2 Erro durante o apply — **sem rollback automático**

Um erro no SQL Editor **não comprova** estado limpo nem estado parcial. **Obrigatório antes de retry, DROP ou PITR:**

1. **POST-054-A** — a função existe? assinatura correta?
2. **POST-054-F1/F2** — ACL (PUBLIC em F1 `grantee=0`; roles reais em F2).
3. **POST-054-C/D/E** — se a função existir, validar DEFINER, `search_path`, owner.

| Estado inspecionado | Próxima ação (decisão humana) |
|---------------------|-------------------------------|
| Função **ausente** | Corrigir causa do erro; **reaplicar** 054 integral (autorização P7 mantida). |
| Função **presente**, ACL **incorreta** | **Correção controlada** — reaplicar **somente** bloco final `REVOKE`/`GRANT` da 054 **ou** DROP + apply integral; exige análise; não script automático neste runbook. |
| Função **presente**, definição **corrompida** / segurança falhou | **DROP FUNCTION** — §**8.5** (autorização destrutiva separada) **ou** PITR — §**8.6**. |
| Incerteza alta / múltiplos objetos tocados | **Restauração PITR** do projeto (impacto total, §**8.6**); resumo dos caminhos em §**8.7**. |

**Não** presumir que “deu erro” = banco igual ao pré-apply.

### 8.3 Interromper durante o procedimento

- **Antes** do Run: pré-requisito P1–P8 falhou → não colar SQL.
- **Durante** execução: cancelar se possível; anotar estado; não executar SQL adicional sem análise.
- **Após** erro: seguir **§8.2** (inspeção A/F/C/D/E) antes de qualquer nova ação na janela.

### 8.4 Dependências da função

| Consumidor | Efeito se RPC removida |
|------------|-------------------------|
| `services/coach/resolveCoachContextService.ts` | RPC 404 → `COACH_CONTEXT_RPC_UNAVAILABLE` |
| `GeminiBYOKProvider` / `getAICoachTip` | Piloto cai em dica genérica |
| `ChatbotPopup` / `assistantService` | **Sem** dependência 054 (fluxo legado) |

Nenhuma outra migration no repo **depende** da existência prévia de 054.

### 8.5 Remoção controlada — DROP FUNCTION (somente humano autorizado)

**Não** é passo automático. Exige autorização **destrutiva** **distinta** do apply e de “correção controlada” (§8.2).

1. Confirmar inspeção §8.2 documentada.
2. Avaliar tráfego do piloto Coach.
3. Em sessão privilegiada, **após** revisão explícita:  
   `DROP FUNCTION IF EXISTS public.resolve_coach_context(TEXT, UUID);`  
   **Impacto:** `getAICoachTip` volta ao comportamento pré-054 (RPC ausente / dica genérica).

### 8.6 Restauração PITR (último recurso)

Revertir **todo** o banco do projeto para snapshot anterior. **Impacto total** em dados e schema fora do escopo da 054. Não substitui inspeção de ACL quando o único problema são grants.

### 8.7 Resumo dos três caminhos

| Caminho | Quando | Autorização |
|---------|--------|---------------|
| Correção controlada | Função OK, ACL/grants divergentes | Ops + registro; pode ser re-run trecho GRANT da 054 |
| DROP + re-apply ou drop seco | Definição inaceitável ou rollback funcional | **Destrutiva** |
| PITR | Catástrofe / incerteza | **Destrutiva** + backup policy |

---

## 9. Critérios de sucesso (aprovação da implantação)

Somente marcar implantação **aprovada** se:

- [ ] POST-054-A: função existe, assinatura correta, retorno `jsonb`
- [ ] POST-054-C/D/E: `SECURITY DEFINER` true, `search_path` fixo, owner/`rolbypassrls` anotados
- [ ] POST-054-F1/F2: F2 `authenticated` EXECUTE, `anon` sem EXECUTE, `service_role` registrado; F1 sem EXECUTE para **PUBLIC** (`grantee = 0`)
- [ ] POST-054-G: dependências intactas
- [ ] Matriz §6 — **conjunto mínimo obrigatório:** T1, T2, T5, T8, T12a, T12b (se aplicável), T13a–d, T14, **T15**, **T16**
- [ ] **T15** — staff com `company_id_hint` sem membership ativa na empresa → `MEMBERSHIP_NOT_FOUND`
- [ ] **T16** — usuário com membership ativa e papel `student`, intent `staff_company` → `STAFF_ROLE_NOT_ALLOWED`
- [ ] Smoke §7 (**P9b**): BYOK operacional, sem vazamento de credenciais
- [ ] Sem evidência de vazamento entre tenants (T14/T15) nem **autorização staff indevida** (falha em T15/T16)

---

## 10. Critérios de interrupção (fail-closed operacional)

| Gatilho | Ação |
|---------|------|
| Projeto/ref errado | Abortar antes do paste |
| Backup não confirmado | Abortar |
| `function_exists` já true sem plano | Abortar — investigar drift |
| Erro no `CREATE FUNCTION` | Abortar smoke; **inspecionar** §8.2 (A/F); não retry cego |
| `anon` com EXECUTE (**F2**) ou `PUBLIC` com EXECUTE (**F1**, `grantee=0`) | Abortar piloto; correção §8.2 ou caminhos §8.5–8.6 (resumo §8.7) |
| Cross-tenant suspeito (ex. T14) | Desabilitar comunicação piloto; escalar segurança |
| **T15 ou T16 falham** (`ok: true` com contexto staff indevido, ou código diferente do esperado) | **Interromper aprovação** — evidência de autorização por membership/papel incorreta; não liberar piloto; investigar antes de correção controlada ou rollback §8 |
| Evidência de staff autorizado sem membership ou com papel `student` tratado como staff | Idem — fail-closed operacional |

---

## 11. Registro de autorização humana (preencher no apply)

| Campo | Valor |
|-------|--------|
| Fase runbook preparado | IA-A.5.6.3 + revisões R1–R4 (2026-12-15) |
| Autorização para **documentação** (5.6.3 / R1–R4) | Sim |
| Autorização **P7** (apply 054) | **Pendente** |
| Autorização para **executar apply** | ☐ Pendente — nome, data, hora: __________ |
| Executor do apply | __________ |
| Backup confirmado (ID/horário) | __________ |
| Resultado apply (Success/Erro) | __________ |
| Pós-checks (A–G) | ☐ OK ☐ Falha — notas: __________ |
| QA matriz §6 | ☐ OK ☐ Parcial ☐ Não executado |
| Smoke `getAICoachTip` | ☐ OK ☐ Falha |
| Aprovação final implantação | ☐ Sim ☐ Não — responsável: __________ |

---

## 12. Referências

- Migration: `supabase/migrations/054_resolve_coach_context.sql`
- Pré-validação: `docs/audits/FASE_IA_A5_6_1_PRE_VALIDACAO_IMPLANTACAO_RPC_054.md`
- Validação Hosted: `docs/audits/FASE_IA_A5_6_2_PLANO_VALIDACAO_HOSTED_E_DECISAO_B2C.md`
- Consultas pré: `docs/audits/FASE_IA_A5_6_2_CONSULTAS_HOSTED_READ_ONLY.sql`
- Integração Coach: `docs/audits/FASE_IA_A5_6_AUDITORIA_INTEGRACAO_COACH_VIRTUAL.md`

---

## 13. Confirmações (5.6.3 / R1–R4)

- [x] Runbook atualizado (R1–R4)  
- [x] Migration 054 — catálogo Hosted **presente** (5.7.6 READ-ONLY; ver [`IA_A_5_7_6_RESULTADOS_2026-12-18.md`](IA_A_5_7_6_RESULTADOS_2026-12-18.md)); histórico `supabase_migrations` não verificado  
- [x] Nenhum SQL remoto executado pelo Cursor  
- [x] Código de implementação **não** alterado  
- [x] Migration 054 **não** editada  
- [x] Política B2C R4 / Alternativa A **não** modificada  
- [x] Documentação **IA-A.5.7 / 5.7.3** preparada (spec + ADR + §18)  
- [x] Homologação **054** no Hosted — **parcial** (H1–H6 catálogo OK; **H7/H8** pendentes — [`IA_A_5_7_6_RESULTADOS_2026-12-18.md`](IA_A_5_7_6_RESULTADOS_2026-12-18.md))  
- [x] **IA-A.5.8** — **bloqueada**  

**Aguardar:** aprovação humana final spec/ADR (5.7.3) + autorização **P7** para implantação (**pendente**).

---

## 14. Registro da revisão IA-A.5.6.3-R1

| # | Correção | Justificativa técnica |
|---|----------|----------------------|
| 1 | POST-054-F: `proacl` + `aclexplode` + F2/F3 | ACL real vive em `pg_proc`; `information_schema` é incompleta para aceitação. |
| 2 | T12a vs T12b | PostgREST nega `anon` na ACL; `NOT_AUTHENTICATED` é ramo **interno** com JWT sem `uid`. |
| 3 | T13a–d | R4 separa MT revogada, B2C por ausência de ativos, legado encerrado vs sub inativa. |
| 4 | POST-054-E: `rolsuper`/`rolbypassrls` | DEFINER + owner bypass RLS exige confirmação de filtros `auth.uid()` na definição aplicada. |
| 5 | P9 / P9b | Catálogo BYOK ≠ piloto funcional; smoke S1–S4 sem expor credenciais. |
| 6 | §8.2 / §8.7 | Erro no apply exige inspeção; distinguir correção, DROP e PITR. |
| 7 | Data **2026-12-15** | Alinhamento documental. |

**Consultas SQL (R1/R2):** POST-054-F0, F1 (`aclexplode`, `acl.grantee`, PUBLIC OID 0), F2 (roles reais sem `PUBLIC`), E estendido com `pg_roles`.

---

## 15. Registro da revisão IA-A.5.6.3-R2

| Correção | Detalhe |
|----------|---------|
| F1 | `acl.grantee AS grantee_oid`; `is_public_acl_entry` (`grantee = 0`); join `pg_roles` só se `grantee <> 0`. |
| F2 | Removido `PUBLIC` de `has_function_privilege`; verificação PUBLIC exclusivamente em F1. |
| Coerência | Critérios §9 e §10 alinhados a F1 (PUBLIC) + F2 (roles reais). |

**Estado:** fase **IA-A.5.6.3-R2** concluída (somente documento). Sem apply. Sem SQL remoto.

---

## 16. Registro da revisão IA-A.5.6.3-R3

| Item | Detalhe |
|------|---------|
| Alteração | Inclusão de **T15** e **T16** no conjunto **mínimo obrigatório** de validação funcional (§9). |
| Justificativa | Garantir negação correta por **membership** (`MEMBERSHIP_NOT_FOUND`) e por **papel** staff (`STAFF_ROLE_NOT_ALLOWED`), alinhado à migration 054 (R3). |
| Coerência §6 | T15/T16 já descritos; referências à lógica 054 reforçadas em §6. |
| Coerência §10 | Gatilhos de interrupção para falha T15/T16 ou autorização staff indevida. |
| Preservação R1/R2 | Blocos POST-054-F1/F2 **inalterados** nesta revisão. |
| Código / migration | **Nenhuma** alteração em `054_resolve_coach_context.sql` ou implementação. |

**Estado:** **IA-A.5.6.3-R3 — CONCLUÍDA** (somente documento). Sem SQL remoto. Sem apply. **P7 pendente.**

---

## 17. Registro da revisão IA-A.5.6.3-R4

| Item | Correção / verificação |
|------|-------------------------|
| §8.1 | Separada falha ACL: `anon` → **F2**; `PUBLIC` (`grantee=0`) → **F1**. |
| §8.2 | DROP FUNCTION → §**8.5**; PITR → §**8.6** (antes apontavam §8.4/§8.5). |
| §10 | Referência de rollback alinhada a §8.5–8.6 / resumo §8.7. |
| Auditoria | F1/F2 inalterados (R2); T15/T16 obrigatórios (R3); P7 pendente; B2C R4 intacta; sem contradição apply/autorização. |
| SQL F1/F2 | **Não alterados** nesta revisão. |

**Estado:** **IA-A.5.6.3-R4 — CONCLUÍDA** — runbook **aprovado documentalmente** para decisão humana de implantação. **Não** constitui autorização de apply (P7).

---

## 18. Níveis de homologação pós-apply (IA-A.5.7.3)

Fonte canônica alinhada à especificação `docs/IA_A_5_7_ESPECIFICACAO_UNIFICACAO_COACH_VIRTUAL.md` (ETAPA 6) e ao ADR `docs/adr/ADR_IA_COACH_GATEWAY_UNIFICADO.md`.

A consulta **POST-054-A** (`function_exists`) cobre parte de **H1** e é **necessária e insuficiente** para homologação ou para liberar **IA-A.5.8**. **Ausência de evidência de segurança (H2) ou permissões (H3) não pode ser tratada como aprovação.**

| Nível | Evidência | Runbook / referência | Suficiente sozinho? |
|-------|-----------|----------------------|---------------------|
| **H1** | **Existência e assinatura** (`resolve_coach_context(text, uuid)` → `jsonb`) | §5.A POST-054-A | **Não** |
| **H2** | **Propriedades de segurança** — `SECURITY DEFINER`, `search_path` fixo, postura owner (§5.E) | §5.C, §5.D, §5.E | **Não** |
| **H3** | **Permissões** — EXECUTE `authenticated` (F2); `anon` sem EXECUTE; **PUBLIC** sem EXECUTE indevido (F1 `grantee=0`) | POST-054-F1/F2 | **Não** |
| **H4** | **Dependências** 023/040 (+ legado se aplicável) | §5.G, pré-requisitos §3 | **Não** |
| **H5** | **Comparação complementar obrigatória** — corpo implantado ≡ `supabase/migrations/054_resolve_coach_context.sql` (hash Git / commit §11) | Controle de versão | **Não** — exigida na **auditoria técnica**; **não** substitui H2/H3; não aprova sem segurança/permissões |
| **H6** | **Comportamento esperado** — matriz §6; **T15/T16** no mínimo §9 | §6, §9 | **Não** |
| **H7** | **PostgREST** com sessão autenticada real (JWT usuário de teste; app ou cliente Supabase) | Distinto de `set_config` no SQL Editor como superusuário | **Não** |
| **H8** | **Resultado consolidado** — §9 completo + smoke §7 (P9b) + §11 preenchido | §7, §9, §11 | Pacote final antes de autorizar **IA-A.5.8** |

**Conjunto mínimo de bloqueio (desbloqueio IA-A.5.8):** **H1 + H2 + H3 + H4 + H6 + H7 + H8** satisfeitos, com **H5** registrado no pacote da auditoria técnica.

**Estado atual (documentação):** RPC **054 não homologada** no Hosted até registro H1–H8; **P7** apply pendente; **IA-A.5.8 bloqueada**.

---

## 19. Registro da revisão IA-A.5.7.3 (documental)

| Item | Detalhe |
|------|---------|
| Escopo | Apenas documentos: spec 5.7.3, ADR, runbook §18 |
| C1 | Renumerado/alinhado H1–H8 (existência+assinatura; segurança; permissões; dependências; H5 comparação; comportamento; PostgREST; consolidado) |
| C2 | IA-A.5.8 **texto-only**; multimodal fora; sem contorno de Gateway |
| C3–C4 | Status ADR/checklists; homologação Hosted **054 não** marcada concluída |
| C5 | Gate **059** no chat = **IA-A.5.11** (não implementado) |
| Apply 054 / Hosted / código | **Nenhuma** ação nesta revisão |

**Aguardar:** aprovação humana final spec + ADR. **Não** iniciar IA-A.5.8 sem §18 completo.