# FASE 044 — Auditoria e preparação: código automático de vínculo de academias

**Data:** 2026-12-03  
**Tipo:** AUDITORIA READ-ONLY + planejamento técnico (sem implementação)  
**Produto:** código derivado do **nome** da academia, gerado no provisionamento pelo Super Admin, reutilizando o **join code oficial** (`companies.join_code` + RPCs 022/023).

---

## Resumo executivo

O mecanismo **oficial** de vínculo aluno↔academia **já existe**: `companies.join_code`, `preview_company_join_code`, `redeem_company_join_code`, `joinCodeService`, `#/academy-join`, UI `AcademyJoinCodeAdmin`. Hoje o código é **aleatório** (`FC-` + hex, ~80 bits) via `generate_company_join_code()` (somente `service_role`), tipicamente após INSERT em `companies` no **webhook Cakto**.

O **Painel Master** de cadastro manual de academias (**UI de provisionamento**) está **ausente** no repositório (FASE 038/039). `createCompany()` existe em `companyService.ts` mas **não é chamado** por nenhuma página; `AdminDashboardPage` agrega métricas, não insere `companies`.

A implementação futura deve **reutilizar** `join_code` e as RPCs existentes, substituindo ou complementando a geração aleatória por uma função **mnemônica** (ex.: `Academia São Lucas` → `SAOLUCAS` ou `SAOLUCAS2`), com **unicidade garantida no Postgres** (índice único já previsto em `022`).

**Atenção:** as RPCs atuais exigem `length(normalize_join_code(p_code)) >= 8`. Exemplos do produto com **7** caracteres (`SAOLUCAS`, `POWERGYM`) **falhariam** no Hosted/repo atual — decisão necessária (padding, regra de tamanho mínimo ou ajuste das RPCs).

---

## A. Diagnóstico do cadastro atual pelo Painel Master

### A.1 O que existe hoje

| Elemento | Evidência | Papel |
|----------|-----------|--------|
| Rota `#/admin-dashboard` | `App.tsx` | “Painel do Desenvolvedor” / operações de plataforma |
| Autorização Super Admin | `hooks/useAuthorizationFlags.ts`, `platformAuthorizationService.ts`, migration `017` | `platform_super_admin` via RPC `get_platform_authorization_context` |
| **UI de cadastro de academia** | **Ausente** | FASE 038 B-038-01; grep sem `insert` em `companies` em `AdminDashboardPage.tsx` |
| `services/companyService.ts` → `createCompany()` | L76–161 | INSERT `companies`, `generate_master_code`, **não** grava `join_code` |
| `supabase/functions/cakto-webhook/index.ts` | L386–432, L1183–1188 | INSERT `companies`; depois `generate_company_join_code` + UPDATE `join_code` (falha não aborta empresa) |
| `pages/GymAdminPage.tsx` + `gymConfigService.createGym()` | L121–133 | Academia **local/branding** (IndexedDB); **não** é tenant B2B `companies` |
| Tabela `academies` (Supabase) | `AdminDashboardPage.tsx` L150–153 | Métricas dev; **modelo paralelo** ao B2B `companies` — não é o join code 022 |

### A.2 Etapa futura recomendada para geração do código

| Ordem lógica | Onde | Por quê |
|--------------|------|---------|
| 1 | Validar papel `platform_super_admin` (RPC 017) ou Edge com JWT + service role | Nunca expor `service_role` no browser |
| 2 | Criar registro `companies` (transação) | ID estável UUID |
| 3 | **Dentro da mesma transação (ou RPC única SECURITY DEFINER)** | Derivar slug do **nome** + resolver colisões + `UPDATE companies SET join_code = …` |
| 4 | Criar licenças / `max_licenses` / espelhos (`gyms` se ainda exigido pelo webhook) | Paridade com fluxo Cakto |
| 5 | Resposta à UI Master | Exibir `join_code` retornado (não depender de SELECT cliente em `companies.join_code`) |

**Não** gerar só no frontend: o cliente não tem UPDATE em `join_code` (REVOKE coluna em `022` L569–573).

### A.3 Campos no provisionamento (referência `createCompany` + webhook)

- **Nome:** `companies.name` — fonte do slug.
- **E-mail, plano, vagas:** `email`, `plan_type`, `max_licenses` (plano ou override Master).
- **Master code (admin):** `master_code` — fluxo **distinto** do join aluno (`redeem_master_code` / `023b`).
- **Join code (alunos):** `join_code` — alvo desta fase.

---

## B. Diagnóstico do mecanismo atual de vínculo

### B.1 Fluxo aluno (inalterado na intenção de produto)

1. Aluno cria conta / login (`LoginPage`).
2. `#/academy-join` → `AcademyJoinPage.tsx`.
3. `joinCodeService.previewCompanyJoinCode` → RPC `preview_company_join_code`.
4. Confirma → `redeemCompanyJoinCode` → RPC `redeem_company_join_code`.
5. Atualiza `ActiveCompanyContext` / licenças.

### B.2 Admin academia

- `StudentManagementPage.tsx` monta `AcademyJoinCodeAdmin` → `get_owner_join_code` / `rotate_company_join_code`.

### B.3 O que o resgate **não** faz (compatível Fase 042)

- Não usa `coupon_apply`, cupons nem `plan_type` promocional.
- Usa GUC `redeem_join` (`023_join_code_seat_role.sql` L171–172).
- Cria/atualiza `company_licenses` (`seat_role = 'student'`) e `company_memberships` (`student`, `consumes_seat = false`).
- Não cria novo usuário Auth — exige `auth.uid()` (regra 11).

### B.4 Vagas e multi-vínculo

- Contagem: `count_company_student_licenses` vs `companies.max_licenses`.
- `already_linked`: licença ativa mesma empresa.
- Multi-academia: `company_memberships` + `get_user_company_links` (025) — aluno pode ter vários vínculos; join code adiciona **uma** empresa por resgate.

### B.5 Heurística frontend legada

- `utils/joinCodeUtils.ts`: `isSharedJoinCode` testa prefixo `FC-` e comprimento ≥ 8.
- Códigos mnemônicos **sem** `FC-` **não** são classificados como join pelo helper — adequado para distinguir de cupom (removido). **Não** é gate do resgate; RPC aceita qualquer string que normalize e passe validações.

---

## C. Tabelas, colunas, RPCs, serviços e arquivos (evidências)

### C.1 Persistência (repo local — migration `022`)

| Objeto | Detalhe |
|--------|---------|
| `public.companies.join_code` | TEXT, código compartilhado |
| `join_code_version`, `join_code_rotated_at`, `join_code_revoked_at` | Metadados rotação/revogação |
| `idx_companies_join_code_upper` | **UNIQUE** em `upper(trim(join_code))` WHERE `join_code IS NOT NULL` |
| `join_code_attempts`, `join_code_events` | Rate limit + auditoria |
| `company_licenses`, `company_memberships` | Vínculo pós-redeem |

**Scripts legados (não numerados):** `migration_criar_sistema_cupons_cakto.sql`, `migration_criar_companies_licenses*.sql` — baseline `companies`/`licenses` pode divergir do Hosted.

### C.2 RPCs join (série 022 / 022b / 023)

| RPC | Grant típico (repo) | Função |
|-----|---------------------|--------|
| `preview_company_join_code(TEXT)` | `authenticated` | Preview nome display + vagas; não lista academias |
| `redeem_company_join_code(TEXT)` | `authenticated` | Resgate com `FOR UPDATE` em `companies` |
| `get_owner_join_code(UUID)` | `authenticated` | Owner/admin vê código completo |
| `rotate_company_join_code(UUID)` | `authenticated` | Novo código aleatório `FC-…` |
| `generate_company_join_code()` | **`service_role` only** | Aleatório atual |
| Helpers | sem EXECUTE cliente (`022b`) | `normalize_join_code`, `resolve_company_for_join_code`, etc. |

### C.3 Serviços e páginas TS

| Arquivo | Uso |
|---------|-----|
| `services/joinCodeService.ts` | Única façade RPC join |
| `pages/AcademyJoinPage.tsx` | Aluno |
| `components/AcademyJoinCodeAdmin.tsx` | Dono/admin |
| `pages/StudentManagementPage.tsx` | Embute admin join code |
| `services/activationCodeService.ts` | RPC 013 **descontinuada** → join obrigatório |
| `supabase/functions/cakto-webhook/index.ts` | Provisionamento pago + join aleatório |

### C.4 Testes existentes

- `services/__tests__/joinCodeService.test.ts`
- `services/__tests__/joinCodeUtils.test.ts`
- `services/__tests__/activationCodeService.test.ts`

---

## D. Campo de armazenamento — verificação

| Pergunta | Resposta (repo) | Hosted |
|----------|-----------------|--------|
| Existe coluna para o código? | **Sim** — `companies.join_code` (`022`) | **PENDENTE** — FASE 039 H-039-02: coluna e RPCs 022 podem estar **ausentes** |
| Unicidade no banco? | **Sim** — índice único parcial `idx_companies_join_code_upper` | Confirmar com consulta READ-ONLY |
| Novo campo necessário? | **Não** para o código em si | Opcional: `join_code_source` / `join_code_slug_locked_at` só se auditoria exigir — **EXIGE DECISÃO** |

Não confundir com `academy_subscriptions.activation_code` (modelo academia 013) — fluxo aluno oficial é **join_code** em `companies` (024.7 depreca 013 para aluno).

---

## E. Proposta técnica — geração, normalização, unicidade

### E.1 Normalização (alinhada aos exemplos do produto)

Pipeline sugerido para `name` → `base_slug`:

1. Unicode NFKD + remoção de diacríticos (á→a, ã→a).
2. Remover tudo exceto `A–Z`, `0–9` (espaços/pontuação removidos, não substituídos por hífen).
3. `upper()`.
4. Truncar a um máximo (ex.: 32–40 chars) para caber em UI e índice.

Exemplos:

| Nome | Slug base |
|------|-----------|
| Academia X | `ACADEMIAX` |
| Academia Corpo Ativo | `CORPOATIVO` |
| Academia São Lucas | `SAOLUCAS` (7 chars) |

### E.2 Regra de sufixo em colisão (proposta)

Dentro de uma função SQL `provision_company_join_code_from_name(p_name TEXT)` (nome ilustrativo):

```
base := normalize_name_slug(p_name)
IF length(base) < MIN_LEN THEN base := base || 'ACAD'  -- ou RAISE; EXIGE DECISÃO
candidate := base
n := 2
WHILE EXISTS (SELECT 1 FROM companies WHERE upper(trim(join_code)) = candidate) LOOP
  candidate := base || n::text   -- ACADEMIAX2, ACADEMIAX3, …
  n := n + 1
  IF n > 9999 THEN RAISE EXCEPTION 'join_slug_exhausted'
END LOOP
RETURN candidate
```

**Estabilidade:** gravar uma vez no INSERT/UPDATE inicial; **não** recalcular em `UPDATE companies.name`.

### E.3 Onde implementar a lógica

| Opção | Prós | Contras |
|-------|------|---------|
| **RPC única** `provision_company_by_super_admin(...)` (DEFINER, só service_role ou super-admin guard) | Transação atômica; unicidade real | Nova migration |
| Estender `createCompany` + Edge | Encapsula service role | TS não substitui UNIQUE no DB |
| Substituir corpo de `generate_company_join_code(p_name TEXT)` | Um ponto para Cakto + Master | Breaking change para quem espera aleatório |

**Recomendação:** nova RPC de provisionamento (ou parâmetro opcional `p_name` em função service) que faz INSERT + slug; manter `generate_company_join_code()` aleatório como fallback **somente** se slug falhar — **EXIGE DECISÃO**.

### E.4 Unicidade no banco (obrigatório)

- Manter/reforçar `idx_companies_join_code_upper`.
- Inserção/atualização com tratamento `unique_violation` → retry com sufixo (loop).
- Concorrência: `INSERT … ON CONFLICT` não se aplica ao slug antes do INSERT da empresa; usar **`SELECT … FOR UPDATE`** na tabela `companies` por faixa de slug ou **advisory lock** `pg_advisory_xact_lock(hashtext(base))` durante geração.

---

## F. Colisões, concorrência e falhas de provisionamento

| Cenário | Comportamento proposto |
|---------|------------------------|
| Duas academias “Academia X” simultâneas | Segunda transação recebe `ACADEMIAX2` via loop + UNIQUE |
| UNIQUE violado entre loop e COMMIT | Catch `23505`, retry com sufixo |
| Provisionamento falha após INSERT sem `join_code` | Estado `join_code IS NULL` → aluno vê `join_code_not_configured`; Master reprocessa job de backfill (service) |
| Empresa criada sem join (hoje Cakto) | Webhook só `console.warn` — futuro: falhar transação ou fila de retry |
| Rotação manual (`rotate_company_join_code`) | Hoje gera novo `FC-…` — **conflita** com regra “código estável” (regra 7) — ver seção N |

---

## G. Fluxo funcional futuro (cadastro → vínculo)

```mermaid
sequenceDiagram
  participant SA as Super Admin
  participant UI as Painel Master (futuro)
  participant API as Edge ou RPC service_role
  participant DB as Postgres companies
  participant ADM as Admin academia
  participant AL as Aluno
  participant AJ as AcademyJoinPage

  SA->>UI: Nome + dados comerciais
  UI->>API: provision_company(...)
  API->>DB: INSERT company + join_code slug UNIQUE
  DB-->>API: company_id + join_code
  API-->>UI: Exibe código (ex. ACADEMIAX)
  ADM->>UI: get_owner_join_code (já existe)
  AL->>AJ: Informa código
  AJ->>DB: preview_company_join_code
  AJ->>DB: redeem_company_join_code
```

1. Super Admin informa nome.  
2. Backend provisiona `companies`.  
3. Gera slug único → `join_code`.  
4. Persiste (uma vez).  
5. Master mostra código na confirmação.  
6. Academia copia via `AcademyJoinCodeAdmin`.  
7. Aluno usa `#/academy-join`.  
8. RPCs atuais validam pagamento/vagas e criam licença — **sem** segundo sistema.

---

## H. Segurança e RLS

| Tópico | Estado atual (repo) | Recomendação futura |
|--------|---------------------|---------------------|
| Leitura `companies.join_code` | REVOKE SELECT coluna para cliente (`022`) | Manter; só RPCs |
| Preview | Retorna `company_display_name`, não dump de empresas | Manter mensagem genérica em erro (`invalid_code`) |
| Rate limit | `join_code_attempts` 10–30 / 15 min | Manter; evita enumeração em massa |
| Quem vê código completo | `assert_company_join_owner_or_admin` | Super Admin: nova RPC `get_company_join_code_service(company_id)` só service_role ou política 017 |
| Alterar código de outra academia | Rotação exige owner/admin da **mesma** `company_id` | Master não usa rotate sem auditoria |
| Resgate | Só `authenticated`; não altera `plan_type` comercial global | Preservar `redeem_join` |
| Slugs previsíveis | Mnemônicos são adivinháveis | Mitigação: rate limit + não listar academias; opcional código secundário só para preview — **EXIGE DECISÃO** |

**FASE 042:** join não reintroduz cupom nem `coupon_apply`.

---

## I. Compatibilidade comercial

| Área | Impacto da feature |
|------|-------------------|
| Stripe / Cakto / webhooks | Cakto pode continuar chamando gerador; alinhar para slug **ou** manter aleatório para vendas automáticas — **EXIGE DECISÃO** |
| Assinaturas / recargas / B2B / master | Sem alteração no join |
| Trial aluno | Não definido pelo join code |
| Vagas | Continua `max_licenses` + contagem licenças aluno |
| PT + academia simultâneos | `company_memberships` / `seat_role` preservados |

---

## J. Arquivos prováveis na implementação futura

| Arquivo | Alteração prevista |
|---------|-------------------|
| **Novo:** página ou módulo Painel Master (ex. `pages/PlatformProvisionCompanyPage.tsx`) | Form cadastro + exibição join code |
| `App.tsx` | Rota + guard `isPlatformSuperAdmin` |
| `pages/AdminDashboardPage.tsx` | Link para provisionamento (opcional) |
| **Novo:** `supabase/functions/provision-company/` (ou similar) | service role, transação |
| `services/companyService.ts` | Wrapper chamando Edge/RPC; **não** gravar join no cliente |
| `components/AcademyJoinCodeAdmin.tsx` | UX mnemônico (sem máscara agressiva?); botão rotacionar vs regra estável |
| `utils/joinCodeUtils.ts` | Opcional: validação local de formato mnemônico |
| `supabase/migrations/0xx_company_join_slug.sql` | Função slug + UNIQUE + RPC provision |
| `supabase/functions/cakto-webhook/index.ts` | Usar slug ou manter aleatório |
| `services/__tests__/joinCodeService.test.ts` | Casos slug + comprimento |
| `docs/MIGRATIONS_BILLING_ORDER.md` | Ordem após 022 aplicada no Hosted |

**Não alterar:** `joinCodeService` contrato RPC (salvo novos erros); remover `joinCodeService` — proibido.

---

## K. Migrations / Hosted (necessidades, sem SQL executável)

1. **Apply prévio:** `022`, `022b`, `023` (e baseline `companies`) no Hosted — senão coluna/RPC inexistentes (FASE 039).
2. **Nova migration (futura):**
   - `normalize_company_name_slug(TEXT)` IMMUTABLE;
   - `allocate_unique_join_code_from_slug(TEXT)` com loop + lock;
   - `provision_company_for_platform_admin(...)` SECURITY DEFINER;
   - GRANT só `service_role` (e opcionalmente gate interno `current_user_has_platform_role('platform_super_admin')` se RPC chamável por authenticated via Edge proxy).
3. **Opcional:** relaxar `length(norm) < 8` em preview/redeem para mnemônicos (mín. 4?) — impacto segurança/brute force.
4. **Opcional:** desabilitar ou restringir `rotate_company_join_code` quando `join_code_version = 1` e política “imutável”.
5. **017 / platform_admin_roles:** seed UUID Super Admin antes de policies em `companies`.

---

## L. Plano de implementação por etapas

| Etapa | Entrega | Pré-requisito |
|-------|---------|---------------|
| **L1** | Evidências Hosted H-044 (abaixo) | Admin manual |
| **L2** | Confirmar apply 022–023 no Hosted | Staging |
| **L3** | Migration slug + UNIQUE + RPC provision (transacional) | L2 |
| **L4** | Edge `provision-company` + testes integração | L3 |
| **L5** | UI Painel Master (form + resultado join code) | L4, 017 seed |
| **L6** | Ajuste Cakto (opcional: slug vs aleatório) | Decisão produto |
| **L7** | Ajuste `AcademyJoinCodeAdmin` / cópia / textos aluno | L5 |
| **L8** | Ajuste validação comprimento preview/redeem se necessário | L3 |
| **L9** | Regressão join + billing + FASE 042 grep | L7 |
| **L10** | Documentação operacional Master | L9 |

---

## M. Testes necessários

| ID | Cenário |
|----|---------|
| T-44-01 | Slug: acentos, pontuação, múltiplos espaços |
| T-44-02 | Colisão `ACADEMIAX` + `ACADEMIAX2` |
| T-44-03 | Concorrência: duas transações mesmo nome (stress SQL) |
| T-44-04 | UNIQUE violation → retry |
| T-44-05 | Provision Master → `get_owner_join_code` retorna mesmo valor |
| T-44-06 | Alterar `companies.name` **não** altera `join_code` |
| T-44-07 | Aluno existente: redeem não duplica Auth user |
| T-44-08 | `already_linked` mesma empresa |
| T-44-09 | Segunda academia diferente no mesmo aluno (multi) |
| T-44-10 | Sem vagas → `no_available_seats` |
| T-44-11 | Código 7 chars (`SAOLUCAS`) se política mantiver mín. 8 → deve falhar até L8 |
| T-44-12 | Preview não expõe lista de empresas; rate limit |
| T-44-13 | Usuário sem papel Master não provisiona |
| T-44-14 | Sem cupom RPC / `coupon_apply` (regressão 042) |

---

## N. Riscos, dependências e decisões humanas

| ID | Item |
|----|------|
| **D-44-01** | Painel Master ainda **não existe** — escopo UI + Edge é pré-requisito de negócio |
| **D-44-02** | Hosted pode **não** ter `join_code` / RPCs — apply 022 antes de feature |
| **D-44-03** | Comprimento mínimo 8 nas RPCs vs exemplos 7 caracteres |
| **D-44-04** | Cakto: slug legível vs `FC-` aleatório para vendas automatizadas |
| **D-44-05** | Botão **Rotacionar** em `AcademyJoinCodeAdmin` vs código imutável (regra 7) |
| **D-44-06** | Slug adivinhável: aceitar risco + rate limit ou híbrido (mnemônico + PIN) |
| **D-44-07** | `companies` vs `academies` / `academy_subscriptions` — fonte única de tenant B2B |
| **D-44-08** | UUIDs `platform_super_admin` no Hosted (017) |
| **D-44-09** | Empresas legadas com `join_code` aleatório: migração em massa **não** exigida salvo decisão |

---

## Hosted — evidências disponíveis e lacunas

**Já documentado (não reexecutado):**

- FASE 039: `companies.join_code`, RPCs preview/redeem — **PENDENTE DE EVIDÊNCIA** no Hosted.
- FASE 038: provisionamento só webhook; UI Master ausente.
- Cakto chama `generate_company_join_code` se RPC existir.

### Consultas READ-ONLY sugeridas (administrador)

```sql
-- [H-044-01] Colunas join_code em companies
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'companies'
  AND column_name LIKE 'join_code%'
ORDER BY ordinal_position;

-- [H-044-02] Índice único
SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public' AND tablename = 'companies'
  AND indexdef ILIKE '%join_code%';

-- [H-044-03] RPCs join
SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS args
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'generate_company_join_code',
    'preview_company_join_code',
    'redeem_company_join_code',
    'get_owner_join_code',
    'rotate_company_join_code'
  )
ORDER BY 1, 2;

-- [H-044-04] Comprimento mínimo no corpo redeem/preview
SELECT proname,
       pg_get_functiondef(oid) ILIKE '%length(norm) < 8%' AS has_min_len_8
FROM pg_proc
WHERE pronamespace = 'public'::regnamespace
  AND proname IN ('preview_company_join_code', 'redeem_company_join_code');

-- [H-044-05] Amostra (sem PII excessiva)
SELECT id, name, join_code IS NOT NULL AS has_code,
       length(trim(join_code)) AS code_len
FROM public.companies
ORDER BY created_at DESC NULLS LAST
LIMIT 20;
```

---

## Critério de conclusão Fase 044 (checklist)

| # | Pergunta | Resposta |
|---|----------|----------|
| 1 | Onde gerar? | RPC/Edge **service** na mesma transação do INSERT `companies` (após UI Master existir) |
| 2 | Onde armazenar? | `public.companies.join_code` (campo existente no repo `022`) |
| 3 | Unicidade? | `idx_companies_join_code_upper` + loop sufixo + tratamento `23505` / lock |
| 4 | Painel Master? | Nova UI + resposta API; hoje **só** webhook/Cakto parcial |
| 5 | Aluno? | `#/academy-join` + `joinCodeService` inalterados em contrato |
| 6 | Compatibilidade vínculos? | Mesmas RPCs `redeem_join`, licenças, memberships |
| 7 | Repo + Hosted? | J: arquivos listados; K: apply 022 + migration slug; H-044 pendentes |

---

## Confirmações FASE 044

| Proibição | Cumprida |
|-----------|----------|
| Implementar | **Sim** — nada implementado |
| Alterar arquivos existentes | **Sim** — apenas este documento novo |
| Migrations / SQL Hosted | **Não** |
| Deploy / commit / push | **Não** |

---

## Encerramento

Planejamento FASE 044 concluído. A implementação **não** está autorizada. Aguardar confirmação expressa do produto sobre: **UI Master**, **comprimento mínimo do código**, **estabilidade vs rotação**, e **evidências Hosted H-044**.