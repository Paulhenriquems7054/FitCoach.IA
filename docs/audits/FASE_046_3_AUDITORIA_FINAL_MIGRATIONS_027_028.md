# FASE 046.3 — Auditoria final das migrations 027 e 028

**Projeto:** FitCoach.IA  
**Tipo:** auditoria **READ-ONLY** (repositório local; sem SQL remoto)  
**Data:** 2025-12-03  
**Estado informado:** Hosted com **026 aplicada**; **027 e 028 não aplicadas**

**Artefatos inspecionados:** `supabase/migrations/027_owner_claim_and_provision_commercial.sql`, `028_master_claim_p1_hardening.sql`, `026_platform_provision_company_join_slug.sql` (dependências), `023b_redeem_master_owner_only.sql`, `022_join_code_shared_adhesion.sql` (paridade rate limit), `services/claimAcademyService.ts`, testes em `services/__tests__/`, `docs/MIGRATIONS_BILLING_ORDER.md`.

Nenhum arquivo foi alterado nesta fase **exceto** este relatório. Nenhuma consulta foi executada no Hosted.

---

## 1. Resumo executivo

As migrations **027** e **028** formam um pacote coerente para fechar o gap entre o Hosted (026 + corpo legado de `redeem_master_code` ~023b) e o onboarding B2B da Fase 046:

- **027** substitui `redeem_master_code` por contrato JSONB, impede apropriação quando `owner_id` já existe, endurece o match de e-mail servidor vs `companies.email`, e substitui `provision_company_for_platform_super_admin` com `commercial_kind` / `validity_days` (default lógico `pending_payment`).
- **028** re-substitui `redeem_master_code` e `_redeem_master_code_apply` com: confirmação de e-mail (`email_confirmed_at`), rate limit dedicado (`master_claim_attempts`), preservação parcial de ponteiros legacy para híbrido **aluno em A + proprietário em B**, e bloqueio de segundo claim com membership `owner`/`admin` ativa em outra empresa.

A aplicação sequencial **026 → 027 → 028** é **tecnicamente necessária** para alinhar Postgres e UI (`#/claim-academy`, provision Master). Aplicar **só 027** sem **028** reintroduz os três P1 mitigados na 046.1. Aplicar **028** sem **027** atualiza o claim mas deixa provision comercial no padrão **paid/30d** da 026.

**Veredito final:** **APROVADA COM RESSALVAS PARA STAGING** — autorizar apply do par **027 + 028** em staging como **único pacote**, após plano de validação com as consultas READ-ONLY abaixo e com consciência de lacunas (enumeração controlada, TOCTOU do rate limit, papéis profissionais vs `users.gym_id`, crescimento de `master_claim_attempts`, testes de integração ausentes). **Não** considerar 027 pronta para produção sem **028** e smoke tests pós-apply.

---

## 2. Evidências por migration

### 2.1 Migration 027 (`027_owner_claim_and_provision_commercial.sql`)

| Objeto | Ação |
|--------|------|
| `public.redeem_master_code(TEXT)` | `CREATE OR REPLACE` → retorno `JSONB`, `search_path` seguro |
| `public._redeem_master_code_apply(UUID, companies)` | `CREATE OR REPLACE` + `REVOKE` PUBLIC/anon/authenticated |
| `public.provision_company_for_platform_super_admin(JSONB)` | `CREATE OR REPLACE` (substitui corpo 026) |
| Comentários | `COMMENT ON FUNCTION redeem_master_code`, provision |

**Claim (027):**

- `uid := auth.uid()`; ausência → `not_authenticated`.
- Normalização `upper(trim(p_code))`, mínimo 4 caracteres.
- `SELECT ... FROM companies WHERE master_code = v_norm AND status = 'active' **FOR UPDATE**`.
- Expirada → `academy_unavailable`.
- Idempotência: `owner_id = uid` → `already_owner` + `_redeem_master_code_apply`.
- Anti-apropriação: `owner_id` distinto → `owner_already_claimed` **antes** do match de e-mail.
- E-mail: `auth.users.email` vs `lower(trim(companies.email))` — **sem** `email_confirmed_at`.
- Sucesso: `UPDATE companies SET owner_id`, apply, `join_code_events` `master_owner_claim`.
- Não invalida `master_code` após claim.
- `EXCEPTION` → `claim_failed` (sem `SQLERRM` ao cliente).

**Apply (027):** sobrescreve `gym_id`, `academy_id`, `academias_id`, `gym_role = admin`, `tenant_role = admin_academy`, `is_gym_managed = true`; upsert `company_memberships` `owner`.

**Provision (027):**

- `current_user_has_platform_role('platform_super_admin')`.
- Campos obrigatórios: `name`, `email`, `plan_type`.
- `commercial_kind`: `paid_confirmed`, `pending_payment` (default se vazio), `trial`, `pilot`, `courtesy`; senão `invalid_commercial`.
- `validity_days`: 1–1095 após coalesce por kind.
- `payment_status`: mapeado (`paid`, `pending`, `trialing`, `active`) — distinção **pending_payment ≠ paid_confirmed** preservada.
- `expires_at` e `next_billing_date` := `NOW() + make_interval(days => v_days)` (mesmo instante lógico).
- Metadado comercial em `companies.address` → `platform_commercial_kind`, `provisioned_at`.
- `duplicate_email`, `unique_violation`, `provision_failed` com **`detail: SQLERRM`** (exposição ao caller Super Admin).

**GRANT:** 027 **não** reemite `GRANT EXECUTE` em `redeem_master_code`; `CREATE OR REPLACE` preserva ACL da **023b** (`GRANT authenticated`). Provision mantém ACL da **026** (`GRANT authenticated`).

### 2.2 Migration 028 (`028_master_claim_p1_hardening.sql`)

| Objeto | Ação |
|--------|------|
| `public.master_claim_attempts` | `CREATE TABLE IF NOT EXISTS` |
| Índices | `idx_master_claim_attempts_actor_time`, `idx_master_claim_attempts_actor_company_time` (parcial `company_id IS NOT NULL`) |
| `public.log_master_claim_attempt` | `SECURITY DEFINER`, `REVOKE` anon/authenticated |
| `public.master_claim_rate_limited` | global por usuário |
| `public.master_claim_company_rate_limited` | por (`user_id`, `company_id`) |
| `public._redeem_master_code_apply` | substitui corpo 027 (preservação legacy) |
| `public.redeem_master_code` | substitui corpo 027 (e-mail confirmado + rate limit + membership guard) |

**Limites documentados:** 15 / 15 min (usuário); 8 / 15 min (usuário + academia após lock).

---

## 3. Matriz de riscos (pós 027+028 local)

| ID | Risco | Nível | Mitigação atual | Residual |
|----|--------|-------|-----------------|----------|
| M1 | Apply 027 sem 028 no staging | ALTO | Processo: pacote único | Operacional |
| M2 | UI 046 + Hosted 023b (026 only) | ALTO | Apply 027+028 | Até apply |
| M3 | Enumeração: `invalid_code` vs `email_mismatch` / `academy_unavailable` / `owner_already_claimed` | MÉDIO | Autenticação obrigatória; código não logado | Ataque com código válido vazado |
| M4 | Rate limit TOCTOU (contagem antes do INSERT do mesmo RPC) | BAIXO–MÉDIO | Paridade com `join_code_attempts` | Rajada concorrente pode exceder limite nominal |
| M5 | Legítimo bloqueado após 15 falhas / 15 min | BAIXO | Mensagem `rate_limited` | Suporte / esperar janela |
| M6 | Segundo `owner`/`admin` em outra empresa impede novo claim | MÉDIO (produto) | Intencional anti-escalação | Franquia multi-CNPJ mesmo dono |
| M7 | PT/professor: `v_preserve_legacy` só para `student` | MÉDIO | `company_memberships` mantém staff | `users.gym_id` / `tenant_role` podem mudar |
| M8 | `student_academy_links` fora da preservação | MÉDIO | Alinhado a modelo join/memberships | Legado 013 ainda no Hosted |
| M9 | `master_claim_attempts` sem purge | BAIXO | Volume baixo por academia | Crescimento indefinido |
| M10 | `provision_failed.detail` = SQLERRM | BAIXO | Só Super Admin | Vazamento técnico |
| M11 | ACL `_redeem_master_code_apply` no Hosted | CRÍTICO se afirmativo | REVOKE no repo | **Confirmar em staging (H-046.3-ACL)** |
| M12 | Cakto/Stripe/webhooks/join | — | 027/028 não tocam | Preservado no repo |

---

## 4. Segurança do rate limit (`master_claim_attempts`)

### 4.1 Estrutura e constraints

- Colunas: `id` (PK), `actor_user_id` NOT NULL, `company_id` FK `companies` ON DELETE SET NULL, `outcome` NOT NULL (truncado a 64 chars no insert), `created_at` DEFAULT NOW().
- **Não** armazena `master_code` nem PII de e-mail.
- Sem CHECK em `outcome` (flexível para auditoria interna).

### 4.2 Índices

- `(actor_user_id, created_at DESC)` — adequado à contagem por janela global.
- `(actor_user_id, company_id, created_at DESC) WHERE company_id IS NOT NULL` — adequado ao bucket por academia.

**Lacuna:** sem índice só em `created_at` para job de retenção em massa (aceitável se purge for por usuário ou VACUUM + DELETE batelado).

### 4.3 RLS e FORCE RLS

- **Não** há `ENABLE ROW LEVEL SECURITY` em `master_claim_attempts` (mesmo padrão de `join_code_attempts` na **022**).
- Defesa primária: `REVOKE ALL` em PUBLIC, anon, authenticated na tabela.

### 4.4 Privilégios e PostgREST

- Tabela sem `GRANT` a `authenticated` → cliente **não** deve ler/escrever via REST direto (desde que não exista grant herdado anômalo no Hosted — validar H-046.3-ACL).
- Funções auxiliares com `REVOKE` de anon/authenticated → não invocáveis via RPC pública.
- `redeem_master_code` permanece a única entrada do cliente; limites são avaliados **dentro** do `SECURITY DEFINER`.

### 4.5 Caminhos de escrita/leitura

- Escrita: apenas `log_master_claim_attempt` (definer), chamada por `redeem_master_code`.
- Leitura: funções `master_claim_rate_limited` / `master_claim_company_rate_limited` (definer).

### 4.6 Atomicidade e concorrência

- Fluxo: **verificar** `COUNT(*)` na janela → … lógica … → **INSERT** tentativa.
- Não é um único lock advisory nem `INSERT ... SELECT FOR UPDATE`; duas sessões concorrentes no limite podem ambas ler `cnt = 14` e concluir com 16 registros na janela (mesmo padrão de `company_join_rate_limited` / `join_code_attempts`).
- Claim de propriedade: concorrência entre dois usuários distintos no **mesmo** `master_code` mitigada por `FOR UPDATE` em `companies` + unicidade semântica de `owner_id` (segundo perdedor vê `owner_already_claimed`).

### 4.7 Contorno por alternância de códigos

- Tentativas com código **inválido**: `company_id` NULL; contam só para limite **global** (15).
- Código **válido** com falhas subsequentes (`email_mismatch`, etc.): contam global **e** bucket empresa (8).
- Alternar entre **muitas** academias válidas ainda esbarra no teto global 15; não há limite por IP (contas múltiplas podem multiplicar — fora do escopo 028).

### 4.8 Proprietário legítimo

- Reclaim idempotente (`already_owner`) passa pelo rate limit global no início; cada reclaim loga tentativa → uso abusivo pode atingir `rate_limited` (edge case).
- Dono com e-mail correto mas **não confirmado**: `email_not_confirmed` (comportamento desejado P1).
- 15 typos em 15 min bloqueiam temporariamente (comportamento desejado anti-bruteforce).

### 4.9 Enumeração e logs

- Cliente: código inválido → `invalid_code` genérico (028 L211–225, L243–245).
- Código válido revela outros erros (`email_mismatch`, `owner_already_claimed`, `academy_unavailable`) — **vetor residual** se o atacante possuir ou adivinhar um master válido.
- `claimAcademyService`: não envia e-mail; não loga código em sucesso/erro RPC mapeado.

### 4.10 Retenção e crescimento

- **Não** há política de TTL, partição ou cron SQL na 028.
- Risco operacional baixo com volumes B2B; recomendação corretiva futura: job `DELETE WHERE created_at < NOW() - interval '90 days'` (não bloqueante para staging).

### 4.11 `SECURITY DEFINER` e `search_path`

- Todas as funções 027/028 relevantes: `SET search_path = pg_catalog, public` — alinhado às melhores práticas do repositório.

### 4.12 Conclusão rate limit

Limites são **efetivamente aplicados no banco**, não no frontend (`claimAcademyService` só mapeia `rate_limited`). Qualidade **suficiente para staging**, com ressalvas TOCTOU e ausência de purge documentadas.

---

## 5. Compatibilidade multi-academia (papéis)

### 5.1 Regras **efetivamente** implementadas na 028

| Regra | Implementação |
|-------|----------------|
| Um `owner_id` por empresa | `UPDATE owner_id` só se NULL; senão `owner_already_claimed` |
| Não acumular **propriedade** em duas empresas via memberships | Bloqueio se `company_memberships` ativa com `role IN ('owner','admin')` em outra empresa |
| Aluno ativo em A assume propriedade B | `v_preserve_legacy`: mantém ponteiros `users.*` se licença/membership `student` ativa em empresa ≠ B |
| Staff na empresa claimada | Upsert `company_memberships.role = owner` na B |
| Aluno **não** vira admin só por membership de aluno | OK — bloqueio exige `owner`/`admin` |

### 5.2 Arquitetura aprovada vs SQL

| Cenário | Comportamento 028 | Conflito? |
|---------|-------------------|-----------|
| Propriedade de academia | Uma ownership claim por usuário se já `owner`/`admin` elsewhere | **Pode** bloquear mesmo dono legal em dois CNPJs |
| Administração (não owner) | Membership `admin` em A impede claim em B | Admin multi-academia **não** pode virar owner B sem revogar A |
| Personal trainer tenant independente | `tenant_role` personal* **não** entra em `v_preserve_legacy` | Claim define `admin_academy` (salvo preservação student) — **possível regressão de contexto UI legacy** |
| PT atuando em academia (`personal_trainer` membership) | Não bloqueia claim se e-mail da empresa B bate | Pode coexistir membership PT em A + owner em B; ponteiros `users` podem apontar B |
| Professor (`instructor`) | Não bloqueado pelo guard | Idem PT |
| Aluno multi-vínculo (memberships/licenças) | Preservação se `student` ativo em **outra** empresa | Coerente com `company_memberships` como fonte |
| Aluno só via `student_academy_links` (013) | **Não** consultado em `v_preserve_legacy` | Risco se Hosted ainda depende desse vínculo sem membership espelhada |
| Escalar aluno → admin outra academia | Bloqueado se já `admin`/`owner` elsewhere; não se só `student` | Proteção anti-apropriação **mantida** |

### 5.3 Conclusão multi-academia

A 028 **não** enfraquece a proteção contra apropriação indevida de **propriedade**. Há **tensão de produto** entre bloqueio de segundo `owner`/`admin` e cenários legítimos de multi-CNPJ / admin multi-unidade. Há **tensão técnica** entre preservação “só aluno” e papéis profissionais/tenant independente nos campos legacy `users.gym_id` / `tenant_role` (o join code na 023/026 **preserva** `tenant_role` personal em cenários de aluno — paridade **incompleta**).

**Recomendação (fase futura, não implementar aqui):** documentar política de produto para multi-owner; estender `v_preserve_legacy` ou desacoplar UI de `users.gym_id` (já apontado na 046.2).

---

## 6. Segurança do claim (027 ∩ 028)

| Requisito | 027 | 028 |
|-----------|-----|-----|
| `auth.uid()` | Sim | Sim |
| E-mail só servidor | Sim | Sim + `email_confirmed_at` |
| Comparação case-insensitive e-mail | Sim | Sim |
| `owner_id` existente | Bloqueio | Bloqueio |
| Idempotência mesmo owner | Sim | Sim |
| `FOR UPDATE` empresa | Sim | Sim |
| Transação única RPC | Sim | Sim |
| Helper sem grant cliente | REVOKE | REVOKE |
| Trusted billing mutation | apply | apply |
| Resposta genérica código inválido | Parcial (sem rate limit) | `generic` JSONB |
| Logs sem código | N/A | `outcome` apenas |

**Ordem na 028 após código válido:** lock → rate limit empresa → expiração → idempotência owner → owner tomado → **e-mail confirmado** (após resolver empresa — e-mail confirmado checado antes de claim novo, mas **depois** de saber que o código existe; combinado com M3).

**Membership guard** (281–291): impede claim se já `owner`/`admin` ativo elsewhere — resposta `owner_already_claimed` (mesma string que “outro dono”, cliente não distingue — **bom** para não enumerar qual caso).

**Frontend:** `claimAcademyService` valida sessão; RPC só recebe `p_code`.

---

## 7. Segurança comercial (provision 027)

| Controle | Evidência |
|----------|-----------|
| Super Admin server-side | L157–158 |
| Default `pending_payment` | L143–144, L171–173 |
| Whitelist kinds | L167–185 |
| Validade 1–1095 dias | L187–189 |
| `paid_confirmed` → `payment_status = paid` | L168–170 |
| `pending_payment` → `pending` | L171–173 |
| Cakto/Stripe | Sem alteração em webhooks/triggers nas 027/028 |
| Join adesão | `is_company_payment_allowed` não alterado; `paid`/`active`/`trialing` continuam válidos para join (022) |
| `trial_ends_at` em companies | **Não** setado na 027 (só `expires_at` / `next_billing_date`) — paridade com 026; trial B2C permanece em outras tabelas |

**Hosted hoje (026):** provision com default `paid` + 30 dias — **027 corrige** ao apply. UI `platformProvisionService` alinhada à 027 no repo.

---

## 8. Dependências, ordem e rollback

### 8.1 Objetos por migration

**026 (já no Hosted):** `join_code` mnemônico, `allocate_unique_join_code_from_name`, provision 026, preview/redeem join, rate limit join.

**027:**

- Substitui `redeem_master_code`, `_redeem_master_code_apply`, `provision_company_for_platform_super_admin`.
- Depende: `join_code_events`, `companies.*`, `generate_master_code`, `allocate_unique_join_code_from_name`, `current_user_has_platform_role`, `subscription_plans`, trigger billing em `users`.

**028:**

- Cria `master_claim_attempts` + 3 funções auxiliares.
- Substitui novamente `redeem_master_code`, `_redeem_master_code_apply`.
- Depende: tudo da 027 + `unique_company_membership_user`, `company_licenses`, `company_memberships`.

### 8.2 Riscos de execução parcial

| Estado | Efeito |
|--------|--------|
| Parou no meio da 027 | Possível função inconsistente — reexecutar arquivo inteiro |
| 027 sem 028 | Claim sem P1 (e-mail confirmado, rate limit, preserve) |
| 028 sem 027 | Claim endurecido; provision ainda 026 (`paid`/30d) |

### 8.3 Rollback

- **Sem** scripts down versionados. Rollback prático: restore backup staging ou `CREATE OR REPLACE` manual dos corpos **023b** (redeem) e **026** (provision) + `DROP TABLE master_claim_attempts` se 028 aplicada.
- Grants de `redeem_master_code` devem permanecer `authenticated` após replace.

### 8.4 Sequência 026 → 027 → 028

**Segura** desde que aplicada **sem interrupção** por ambiente e validada com queries abaixo. **028 não deve ser omitida** se o objetivo for fechar P1.

---

## 9. Testes — cobertura e lacunas

### 9.1 Existentes (unitários, mocks)

| Arquivo | Cobre |
|---------|--------|
| `claimAcademyService.test.ts` | sucesso, `email_mismatch`, `email_not_confirmed`, `rate_limited`, `owner_already_claimed`, `invalid_code`, auth, payload RPC |
| `masterClaimLegacyContext.test.ts` | regra preserve `gym_id` (espelho SQL, não Postgres) |
| `joinCodeService.test.ts` | regressão join RPC (mock) |

### 9.2 Faltantes (obrigatórios para confiança operacional — **não** criados nesta fase)

- 15 tentativas / 15 min e 8 / empresa — **integração SQL**
- Concorrência dois claims mesma empresa
- Alternância de códigos válidos/inválidos
- Bloqueio indevido de dono legítimo pós rate limit
- PT tenant independente / instructor em academia / aluno múltiplos vínculos — **integração**
- Reclaim concorrente
- Segundo proprietário com `FOR UPDATE`
- Regressão join **E2E** com migrations aplicadas (só mock hoje)

---

## 10. Consultas READ-ONLY para staging (não executar até autorização)

### H-046.3-01 — Funções e assinaturas

```sql
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS args,
       pg_get_function_result(p.oid) AS result,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    'provision_company_for_platform_super_admin',
    'log_master_claim_attempt',
    'master_claim_rate_limited',
    'master_claim_company_rate_limited'
  )
ORDER BY p.proname, args;
```

### H-046.3-02 — ACLs (EXECUTE / tabela)

```sql
SELECT grantee, privilege_type, table_name
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND table_name = 'master_claim_attempts'
ORDER BY grantee, privilege_type;

SELECT routine_name, grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_schema = 'public'
  AND routine_name IN (
    'redeem_master_code',
    '_redeem_master_code_apply',
    'log_master_claim_attempt',
    'master_claim_rate_limited',
    'master_claim_company_rate_limited'
  )
ORDER BY routine_name, grantee;
```

### H-046.3-03 — RLS em `master_claim_attempts`

```sql
SELECT c.relname, c.relrowsecurity, c.relforcerowsecurity
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relname = 'master_claim_attempts';
```

### H-046.3-04 — Estrutura e índices

```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'master_claim_attempts'
ORDER BY ordinal_position;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'master_claim_attempts';
```

### H-046.3-05 — Corpo da função (checksum manual)

```sql
SELECT p.proname, md5(pg_get_functiondef(p.oid)) AS def_md5
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('redeem_master_code', 'provision_company_for_platform_super_admin');
```

Comparar `def_md5` com hash calculado localmente sobre os arquivos `027`/`028` após apply.

### H-046.3-06 — Provision default comercial (amostra empresas novas pós-027)

```sql
SELECT id, email, payment_status, expires_at, address->>'platform_commercial_kind' AS kind
FROM public.companies
WHERE address ? 'provisioned_at'
ORDER BY created_at DESC NULLS LAST
LIMIT 10;
```

### H-046.3-07 — Integridade owner vs membership (pós-teste controlado)

```sql
SELECT c.id, c.owner_id, m.user_id, m.role, m.status
FROM public.companies c
LEFT JOIN public.company_memberships m
  ON m.company_id = c.id AND m.user_id = c.owner_id AND m.role = 'owner'
WHERE c.owner_id IS NOT NULL
  AND (m.user_id IS NULL OR m.status IS DISTINCT FROM 'active')
LIMIT 50;
```

### H-046.3-08 — Join codes não alterados (sanity)

```sql
SELECT p.proname, pg_get_function_identity_arguments(p.oid)
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('preview_company_join_code', 'redeem_company_join_code');
```

---

## 11. Correções recomendadas (não implementadas na 046.3)

| Prioridade | Item | Fase sugerida |
|------------|------|----------------|
| P1 ops | Aplicar **027+028** juntas em staging; smoke `redeem_master_code` JSONB + provision `pending_payment` | Staging |
| P2 | Política de retenção `master_claim_attempts` | Pós-staging |
| P2 | Reduzir enumeração: unificar `email_mismatch` com `invalid_code` para callers não-owner (trade-off UX) | Produto/Segurança |
| P2 | Rate limit atômico (advisory lock por `actor_user_id` ou CTE insert-first) | Hardening |
| P2 | Remover `detail: SQLERRM` de `provision_failed` (027) | 047+ |
| P2 | Estender preserve ou documentar PT/professor + claim | Arquitetura |
| P3 | Testes SQL integrados (lista §9.2) | CI/staging |
| P3 | Confirmar grants efetivos pós-migration (H-046.3-02) | Staging |

---

## 12. Compatibilidade esperada com Hosted após 026

| Componente | Após só 026 (atual) | Após 026+027+028 |
|------------|---------------------|------------------|
| `redeem_master_code` | ~023b, EXCEPTION possível | JSONB 028 |
| Provision Master | `paid` default | `commercial_kind` |
| Rate limit master | Ausente | 15/8 regras |
| UI claim P1 | Parcial / rede | Completa |
| Join code 026 | Mnemônico | Inalterado |

Cakto, Stripe, webhooks, cupons removidos (042), `preview_company_join_code` / `redeem_company_join_code` — **sem mudanças** nas migrations 027/028 no repositório.

---

## 13. Dependências para apply futuro

1. Backup staging + janela sem deploy frontend desalinhado (ideal: deploy app 046.2 **após** DB 027+028).
2. Executar **027** completo, depois **028** completo.
3. Rodar consultas H-046.3-01 a H-046.3-08.
4. Teste manual: provision `pending_payment` → claim com e-mail confirmado → join aluno → regressão join.
5. Validar que `_redeem_master_code_apply` **não** tem EXECUTE para `authenticated`.
6. **Não** declarar produção sem ciclo completo em staging.

---

## 14. Veredito final

**APROVADA COM RESSALVAS PARA STAGING**

- **APROVADA** para autorização de apply conjunto **027 + 028** em ambiente de staging, com plano de validação READ-ONLY e smoke tests.
- **RESSALVAS:** enumeração pós-código válido; TOCTOU rate limit; bloqueio multi-`owner`/`admin`; legacy `users` vs papéis profissionais; ausência de testes de integração; confirmação obrigatória de ACLs no ambiente real (M11); sem política de retenção em `master_claim_attempts`.
- **BLOQUEADA para produção** até evidência de staging e aceite explícito das ressalvas de produto multi-academia.
- **Fase 047 não iniciada.**

*Fim do relatório FASE 046.3 — aguardando avaliação.*