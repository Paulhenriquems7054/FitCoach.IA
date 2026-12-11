# FASE 046.1 — Auditoria de segurança e consistência do onboarding B2B

**Projeto:** FitCoach.IA  
**Tipo:** auditoria **READ-ONLY** (repositório local; sem SQL remoto)  
**Data:** 2025-12-03  
**Referências:** Fases 045, 046; Hosted com **026 aplicada** (informação do responsável); **027 não aplicada**

---

## A. Resumo executivo

A Fase 046 entrega UI (`#/claim-academy`) e serviços alinhados ao modelo **e-mail administrativo + master_code no servidor**. A migration **027** endurece `redeem_master_code` (JSONB, `owner_already_claimed`, auditoria `master_owner_claim`) e corrige o provisionamento comercial (`commercial_kind`, default `pending_payment`).

**Estado no Hosted (documentado, não verificado nesta auditoria):** com **026 sem 027**, o corpo efetivo de `redeem_master_code` tende a ser o da **023b** (exceções SQL, sem `owner_already_claimed` estruturado) e `provision_company_for_platform_super_admin` tende a manter **default `payment_status = paid`** da **026**. O frontend 046 assume respostas JSONB da 027.

**Veredito final:** **APROVADA COM RESSALVAS** para **preparação** da aplicação da 027 no Hosted, desde que as ressalvas (multi-academia/`gym_id`, e-mail não confirmado, rate limit do master, compatibilidade 023b→027, vazamento `detail` em erros de provisionamento) sejam tratadas no plano de apply e em fase corretiva subsequente se necessário.

Nenhum arquivo do projeto foi alterado nesta fase exceto este relatório. Nenhuma consulta foi executada no Hosted.

---

## B. Arquivos e funções analisados

| Camada | Artefatos |
|--------|-----------|
| SQL | `supabase/migrations/023b_redeem_master_owner_only.sql`, `026_platform_provision_company_join_slug.sql`, `027_owner_claim_and_provision_commercial.sql`, `022_join_code_shared_adhesion.sql` (memberships, `is_company_payment_allowed`), `017_platform_authorization_foundation.sql` |
| Frontend | `pages/ClaimAcademyPage.tsx`, `pages/PlatformProvisionCompanyPage.tsx`, `pages/SettingsPage.tsx`, `App.tsx` (rota) |
| Serviços | `services/claimAcademyService.ts`, `services/masterCodeService.ts`, `services/platformProvisionService.ts`, `services/companyService.ts` |
| Testes | `services/__tests__/claimAcademyService.test.ts`, `platformProvisionService.test.ts`, `joinCodeService.test.ts`, `promotionalRemoved.test.ts` |
| Util | `utils/logger.ts` |

---

## C. Evidências técnicas

### C.1 Claim (027 — repositório local)

- Identidade: `uid := auth.uid()` (L15).
- E-mail: `SELECT email FROM auth.users WHERE id = uid` (L57); comparação `lower(trim(v_email)) <> comp_email` com `comp_email := lower(trim(comp.email))` (L58–61).
- **Não** há checagem de `email_confirmed_at IS NOT NULL`.
- Código: validado no servidor (`master_code = upper(trim(p_code))`, mín. 4 chars).
- `FOR UPDATE` na linha `companies` correspondente (L30–33).
- `owner_id` distinto de `uid`: `owner_already_claimed` (L53–55).
- Mesmo `owner_id`: `already_owner` + reapply idempotente (L43–50).
- Transação: função única PL/pgSQL; lock na empresa até COMMIT da chamada RPC.
- `master_code` **não** é invalidado após uso (reuso pelo proprietário).
- Sucesso retorna `company_name` truncado (80) — enumeração limitada pós-autorização.
- Evento `join_code_events.event = 'master_owner_claim'` (L72–73).

### C.2 Claim (023b — ainda relevante no Hosted até 027)

- `auth.uid()` + e-mail `auth.users` (L33–34).
- **Gap histórico:** se `owner_id` já preenchido por outro UUID, ramo `ELSIF lower(v_email) = comp_email` ainda promove admin **sem** bloquear substituição de papel (L38–42) — mitigado na 027 por `owner_already_claimed` **antes** do match de e-mail.
- Erros `invalid_master_code` / `not_authenticated` via **RAISE EXCEPTION** (L20–30) — cliente Supabase recebe `error` na RPC, não JSONB `ok: false`.
- Resposta `use_join_code` para não autorizado (L44–48) — genérica.

### C.3 Helper `_redeem_master_code_apply` (027)

- `SECURITY DEFINER`, `search_path = pg_catalog, public` (L91–92).
- `REVOKE ALL` de `PUBLIC` e de `anon, authenticated` (L120–121).
- **Não** há `GRANT` explícito para `service_role` no arquivo 027 (execução esperada só via `redeem_master_code`).

### C.4 Frontend claim

- `claimAcademyService`: não envia e-mail no payload; valida `auth.getUser().id === userId`.
- Logs: `logger.error('redeem_master_code RPC falhou', ...)` sem incluir `p_code` (L85).
- `ClaimAcademyPage`: exibe e-mail/username da sessão; não loga o código.

### C.5 Provisionamento (027)

- Autorização: `current_user_has_platform_role('platform_super_admin')` (L157–158).
- `commercial_kind` whitelist + `invalid_commercial` (L167–185).
- `validity_days` entre 1 e 1095 (L187–189).
- Insert único + `allocate_unique_join_code_from_name` (lock interno na 026) + `unique_violation` handler (L287–288).
- Auditoria: `join_code_events` `provision_master` (L270–271).
- Metadado: `address.platform_commercial_kind` (JSONB), não coluna dedicada.
- Erro genérico expõe `detail: SQLERRM` em `provision_failed` (L289–290) — visível ao caller autenticado (Super Admin).

### C.6 Provisionamento (026 no Hosted)

- Evidência em repo: default `COALESCE(..., 'paid')` e `expires_at = NOW() + 30 days` (026 L421–426).
- **Conflito documentado:** UI 046 envia `commercial_kind` / `validity_days`, mas RPC Hosted sem 027 **ignora** esses campos.

---

## D. Matriz de riscos

| ID | Risco | Nível | Evidência | Hosted sem 027 |
|----|--------|-------|-----------|----------------|
| R1 | Claim com 023b + UI 046: erros por EXCEPTION → usuário vê “falha de rede” | MÉDIO | `claimAcademyService` L84–86 vs 023b RAISE | **Sim** |
| R2 | Provisionamento manual marca `paid` + 30 dias (026) | ALTO (comercial) | 026 provision | **Sim** |
| R3 | `users.gym_id` sobrescrito no claim; aluno A + dono B | ALTO (multi-tenant) | 027 `_redeem_master_code_apply` L98–107; 023b L54–63 | **Sim** |
| R4 | Sem `email_confirmed_at` no claim | MÉDIO | Ausência em 023b/027 | **Sim** |
| R5 | Brute force / enumeração de `master_code` sem rate limit | MÉDIO | Join tem `company_join_rate_limited`; master não | **Sim** |
| R6 | `getCompanyByUserId` retorna só 1 empresa (`limit 1`) | MÉDIO | `companyService.ts` L208–220 | N/A app |
| R7 | `provision_failed.detail` vaza SQL interno ao Super Admin | BAIXO–MÉDIO | 027 L290 | Após 027 |
| R8 | `duplicate_email` retorna `company_id` na RPC provision | BAIXO | 027 L199–204 (caller Super Admin) | Após 027 |
| R9 | Helper `_redeem_master_code_apply` invocável se ACL falhar no Hosted | CRÍTICO (se confirmado) | Depende ACL real | **Confirmar Hosted** |
| R10 | `pilot`/`courtesy` usam `payment_status = active` (≠ paid) | MÉDIO (semântica) | 027 L177–182 + `is_company_payment_allowed` inclui `active` | Após 027 |

---

## E. Privilégios e segurança das RPCs

| Função | DEFINER | search_path (repo) | GRANT explícito no repo |
|--------|---------|-------------------|-------------------------|
| `redeem_master_code` | Sim (023b/027) | `pg_catalog, public` (027) | 023b: REVOKE PUBLIC/anon; GRANT `authenticated` |
| `_redeem_master_code_apply` | Sim | `pg_catalog, public` | REVOKE PUBLIC, anon, authenticated (027) |
| `provision_company_for_platform_super_admin` | Sim | `pg_catalog, public` | 026: REVOKE PUBLIC/anon; GRANT `authenticated` |

**027 não reemite** GRANT/REVOKE de `redeem_master_code` — em PostgreSQL, `CREATE OR REPLACE` **preserva** ACLs existentes (comportamento esperado).

**Ponto Hosted a confirmar:** privilégios **efetivos** herdados de `PUBLIC` no papel `authenticated` e existência de grants em `_redeem_master_code_apply` (não deve haver).

---

## F. Segurança do claim (checklist 1–15)

| # | Pergunta | 027 (repo) | 023b / Hosted atual |
|---|----------|------------|---------------------|
| 1 | Só `auth.uid()`? | Sim | Sim |
| 2 | E-mail de `auth.users`? | Sim | Sim |
| 3 | E-mail confirmado obrigatório? | **Não** | **Não** |
| 4 | Case-insensitive? | Sim | Sim |
| 5 | Código validado no servidor? | Sim | Sim |
| 6 | Código sozinho apropria? | **Não** (exige e-mail) | **Não** |
| 7 | Bloqueio outro `owner_id`? | **Sim** | **Parcial** (ver C.2) |
| 8 | Idempotência `already_owner`? | Sim | Parcial (`owner_id = uid`) |
| 9 | `FOR UPDATE` na empresa? | Sim | Sim |
| 10 | Transação atômica? | Sim (função + lock) | Sim |
| 11 | Membership sem duplicar? | `ON CONFLICT unique_company_membership_user` | Igual |
| 12 | Conflito memberships? | Upsert para `owner`; licença aluno em outra empresa não tratada | Igual |
| 13 | Tentativas repetidas? | Sem rate limit | Sem rate limit |
| 14 | Anti-enumeração? | `invalid_code` unificado; `email_mismatch` após match empresa | EXCEPTION pode vazar tipo de erro no transporte |
| 15 | Código em logs? | Serviço não loga código; logger dev-only (`utils/logger.ts`) | Igual |

---

## G. Segurança do provisionamento Super Admin

| # | Verificação | Resultado |
|---|-------------|-----------|
| 1 | Autorização no backend | Sim (`platform_super_admin`) |
| 2 | `authenticated` comum chama RPC? | Pode **invocar**; retorna `unauthorized` sem papel |
| 3 | Frontend força `paid`? | UI 046 default `pending_payment`; **Hosted 026** ainda aceita `payment_status` legado no JSON se enviado |
| 4 | `commercial_kind` validado servidor | Sim na 027; **ausente na 026** |
| 5 | Limites `validity_days` | 1–1095 na 027 |
| 6 | Atomicidade academia + códigos | Sim (single INSERT + funções alocação) |
| 7 | Unicidade join | `allocate_unique_join_code_from_name` + índice único (026) |
| 8 | Concorrência | Advisory lock no slug (026) |
| 9 | Super Admin na academia | Não — só cria `companies` |
| 10 | Auditoria | `join_code_events`; metadado em `address` |

---

## H. Impacto multi-academia (matriz)

**Cenário:** usuário aluno na Academia A; depois claim owner na Academia B.

| Artefato | Comportamento evidenciado | Academia A intacta? |
|----------|---------------------------|---------------------|
| `company_licenses` (aluno A) | Não alterado pelo claim master | **Provável sim** (sem DELETE no claim) |
| `company_memberships` | Upsert **(company B, user)** role `owner` | Membership em A se existir **permanece** (UNIQUE por par company_id+user_id) |
| `users.gym_id` / `academy_id` | **Sobrescritos** com B | Campo único aponta para B |
| `users.tenant_role` | `admin_academy` | Pode **mascarar** papel de aluno no perfil legacy |
| `getCompanyByUserId` | Uma empresa (`owner_id` ou 1º membership owner) | **Ambíguo** se múltiplas ownerships |
| `ActiveCompanyContext` / RPC 025 links | Paralelo moderno | Depende refresh; não auditado em profundidade nesta fase |
| Telas usando só `user.gymId` | Dezenas de referências no repo | Podem operar no tenant B **errado** para contexto aluno A |

**Conclusão:** arquitetura multi-vínculo **parcial**; claim reforça modelo **legado mono-`gym_id`**. Risco **ALTO** para híbridos aluno+dono em empresas diferentes.

---

## I. Consistência comercial

| `commercial_kind` (027) | `payment_status` | Default dias | Alunos (`is_company_payment_allowed`) |
|-------------------------|------------------|--------------|--------------------------------------|
| `pending_payment` | `pending` | 90 | **Bloqueado** |
| `paid_confirmed` | `paid` | 365 | Permitido |
| `trial` | `trialing` | 14 | Permitido |
| `pilot` | `active` | 60 | Permitido (`active` ∈ allowed) |
| `courtesy` | `active` | 30 | Permitido |

- `trial_ends_at` em `companies`: **não** usado na 027 (não encontrado no fluxo provision/claim).
- `expires_at` / `next_billing_date`: mesmo instante `NOW() + validity_days`.
- Expiração bloqueia **claim** e **join** (026 preview/redeem + 027 claim).
- **`active` ≠ pagamento confirmado** — pilot/courtesy autorizam join sem `paid`.
- Kind comercial: **metadata** `address.platform_commercial_kind`, não coluna SQL tipada.
- **Cakto/Stripe:** nenhuma alteração nos webhooks na Fase 046 (anti-regressão por ausência de diff).

**Hosted hoje (documentado):** provision 026 → risco de academias cadastradas como `paid` independentemente da UI 046.

---

## J. Anti-regressão

| Área | Evidência |
|------|-----------|
| `preview_company_join_code` / `redeem_company_join_code` | Não modificados na 027 |
| `AcademyJoinCodeAdmin` / `#/academy-join` | Intocados na 046 |
| Cupons Fase 042 | `promotionalRemoved.test.ts` existe; claim não reintroduz serviços promocionais |
| Cakto / Stripe | Sem mudanças em `cakto-webhook` na 046 |
| Vagas | `max_licenses` + redeem join inalterados na 027 |
| RLS | Sem novas policies na 027 |

---

## K. Testes existentes e lacunas

**Existentes (PASS em execuções anteriores documentadas na 046):**  
`claimAcademyService` (sucesso, email_mismatch, already_owner, not_authenticated), `platformProvisionService`, `joinCodeService`, `promotionalRemoved`.

**Lacunas (sem teste automatizado no repo):**

| Cenário | Coberto? |
|---------|----------|
| E-mail não confirmado | Não (e RPC não exige) |
| Código inválido via EXCEPTION (023b) | Não |
| `owner_already_claimed` | Não |
| Dois claims concorrentes | Não (SQL/integration) |
| Usuário aluno A + claim B + `gym_id` | Não |
| Provision sem Super Admin | Não (RPC integration) |
| `validity_days` fora dos limites | Não |
| `pending_payment` bloqueia join | Parcial em outros testes de subscription |
| Pilot/courtesy vs paid semantics | Não |
| Regressão Cakto/Stripe E2E | Não |

---

## L. Consultas READ-ONLY para validação Hosted

> **Não executar nesta fase.** Rodar em staging/SQL Editor quando autorizado.

### L.1 Assinatura e DEFINER das RPCs

```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS security_definer,
  pg_get_function_result(p.oid) AS result_type,
  pg_catalog.array_to_string(p.proconfig, ', ') AS config
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    'provision_company_for_platform_super_admin'
  )
ORDER BY 1, 2;
```

### L.2 ACL efetiva (incl. PUBLIC)

```sql
SELECT
  routine_name,
  grantee,
  privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    'provision_company_for_platform_super_admin'
  )
ORDER BY routine_name, grantee;
```

### L.3 Corpo resumido (detectar 023b vs 027)

```sql
SELECT proname, LEFT(pg_get_functiondef(oid), 400) AS head
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname = 'redeem_master_code';
-- 027: retorna jsonb_build_object; menciona owner_already_claimed
-- 023b: RAISE EXCEPTION 'invalid_master_code'
```

### L.4 Existência do helper

```sql
SELECT COUNT(*) AS helper_exists
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname = '_redeem_master_code_apply';
-- Esperado após 027: 1
```

### L.5 Estrutura `companies` / memberships

```sql
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'companies'
  AND column_name IN (
    'owner_id', 'email', 'master_code', 'join_code',
    'payment_status', 'expires_at', 'next_billing_date', 'address'
  )
ORDER BY column_name;

SELECT conname, pg_get_constraintdef(oid)
FROM pg_constraint
WHERE conrelid = 'public.company_memberships'::regclass
  AND conname LIKE '%unique%';
```

### L.6 RLS memberships (amostra)

```sql
SELECT polname, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('company_memberships', 'companies')
ORDER BY tablename, polname;
```

### L.7 Compatibilidade pós-026 pré-027

```sql
SELECT proname
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname IN (
    'allocate_unique_join_code_from_name',
    'join_code_input_valid',
    'current_user_has_platform_role'
  );
```

---

## M. Correções recomendadas (não implementadas nesta fase)

### Prioridade P0 (antes ou junto do apply 027 em produção)

1. **Aplicar 027** em staging e validar L.1–L.4 (helper sem EXECUTE cliente).
2. **Playbook comercial:** após 027, reprovisionar política; academias já criadas com 026 `paid`/30d — revisão manual (fora desta fase).
3. **Confirmar** que UI 046 não opera contra 023b em produção sem 027 (mensagens de erro / `owner_already_claimed`).

### Prioridade P1 (fase corretiva futura)

4. Exigir `email_confirmed_at IS NOT NULL` em `redeem_master_code`.
5. Rate limit de tentativas master (reutilizar padrão `log_join_code_attempt` / janela).
6. Multi-academia: deixar de sobrescrever `gym_id` cegamente ou sincronizar com `get_user_company_links` / tenant ativo.
7. Remover `detail: SQLERRM` de respostas `provision_failed` em produção.
8. Testes de integração SQL para concorrência de claim e `owner_already_claimed`.

### Prioridade P2

9. Coluna estruturada `commercial_kind` em `companies` (além de JSONB).
10. `getCompanyByUserId` multi-empresa ou deprecação documentada.
11. Alinhar textos legados (`PremiumPage`, e-mail Cakto) master vs join.

---

## N. Veredito final

**APROVADA COM RESSALVAS** para **preparação da migration 027** no Supabase Hosted.

**Fundamentação:**

- A 027 melhora substantivamente o claim face à 023b (JSONB, `owner_already_claimed`, auditoria, provisionamento comercial).
- O repositório 046 está **coerente** com a 027, mas **desalinhado** do Hosted que tem **026 sem 027** (comportamento de provisionamento e corpo de `redeem_master_code`).
- Riscos **ALTO** remanescentes (`gym_id`, semântica `active`, provision 026 em produção) não bloqueiam o **prepare/apply da 027 em staging**, mas **bloqueiam confiança operacional plena** até staging + ressalvas P0/P1.

**Não é APROVADA cega** — **não é BLOQUEADA** para preparação da 027, desde que apply seja precedido de consultas L.* e testes manuais de claim/provision/join.

---

## Declarações

1. **Evidências:** analisadas somente no repositório local (arquivos listados na seção B).  
2. **Hosted:** estado 026 aplicada / 027 ausente conforme informação do responsável; **não verificado** por SQL nesta fase.  
3. **Confirmação pendente no Hosted:** ACL do helper, versão real de `redeem_master_code`, grants efetivos.  
4. **Nenhuma** correção de código, migration, teste ou dado foi executada nesta fase 046.1.

---

**Aguardando autorização para apply da 027 e/ou fase corretiva P1.**