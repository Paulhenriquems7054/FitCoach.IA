# FASE 046.6 — Correção de ACL e revisão final do pacote de staging

**Projeto:** FitCoach.IA  
**Data:** 2025-12-03  
**Referências:** 046.3, 046.4, 046.5  
**Escopo:** reforço de ACL na migration **029** (somente); auditoria READ-ONLY complementar; roteiro de testes revisado

Nenhuma migration foi aplicada no Hosted. Fase 047 não iniciada.

---

## 1. Problema identificado

A auditoria **046.5** (R4) registrou que `purge_master_claim_attempts` dependia **apenas de GRANT/REVOKE declarados** no SQL, com risco se o papel **PUBLIC** mantivesse privilégios herdados após `CREATE OR REPLACE` em ambientes onde o padrão PostgreSQL concede EXECUTE a PUBLIC em funções novas.

**Estado anterior na 029 (046.4):**

- Já existia `REVOKE ALL ... FROM PUBLIC` na criação da função purge.
- `anon` e `authenticated` apareciam em **um único** comando `REVOKE ... FROM anon, authenticated` (válido, porém menos explícito para revisão).
- `_redeem_master_code_apply` era substituída pela 029 **sem** bloco `REVOKE` no mesmo arquivo (dependência de ACL preservada por `REPLACE`).
- Roteiro **T3** na 046.5 mencionava contas `U1a`/`U1b`, sugerindo dois usuários — inadequado para demonstrar lock por `auth.uid()`.

**Função órfã:** `log_master_claim_attempt` (028) permanece revogada ao cliente, mas sem reforço na 029 até esta fase.

---

## 2. Correção realizada

**Arquivo:** `supabase/migrations/029_master_claim_staging_hardening.sql` (único arquivo SQL alterado; **026–028 intocados**).

1. **Purge (primeiro bloco ACL):** `REVOKE ALL` separados para **PUBLIC**, **anon** e **authenticated**; `GRANT EXECUTE` **somente** `service_role`.
2. **Helpers:** `_master_claim_reserve_attempt` e funções legadas de rate limit — revokes separados anon/authenticated.
3. **Bloco FASE 046.6** (final da 029, idempotente): reexecuta ACL para:
   - `purge_master_claim_attempts`
   - `_master_claim_reserve_attempt`, `_redeem_master_code_apply`, `log_master_claim_attempt`
   - `master_claim_rate_limited`, `master_claim_company_rate_limited` (já revogadas acima; bloco 046.6 não as repete — permanecem com revokes da seção legado)
   - `redeem_master_code` — reafirma padrão 023b/021 (`PUBLIC`/`anon` revogados, `authenticated` EXECUTE)
   - `provision_company_for_platform_super_admin` — reafirma padrão 026
   - Tabela `master_claim_attempts` — reafirma REVOKE 028

**Não implementado (fora do escopo):** checagem `auth.role()` no corpo do purge; remoção de `log_master_claim_attempt`; alteração de lógica de claim/rate limit/ownership.

---

## 3. Assinatura e tipos — `purge_master_claim_attempts`

| Campo | Valor |
|--------|--------|
| Nome | `public.purge_master_claim_attempts` |
| Argumentos | `p_older_than_days INT DEFAULT 90`, `p_safety_margin_minutes INT DEFAULT 20` |
| Identidade PostgreSQL | `purge_master_claim_attempts(integer, integer)` |
| Retorno | `BIGINT` (linhas removidas pelo `DELETE`) |
| Linguagem | `plpgsql` |
| Segurança | `SECURITY DEFINER` |
| `search_path` | `pg_catalog, public` |

---

## 4. ACL completa das funções analisadas

Legenda **ACL esperada após 027+028+029** no repositório:

- **Pub** = papel PUBLIC  
- **An** = anon  
- **Auth** = authenticated  
- **SR** = service_role  
- **Own** = proprietário da função (tipicamente `postgres` no Supabase) — mantém todos os privilégios internos

| Função | Assinatura | DEFINER | search_path | Pub | An | Auth | SR | Origem ACL |
|--------|------------|---------|-------------|-----|-----|------|-----|------------|
| `redeem_master_code` | `(TEXT)` → JSONB | Sim | seguro | ❌ EXEC | ❌ | ✅ EXEC | * | 023b/021 + reforço **029 §046.6** |
| `_redeem_master_code_apply` | `(UUID, companies)` | Sim | seguro | ❌ | ❌ | ❌ | * | 027/028 + reforço **029 §046.6** |
| `_master_claim_reserve_attempt` | `(UUID, UUID, UUID)` | Sim | seguro | ❌ | ❌ | ❌ | * | 029 + reforço **029 §046.6** |
| `purge_master_claim_attempts` | `(INT, INT)` → BIGINT | Sim | seguro | ❌ | ❌ | ❌ | ✅ EXEC | 029 + duplo bloco **046.6** |
| `log_master_claim_attempt` | `(UUID, TEXT, UUID)` | Sim | seguro | ❌ | ❌ | ❌ | * | 028 + reforço **029 §046.6** |
| `master_claim_rate_limited` | `(UUID, INT, INT)` | Sim | seguro | ❌ | ❌ | ❌ | * | 028 + 029 revoke |
| `master_claim_company_rate_limited` | `(UUID, UUID, INT, INT)` | Sim | seguro | ❌ | ❌ | ❌ | * | 028 + 029 revoke |
| `provision_company_for_platform_super_admin` | `(JSONB)` → JSONB | Sim | seguro | ❌ | ❌ ✅ EXEC | * | 026 + reforço **029 §046.6** |

\* `service_role` no Supabase costuma bypassar RLS e invocar funções como superusuário de aplicação; **não** é alvo de `GRANT` explícito em `redeem`/helpers no repo. **Staging:** confirmar que nenhum helper tem EXECUTE para Auth (critério T6).

### `log_master_claim_attempt` — chamada pública?

- **PostgREST / JWT `authenticated`:** sem `GRANT EXECUTE` → **não invocável** pelo cliente.
- **RPC pública anon:** revogado.
- **Único uso no fluxo final:** nenhum (029 `redeem_master_code` não chama). Permanece **órfã** mas **não exposta**.

### Tabela `master_claim_attempts`

| Papél | SELECT/INSERT/… |
|-------|------------------|
| PUBLIC | ❌ REVOKE ALL (028 + 029 §046.6) |
| anon | ❌ |
| authenticated | ❌ |
| RLS | não habilitada (modelo por privilégio, alinhado a `join_code_attempts`) |

---

## 5. Revisão do T3 — concorrência mesmo `auth.uid()`, duas academias

**Objetivo:** provar serialização pelo advisory lock `hashtext(uid)` quando o **mesmo** usuário dispara RPCs paralelas contra **master codes** de empresas diferentes.

**Pré-condições:**

1. Staging com pacote 027–029 aplicado.
2. Um único usuário Auth `U_STG` (`email` confirmado).
3. Duas empresas provisionadas `C_A` e `C_B` (`owner_id` NULL), e-mails administrativos **iguais** ao de `U_STG` (para permitir claim válido).
4. Obter dois JWTs válidos para `U_STG` (dois clients/sessões: ex. curl + app, ou duas instâncias Postman) — **mesmo `sub` / `auth.uid()`**.
5. Zerar tentativas recentes: `DELETE FROM master_claim_attempts WHERE actor_user_id = '<uuid_U_STG>';` (com critério de ambiente de teste).

**Execução:**

1. Disparar **simultaneamente** (janela &lt; 100 ms):
   - Sessão 1: `redeem_master_code(master_C_A)`
   - Sessão 2: `redeem_master_code(master_C_B)`
2. Repetir o par 10× em sequência rápida (stress), total até 20 RPCs.

**Resultado esperado:**

- **Não** dois claims bem-sucedidos que violem política (no máximo uma empresa passa a `owner_id = U_STG` por rodada se e-mails batem; a segunda pode falhar em `invalid_code` ou sucesso sequencial após commit da primeira).
- Latência: uma RPC espera a outra (comportamento fila).
- `master_claim_attempts`: no máximo **15** linhas com outcomes distintos de somente `master_rate_limited` extra na janela de 15 min para slots úteis (`master_pending` → resultado final); total global na janela pode ser &gt; 15 se houver linhas extras `master_rate_limited` no bloqueio (ver T1).
- **Não** usar segundo usuário Auth neste teste.

**Limpeza:**

- Reverter `owner_id` em `C_A`/`C_B` ou apagar empresas `STG046_*`.
- `DELETE FROM master_claim_attempts WHERE actor_user_id = '<uuid_U_STG>';`
- Remover memberships/usuários de teste.

---

## 6. Revisão dos testes T1, T2, T4, T5, T8 e T6

### T1 — 15 tentativas + bloqueio

- **Slots úteis:** até **15** RPCs que inserem `master_pending` e terminam com outcome final (`master_invalid_code`, etc.).
- **16ª+ RPC útil:** bloqueada (`rate_limited`) **ou** apenas `INSERT` de auditoria `master_rate_limited` sem novo `master_pending` (caminho L400–405 da 029).
- **Métrica:** contar `WHERE actor_user_id = ? AND created_at > now() - interval '15 minutes' AND outcome IS DISTINCT FROM 'master_rate_limited'` ≤ 15; linhas `master_rate_limited` podem existir **adicionalmente**.
- **Cliente:** `invalid_code` ou `rate_limited` apenas.

### T2 — 8 por academia

- Código **válido**, e-mail **não** coincide → todas falham com `invalid_code` no cliente; `company_id` preenchido após resolver empresa.
- **9ª** tentativa na mesma `company_id` na janela: `rate_limited`.
- Contagem: `company_id = C1` e janela 15 min ≥ 8 → próxima bloqueada.

### T4 — `master_pending` → final

- Após RPC com código inválido: `SELECT outcome FROM master_claim_attempts WHERE actor_user_id = ? ORDER BY created_at DESC LIMIT 1` → **`master_invalid_code`**, **não** `master_pending`.
- Nenhuma linha permanece em `master_pending` após commit.

### T5 — concorrência no limite por academia

- Pré-carregar **7** linhas com `company_id = C1` na janela (via 7 RPCs ou insert controlado em staging).
- Duas RPCs paralelas (mesmo `U`, mesmo código válido, e-mail errado).
- **Esperado:** no máximo **1** nova linha com `company_id = C1` antes do bloqueio; na 8ª vaga total, uma sucesso de registro; na 9ª `rate_limited`. Serialização impede duas inserções além do teto **8**.

### T8 — purge repetido

- **Assinatura:** `purge_master_claim_attempts(integer, integer)` → `bigint`.
- Inserir registro com `created_at = now() - interval '100 days'` (service_role, staging).
- `SELECT purge_master_claim_attempts(90, 20);` → retorno **≥ 1**.
- Segunda chamada imediata → retorno **0**.
- Registro com `created_at` dentro dos últimos **20 minutos** permanece.

### T6 — ACL (revisado)

```sql
-- T6.1 — EXECUTE por função e grantee (inclui PUBLIC pseudo-role)
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS args,
  acl.grantee::regrole::text AS grantee,
  acl.privilege_type
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
CROSS JOIN LATERAL aclexplode(p.proacl) AS acl
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    '_master_claim_reserve_attempt',
    'purge_master_claim_attempts',
    'log_master_claim_attempt',
    'master_claim_rate_limited',
    'master_claim_company_rate_limited',
    'provision_company_for_platform_super_admin'
  )
ORDER BY 1, 3;

-- T6.2 — Owner das funções
SELECT p.proname, pg_get_userbyid(p.proowner) AS owner
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname = 'purge_master_claim_attempts';

-- T6.3 — purge: grantees com EXECUTE (deve listar só service_role + owner implícito)
SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name = 'purge_master_claim_attempts'
  AND privilege_type = 'EXECUTE'
ORDER BY grantee;

-- T6.4 — master_claim_attempts (tabela)
SELECT grantee, privilege_type
FROM information_schema.table_privileges
WHERE table_schema = 'public' AND table_name = 'master_claim_attempts'
ORDER BY grantee, privilege_type;

-- T6.5 — RLS (informativo; ausência OK se T6.4 sem authenticated)
SELECT relrowsecurity, relforcerowsecurity
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'master_claim_attempts';
```

**Esperado T6.3 (papéis de aplicação):** somente **`service_role`** com EXECUTE em `purge_master_claim_attempts`; **ausência** de `PUBLIC`, `anon`, `authenticated`.

---

## 7. Arquivos alterados

| Arquivo | Mudança |
|---------|---------|
| `supabase/migrations/029_master_claim_staging_hardening.sql` | ACL purge explícita + bloco idempotente 046.6 |
| `docs/audits/FASE_046_6_CORRECAO_ACL_REVISAO_FINAL_STAGING.md` | Este relatório |

**Não alterados:** 026, 027, 028, serviços, testes TS, Cakto/Stripe/webhooks.

---

## 8. Resultados de testes e build

| Suíte | Resultado |
|-------|-----------|
| `claimAcademyService.test.ts` | PASS |
| `masterClaimLegacyContext.test.ts` | PASS |
| `masterClaimRateLimit.test.ts` | PASS |
| `platformProvisionService.test.ts` | PASS |
| `joinCodeService.test.ts` | PASS |
| **Total** | **33** testes PASS |
| `npm run build` | PASS |

Testes `components/ui` / `React.act` não executados nesta fase (pré-existentes).

---

## 9. Riscos remanescentes

| Risco | Nível | Nota |
|-------|-------|------|
| ACL efetiva no staging ≠ repo (herança histórica) | MÉDIO | Mitigar com T6 pós-apply |
| `service_role` bypass em helpers | BAIXO | Aceito Supabase; não expor helpers via PostgREST |
| Função órfã `log_master_claim_attempt` | BAIXO | Revogada; documentada |
| Linhas extras `master_rate_limited` na janela | BAIXO | Audit only |
| Hosted ainda sem 027–029 | OPERACIONAL | Fora desta fase |
| UI legacy `gymId` | MÉDIO | Inalterado (escopo) |

---

## 10. Veredito final

### **APROVADA PARA STAGING**

O pacote **027 + 028 + 029** (com reforço **046.6** na 029) atende aos critérios de ACL para `purge_master_claim_attempts` e helpers, mantém lógica de negócio intacta e alinha o roteiro de testes (T3 com um único `auth.uid()`).

**Condição:** executar **T6** e amostra **T1/T3/T8** no ambiente de staging após apply; deploy frontend alinhado à 046.4.

**Não** aprova produção. **Nenhuma** migration declarada como aplicada no Hosted.

**Fase 047 não iniciada.** Aguardando avaliação.