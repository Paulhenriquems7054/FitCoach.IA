# FASE 046.5 — Auditoria READ-ONLY de prontidão para staging

**Projeto:** FitCoach.IA  
**Tipo:** auditoria **READ-ONLY** (repositório local; sem SQL remoto)  
**Data:** 2025-12-03  
**Pacote:** migrations **027**, **028**, **029** (sequência após **026** informada no Hosted)

Nenhum arquivo do repositório foi alterado nesta fase **exceto** este relatório. Nenhuma consulta foi executada no Hosted.

---

## 1. Resumo executivo

O pacote **026 → 027 → 028 → 029** está **coerente no repositório** para substituir o comportamento legado de claim/provision (pós-026) pelo modelo Fase 046 com hardening 046.4. A migration **029 é obrigatória**: sem ela, o estado efetivo permanece o da **028** (TOCTOU, enumeração RPC, regras de membership `admin` antigas).

**Corpo efetivo esperado após apply completo:**

| Função | Fonte final |
|--------|-------------|
| `redeem_master_code(TEXT)` | **029** (lock + `master_pending` + anti-enumeração) |
| `_redeem_master_code_apply` | **029** (preservação profissional) |
| `_master_claim_reserve_attempt` | **029** |
| `purge_master_claim_attempts` | **029** |
| `provision_company_for_platform_super_admin(JSONB)` | **027** ou **029** (equivalente sem `SQLERRM`) |
| `master_claim_attempts` (tabela) | **028** + índice **029** |

**Cakto, Stripe e webhooks:** nenhuma referência nas migrations 027–029 (grep vazio).

**Veredito:** **APROVADA COM RESSALVAS PARA STAGING** — autorizar apply do pacote **027+028+029** em staging com checklist pós-apply e scripts SQL desta fase. **Ressalvas** documentadas na §6 (ACL pós-deploy, purge sem checagem interna de caller, RLS ausente na tabela de tentativas, função órfã `log_master_claim_attempt`, contagem extra em bloqueio `rate_limited`, política um `owner_id` por usuário, dependência de deploy frontend alinhado).

**Não** considerar pronto para produção sem execução dos testes de staging e aceite das ressalvas.

---

## 2. Arquivos e funções analisados

| Artefato | Escopo |
|----------|--------|
| `supabase/migrations/027_owner_claim_and_provision_commercial.sql` | `redeem_master_code`, `_redeem_master_code_apply`, `provision_company_for_platform_super_admin` |
| `supabase/migrations/028_master_claim_p1_hardening.sql` | `master_claim_attempts`, `log_master_claim_attempt`, `master_claim_rate_limited`, `master_claim_company_rate_limited`, corpos substituídos pela 029 |
| `supabase/migrations/029_master_claim_staging_hardening.sql` | Provision reforço, purge, reserve, apply/redeem finais |
| `supabase/migrations/026_platform_provision_company_join_slug.sql` | Dependências: `allocate_unique_join_code_from_name`, `join_code_events`, provision/rotate Super Admin |
| `supabase/migrations/023b_redeem_master_owner_only.sql` | ACL herdada `GRANT EXECUTE redeem_master_code TO authenticated` |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Ordem 21–23 |
| `services/claimAcademyService.ts` | Mapeamento RPC → UI |
| `services/platformProvisionService.ts` | Provision; ignora `detail` |
| `pages/ClaimAcademyPage.tsx` | UX claim |
| `pages/PlatformProvisionCompanyPage.tsx` | UX provision (`mapProvisionError`) |

---

## 3. Evidências por tema

### 3.1 Ordem e dependências

| Ordem | Migration | Dependências explícitas (repo) |
|-------|-----------|--------------------------------|
| 20 | 026 | `companies`, `join_code_*`, `current_user_has_platform_role` (017), `generate_master_code` (011+) |
| 21 | 027 | 022/023b/026; `join_code_events`; `unique_company_membership_user`; `auth.users` |
| 22 | 028 | 027; `company_licenses`; `company_memberships` |
| 23 | 029 | 028 (`master_claim_attempts`); mesmas deps de claim/provision |

`MIGRATIONS_BILLING_ORDER.md` registra **027 → 028 → 029** após 026 — **alinhado**.

**Risco de apply parcial:**

| Estado | Efeito |
|--------|--------|
| Só 027 | Sem rate limit / sem e-mail confirmado (028) |
| 027+028 sem 029 | TOCTOU; enumeração RPC; bloqueio `admin` em outra empresa |
| 029 sem 028 | **Falha** — `CREATE INDEX` / funções referenciam `master_claim_attempts` inexistente |

**Idempotência:** `CREATE OR REPLACE` em funções; `CREATE TABLE IF NOT EXISTS` / `CREATE INDEX IF NOT EXISTS` na 028/029. Reexecução do mesmo arquivo é segura; **não** reexecutar 028 após 029 esperando manter 046.4 (029 sobrescreve corpos).

**Assinaturas RPC (compatível com app):**

- `redeem_master_code(p_code TEXT)` → `JSONB` (desde 027; mantido em 029).
- `provision_company_for_platform_super_admin(p_payload JSONB)` → `JSONB` (inalterado).

### 3.2 Segurança — SECURITY, search_path, ACL

| Objeto | DEFINER | search_path | GRANT cliente (repo) |
|--------|---------|-------------|----------------------|
| `redeem_master_code` | Sim | `pg_catalog, public` | **authenticated** (herdado 023b; 027/028/029 não reemitem) |
| `_redeem_master_code_apply` | Sim | seguro | **REVOKE** PUBLIC/anon/authenticated (027/028) |
| `_master_claim_reserve_attempt` | Sim | seguro | **REVOKE** PUBLIC/anon/authenticated (029) |
| `log_master_claim_attempt` | Sim | seguro | **REVOKE** (028); **órfã** após 029 (redeem não chama) |
| `master_claim_rate_limited` / `company_*` | Sim | seguro | **REVOKE** (028); re-revoke 029 L517–521 |
| `purge_master_claim_attempts` | Sim | seguro | **REVOKE** anon/authenticated; **GRANT service_role** (029 L214–216) |
| `provision_company_*` | Sim | seguro | **authenticated** (herdado 026) |

**Owner:** não fixado nas migrations (padrão Supabase: owner do migrator, tipicamente `postgres`) — **confirmar em staging** (critério §9).

**`master_claim_attempts`:**

- **RLS / FORCE RLS:** **não** habilitado (028 L9–25) — mesmo padrão que `join_code_attempts` (022).
- **GRANT tabela:** `REVOKE ALL` PUBLIC, anon, authenticated (028 L24–25).
- **PostgREST:** sem SELECT/INSERT para `authenticated` → sem exposição direta ao frontend.
- **Índices:** `(actor_user_id, created_at)`, `(actor_user_id, company_id, created_at)` parcial, `created_at` (029 L175–176).

### 3.3 Rate limit — algoritmo real (029)

**Evidência:** `029` `redeem_master_code` L398–409, L437–445; `_master_claim_reserve_attempt` L245–270.

1. **`pg_advisory_xact_lock(424601, hashtext(uid::text))`** no início de `redeem_master_code` (L398) — serializa RPCs concorrentes **do mesmo usuário** (inclui tentativas em academias diferentes).
2. `_master_claim_reserve_attempt` reinvoca o mesmo lock (L245) — reentrante na mesma transação.
3. Checagem global: `COUNT(*) >= 15` na janela 15 min; se falha → retorno `rate_limited` **sem** `master_pending` (L400–405) + `INSERT` adicional `master_rate_limited` (L402–403).
4. Se OK → **`INSERT master_pending`** (L407–409) — reserva slot na contagem global imediata.
5. Após `FOR UPDATE` da empresa: segunda reserva com `p_company_id = comp.id`, `p_exclude_attempt_id = v_attempt_id` (L437) — **exclui** a linha corrente da contagem por academia; `company_id` ainda NULL na linha até L445.
6. Falhas atualizam `outcome` na mesma linha (`UPDATE ... WHERE id = v_attempt_id`) — **não** há DELETE/rollback da reserva; tentativa permanece na janela (**comportamento desejado** anti-bruteforce).
7. `master_pending` **entra** no `COUNT` global e, após `company_id` setado, no bucket por academia.

**Concorrência mesmo usuário, academias diferentes:** lock único por `uid` impede paralelismo; cada RPC consome no máximo um slot global. Teto **15** não é contornado alternando `master_code`/empresas.

**Caminhos de contorno analisados:**

| Vetor | Conclusão |
|-------|-----------|
| Chamada direta à RPC | Limites no DEFINER |
| Múltiplos códigos válidos | Teto global 15 |
| Só códigos inválidos | Só contagem global (sem bucket empresa até código válido) |
| `not_authenticated` | Sem registro (L394–396) |
| Frontend | Não implementa contagem |

**Ressalva:** bloqueio inicial `rate_limited` pode inserir linha **extra** além das 15 “úteis” (L401–403) — audit trail, não enfraquece bloqueio.

### 3.4 Retenção — `purge_master_claim_attempts` (029 L181–219)

| Item | Evidência |
|------|-----------|
| Defaults | `p_older_than_days = 90`, `p_safety_margin_minutes = 20` |
| Corte | `created_at < NOW() - days` **e** `< NOW() - safety_margin` |
| Lotes | `DELETE` único (sem LIMIT); repetível |
| Cron | **Não** criado na 029 |
| Autorização | Só `GRANT EXECUTE` **service_role** |
| Checagem interna | **Ausente** (`auth.role()` não verificado no corpo) — defesa = ACL apenas |

Margem 20 min > janela 15 min de rate limit — registros ainda relevantes para contagem **não** são apagados pelo purge com defaults.

### 3.5 Papéis e ownership (`_redeem_master_code_apply` 029 L289–320; `redeem` L475–484)

| Cenário | Comportamento efetivo (029) |
|---------|-------------------------------|
| Aluno ativo em outra academia | `v_preserve_legacy` → mantém ponteiros `users` se ≠ empresa claimada |
| PT tenant (`tenant_role` personal*) | Preserva |
| PT/professor/admin **membership** em outra empresa | Preserva (membership `instructor`/`personal_trainer`/`admin`) |
| Admin staff outra academia, **sem** ser `owner_id` elsewhere | **Pode** claim se e-mail bater |
| Já `owner_id` de outra empresa ativa | `master_owns_other_company` → cliente `invalid_code` |
| Já owner da mesma academia | `already_owner` + apply idempotente |
| Outro `owner_id` na academia | `master_owner_taken` → `invalid_code` |
| Sucesso | `company_memberships.role = owner` na claimada; upsert não remove staff noutras empresas |

**Não coberto:** `student_academy_links` (legado 013) fora do SQL — invariável desde 046.2.

### 3.6 Anti-enumeração e frontend

**RPC 029:** falhas sensíveis retornam `error: 'invalid_code'` (variável `generic` L392); exceções idem (L505–510). Públicos distintos: `not_authenticated`, `rate_limited`, sucesso / `already_owner`.

**`claimAcademyService.ts`:** `normalizeRpcError` (L45–59) mapeia demais códigos legados para `invalid_code`; `mapClaimAcademyError` (L40–42) usa mensagem genérica única para negações.

**`ClaimAcademyPage.tsx`:** usa `mapClaimAcademyError`; não loga código; sucesso mostra `companyName` (**após** autorização).

**Provision:** `027`/`029` sem `detail` em `provision_failed` (027 L285–286; 029 L164–165). `platformProvisionService.ts` L85–93 ignora `detail` se presente. `mapProvisionError` sem vazamento SQL.

**Ressalva UX:** texto da página menciona “mesma conta cujo e-mail foi cadastrado” (ClaimAcademyPage L100–101) — dica de produto, não enumeração RPC.

### 3.7 Provisionamento comercial (027/029)

- Super Admin: `current_user_has_platform_role('platform_super_admin')` (027/029 L36–37).
- Default `commercial_kind`: `pending_payment` (L22/L143).
- Whitelist kinds; `validity_days` 1–1095.
- `duplicate_email` **sem** `company_id` (027 L199–200; 029 L78–79).
- Sucesso Super Admin ainda retorna `master_code`/`join_code` — **intencional** para entrega ao cliente B2B.

---

## 4. Matriz de riscos

| ID | Risco | Nível | Mitigação no repo | Residual staging |
|----|--------|-------|-------------------|------------------|
| R1 | Apply 028 sem 029 | ALTO | Documentação ordem | Operacional |
| R2 | Hosted só 026 vs frontend 046 | ALTO | Apply 027–029 | Até migração |
| R3 | ACL efetiva ≠ repo (PUBLIC inherit) | MÉDIO–ALTO | Scripts §8 T6 | **Verificar pós-apply** |
| R4 | `purge` só por GRANT, sem guard no corpo | BAIXO–MÉDIO | GRANT service_role | Grant indevido |
| R5 | Sem RLS em `master_claim_attempts` | BAIXO | REVOKE tabela | Modelo privilegio |
| R6 | `log_master_claim_attempt` órfã | BAIXO | Revogada | Dead code |
| R7 | Um `owner_id` por usuário | MÉDIO (produto) | Regra 029 | Multi-CNPJ |
| R8 | UI legacy `user.gymId` híbrido | MÉDIO | `ActiveCompanyContext` | Telas antigas |
| R9 | Linhas `rate_limited` > 15 na janela | BAIXO | Auditoria | Aceitável |
| R10 | `use_join_code` ainda mapeado no app | BAIXO | RPC 029 não emite | Código morto pós-027 |

---

## 5. Problemas encontrados (não bloqueantes para staging)

1. **029 não reaplica `REVOKE` em `_redeem_master_code_apply`** — depende de ACL preservada por `REPLACE` (comportamento PostgreSQL padrão); **confirmar** que `authenticated` não ganhou EXECUTE.
2. **`log_master_claim_attempt`** permanece no catálogo sem uso na 029 — superfície mínima (revogada).
3. **Purge** sem validação `current_setting('role')` ou `auth.role()` — aceitável se ACL staging for validada.
4. **`claim_failed`** no tipo TS ainda existe mas RPC 029 retorna `invalid_code` em exceções — frontend já unifica.
5. **029 L517–521** revoga funções criadas na 028; se alguém reaplicar só 028 após 029, regressão possível — **proibido** na runbook.

Nenhum problema **REPROVA** o pacote para staging se a sequência completa e o checklist forem seguidos.

---

## 6. Dependências entre migrations (diagrama)

```mermaid
flowchart LR
  M026[026 join + provision slug]
  M027[027 claim JSONB + commercial]
  M028[028 master_claim_attempts + P1]
  M029[029 transactional + anti-enum]

  M026 --> M027
  M027 --> M028
  M028 --> M029
```

**Rollback pragmático:** backup pré-migração; ou restaurar definições 023b/026 manualmente e `DROP` objetos 028/029.

---

## 7. Plano de testes de staging (scripts não executados)

### Convenções

- Usar projeto **staging** dedicado.
- Criar usuários Auth de teste (`+staging046@...`) e empresas com prefixo `STG046_`.
- **Não** usar clientes reais.
- Limpeza: deletar linhas de teste por `company_id` / `actor_user_id` de teste ou rollback de transação quando script rodar em bloco `BEGIN…ROLLBACK`.

---

### T1 — Bruteforce global (15 + bloqueio)

**Pré:** usuário Auth `U1` confirmado; sem tentativas recentes em `master_claim_attempts`.

**Execução:** 16 chamadas `SELECT redeem_master_code('XXXX')` como `U1` (código inválido).

**Esperado:** primeiras 15 retornam `{"ok":false,"error":"invalid_code"}` ou mix com `rate_limited`; a partir da 16ª predominância `rate_limited`. `COUNT(*)` por `U1` na janela 15 min ≥ 15.

**Limpeza:** `DELETE FROM master_claim_attempts WHERE actor_user_id = '<U1>';`

---

### T2 — Limite por academia (8)

**Pré:** provisionar empresa `C1` com master conhecido (Super Admin); `U2` e-mail **não** bate com `companies.email`.

**Execução:** 9× `redeem_master_code(codigo_C1)` autenticado como `U2`.

**Esperado:** após 8 tentativas com `company_id = C1` na tabela, nona retorna `rate_limited`. Cliente nunca recebe `email_mismatch`.

**Limpeza:** apagar tentativas `U2` e empresa teste.

---

### T3 — Concorrência mesmo usuário, duas academias

**Pré:** empresas `C1`, `C2` não claimadas; e-mails alinhados a contas `U1a`, `U1b` **ou** mesma conta se política permitir teste sequencial paralelo via duas sessões JWT do **mesmo** `uid` com códigos válidos alternados.

**Execução:** duas sessões simultâneas (duas ferramentas) chamando `redeem_master_code` alternando `C1`/`C2` (12+ pares).

**Esperado:** serialização (latência em série); total de linhas na janela ≤ 15 para slots `master_pending`+outcomes únicos; **não** > 15 claims processados com sucesso.

**Limpeza:** remover tentativas e reverter `owner_id` das empresas teste.

---

### T4 — Falha após `master_pending`

**Pré:** `U3` confirmado; código inválido.

**Execução:** uma RPC; consultar `master_claim_attempts` onde `outcome` evolui de `master_pending` para `master_invalid_code`.

**Esperado:** uma linha; transação commitada; sem linha órfã `master_pending` ao final.

**Limpeza:** delete attempts `U3`.

---

### T5 — Concorrência no limite por academia

**Pré:** 7 tentativas pré-carregadas para (`U4`, `C1`) na janela (inserção controlada como service_role **somente em staging** ou 7 RPCs).

**Execução:** 2 RPCs paralelas válidas (mesmo código, e-mail errado) como `U4`.

**Esperado:** no máximo **uma** nova linha com `company_id = C1` antes de `rate_limited`; total por (`U4`,`C1`) ≤ 8.

**Limpeza:** delete attempts teste.

---

### T6 — ACLs e RLS (READ-ONLY pós-migração)

```sql
-- T6a — Funções críticas existem
SELECT proname, pg_get_function_identity_arguments(oid) AS args
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND proname IN (
    'redeem_master_code',
    '_master_claim_reserve_attempt',
    '_redeem_master_code_apply',
    'purge_master_claim_attempts',
    'provision_company_for_platform_super_admin'
  )
ORDER BY 1;

-- T6b — redeem: authenticated SIM; helpers NÃO
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'redeem_master_code',
    '_master_claim_reserve_attempt',
    '_redeem_master_code_apply',
    'purge_master_claim_attempts',
    'log_master_claim_attempt'
  )
ORDER BY 1, 2;

-- T6c — purge só service_role
SELECT grantee FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'purge_master_claim_attempts'
  AND privilege_type = 'EXECUTE';

-- T6d — tabela tentativas sem privilégio authenticated
SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'master_claim_attempts';

-- T6e — RLS
SELECT relname, relrowsecurity, relforcerowsecurity
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND relname = 'master_claim_attempts';

-- T6f — provision sem SQLERRM no corpo
SELECT pg_get_functiondef(p.oid) LIKE '%SQLERRM%' AS has_sqlerrm
FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'provision_company_for_platform_super_admin';
```

**Esperado:** T6b `redeem_master_code` → `authenticated`; helpers e purge **sem** authenticated; T6c apenas `service_role` (e possivelmente owner interno); T6d sem `authenticated`; T6f `has_sqlerrm = false`.

---

### T7 — Perfil híbrido PT + claim

**Pré:** `U5` com `tenant_role = 'personal_trainer'` ou membership `personal_trainer` em `C_staff`; provisionar `C_new` com e-mail de `U5`.

**Execução:** claim bem-sucedido em `C_new`.

**Esperado:** `users.gym_id` (ou ponteiro anterior) **preservado** se `v_preserve_legacy`; membership `owner` em `C_new`; membership staff em `C_staff` intacta.

**Limpeza:** reverter empresas/usuários teste.

---

### T8 — Purge repetido

**Pré:** inserir linha `master_claim_attempts` com `created_at = NOW() - interval '100 days'` (service_role, staging).

**Execução:** `SELECT purge_master_claim_attempts(90, 20);` duas vezes.

**Esperado:** primeira retorna ≥ 1; segunda retorna 0; linhas com `created_at` nos últimos 20 min intactas.

**Limpeza:** n/a.

---

### T9 — Provision `pending_payment`

**Pré:** Super Admin de teste.

**Execução:** RPC com `commercial_kind` omitido.

**Esperado:** `payment_status = 'pending'`; `address->>'platform_commercial_kind' = 'pending_payment'`; sem campo `detail` em falha simulada.

---

### T10 — Join code regressão (smoke)

**Execução:** `preview_company_join_code` / `redeem_company_join_code` inalterados (T6a não lista alteração; smoke manual com aluno teste).

**Esperado:** comportamento idêntico ao pré-027–029 para join.

---

## 8. Critérios objetivos de aprovação staging

| # | Critério | Obrigatório |
|---|----------|-------------|
| C1 | Migrations **027, 028, 029** aplicadas em ordem após **026** | Sim |
| C2 | T6 (ACL/RLS) **100%** conforme esperado | Sim |
| C3 | T1 e T2 passam | Sim |
| C4 | T3 ou evidência de serialização por lock (latência + contagem) | Sim |
| C5 | T7 híbrido PT/aluno conforme política 046.4 | Sim |
| C6 | T8 purge | Sim |
| C7 | T9 provision comercial | Sim |
| C8 | Frontend deploy alinhado (commit que contém `claimAcademyService` 046.4) | Sim |
| C9 | Smoke T10 join | Sim |

Falha em **C1, C2, C3, C6, C7** → **não** promover para produção.

---

## 9. Veredito final

### **APROVADA COM RESSALVAS PARA STAGING**

O pacote **027 + 028 + 029** reflete o hardening 046.4 no repositório, com rate limit transacional, anti-enumeração, retenção e provision sem vazamento SQL, sem alteração de billing/webhooks. As ressalvas (ACL pós-apply, purge só por GRANT, ausência de RLS na tabela de tentativas, política de ownership único, sincronização deploy/DB) devem ser tratadas na **runbook de apply** e no checklist §8.

**Não** equivale a aprovação para **produção**.

**Fase 047 não iniciada.**

*Fim do relatório FASE 046.5 — aguardando avaliação.*