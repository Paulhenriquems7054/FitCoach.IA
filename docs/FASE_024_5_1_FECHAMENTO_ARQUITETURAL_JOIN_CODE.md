# FASE 024.5.1 — Fechamento das decisões arquiteturais do `join_code`

**Projeto:** FitCoach.IA  
**Data:** 2026-11-24  
**Modo:** **READ-ONLY — NÃO IMPLEMENTAR**  
**Continuidade:** [FASE 024.5](./FASE_024_5_ESPECIFICACAO_CODIGO_CONVITE_SEM_CUPONS.md), [024.3](./FASE_024_3_CONFIRMACAO_HOSTED_E_SPEC_CONVITE_COMPARTILHADO.md), [024.4](./FASE_024_4_AUDITORIA_DEPENDENCIAS_APLICATIVO_INTEGRACAO_COMERCIAL.md)

**Proibições cumpridas:** sem código, migrations, SQL Hosted, deploy, commit, push, 020a/b/021, remoções.

---

## Resumo — decisões fechadas

| # | Decisão | Estado |
|---|---------|--------|
| D1 | FSOT de vagas aluno: `company_licenses` (`status = 'active'`), contagem via `get_active_licenses_count` | **Fechada** |
| D2 | Coluna `companies.join_code` (texto único, alta entropia); `master_code` permanece provisionamento legado com sunset | **Fechada** |
| D3 | RPC `preview_company_join_code` / `redeem_company_join_code` — **somente** papel aluno; admin/owner **fora** do resgate por código | **Fechada** |
| D4 | Ordem transacional: auth → lock empresa → assinatura → **vínculo existente antes de vagas** → vagas → insert → membership auxiliar → auditoria | **Fechada** (corrige 024.5 §F.1) |
| D5 | Papéis que **não** consomem vaga: owner, admin academia, professor, personal trainer | **Fechada** |
| D6 | Estrutura complementar `company_memberships` para staff/PT (sem vaga); aluno só em `company_licenses` | **Fechada** (implementação 024.6+) |
| D7 | Armazenamento `join_code`: valor em DB com RLS/REVOKE SELECT; entropia ≥ 80 bits; **sem** hash para lookup compartilhado (hash opcional só em logs) | **Fechada** |
| D8 | Cupons Supabase: migrar usuários por **snapshot** `users` + `user_subscriptions`; **não** apagar `coupons` até fase D+30 | **Fechada** |
| D9 | Cakto: pós-pagamento gera `join_code`; **não** criar `invites` aluno; e-mail só para comprador | **Fechada** |
| D10 | `promotionService`: desacoplado (IndexedDB); **manter** nome “cupom” interno = desconto loja | **Fechada** |
| D11 | `promotionalCodeService`: domínio separado (`promotional_codes`); **não** confundir com join nem cupom assinatura | **Fechada** |
| D12 | Testes: prioridade **local** (CLI/Docker + ROLLBACK SQL + Jest); prod só leitura e feature flag | **Fechada** |

---

## 1. Modelo transacional corrigido

### 1.1 Escopo das RPC

| RPC | Quem chama | Efeito colateral | Mutável |
|-----|------------|------------------|---------|
| `preview_company_join_code(p_code TEXT)` | `authenticated` (recomendado); **sem** `anon` | Nenhum | Não |
| `redeem_company_join_code(p_code TEXT)` | `authenticated` | INSERT/UPDATE licença + membership | Sim |
| `get_owner_join_code()` | owner/admin empresa | Retorna código mascarado + copiar completo só owner | Não |
| `rotate_company_join_code(p_company_id UUID)` | owner ou `service_role` | Invalida código anterior | Sim |

**Autenticação:** `redeem_*` exige `auth.uid() IS NOT NULL`; qualquer chamada com JWT inválido → `not_authenticated` (raise ou jsonb).

### 1.2 Ordem obrigatória — `redeem_company_join_code`

A sequência abaixo **substitui** a ordem em FASE 024.5 §F.1 (item “vagas” antes de “duplicata” estava **incorreto** para idempotência).

```
1.  uid := auth.uid()
2.  IF uid IS NULL → not_authenticated (aborta)
3.  norm := upper(trim(p_code)); validar comprimento mínimo (ex. ≥ 8)
4.  IF norm vazio → invalid_code
5.  SELECT companies.* INTO comp
    WHERE join_code = norm                    -- shim migração: OR (join_code IS NULL AND master_code = norm AND join_deprecated = true)
    FOR UPDATE OF companies                   -- bloqueio pessimista da empresa
6.  IF NOT FOUND → invalid_code (mensagem genérica, mesmo código que “revogado” no preview)
7.  IF comp.join_code_revoked_at IS NOT NULL AND comp.join_code_active_id <> norm → code_revoked
8.  IF comp.status IS DISTINCT FROM 'active' → subscription_inactive
9.  IF comp.payment_status NOT IN ('paid', 'active', 'trialing') → payment_inactive   -- lista exata validada no Hosted Apêndice A
10. IF comp.expires_at IS NOT NULL AND comp.expires_at <= now() → subscription_inactive
11. -- ANTES DE VAGAS: idempotência e duplicata
    IF EXISTS (
          SELECT 1 FROM company_licenses
          WHERE company_id = comp.id AND user_id = uid AND status = 'active'
        ) THEN
        RETURN success idempotente { ok: true, already_linked: true, company_id }
    END IF
12. IF comp.max_licenses IS NOT NULL THEN
        used := get_active_licenses_count(comp.id)   -- só licenças que consomem vaga; ver §3
        IF used >= comp.max_licenses → no_seats
    END IF
13. INSERT company_licenses (company_id, user_id, status, activated_at, seat_role)
        VALUES (comp.id, uid, 'active', now(), 'student')
        ON CONFLICT (company_id, user_id) DO UPDATE
          SET status = 'active', activated_at = COALESCE(company_licenses.activated_at, now())
          WHERE company_licenses.status <> 'active'    -- reativação controlada
14. UPSERT company_memberships (comp.id, uid, 'student', consumes_seat = true)  -- ver §3
15. Atualizar cache em users (gym_id/academias_id) **somente** se política produto = tenant primário; não usar para autorização
16. PERFORM trusted billing se alterar colunas protegidas em users (evitar se possível)
17. INSERT join_code_events (company_id, user_id, event='redeem_ok', code_version)  -- sem PII no payload
18. RETURN { ok: true, company_id, seats_remaining: ... }  -- seats_remaining opcional; **nunca** join_code
```

**Concorrência:** passos 5–13 na **mesma** transação implícita da função; `FOR UPDATE` na empresa impede duplo consumo da última vaga.

**Preview (`preview_company_join_code`):** passos 1–10 sem INSERT; passo 11 opcional (só se autenticado: informar `already_linked` sem revelar nome da empresa a terceiros); passo 12 em modo read-only **sem** lock prolongado — aceitar pequena corrida (preview não garante vaga; redeem sim).

### 1.3 Códigos de retorno padronizados

| Código interno | HTTP / PostgREST | Corpo exemplo | UI (mensagem genérica) |
|----------------|------------------|---------------|-------------------------|
| `not_authenticated` | 401 | `{ "ok": false, "error": "not_authenticated" }` | Faça login |
| `invalid_code` | 200/400 | `{ "ok": false, "error": "invalid_code" }` | Código inválido |
| `code_revoked` | 200 | `{ "ok": false, "error": "code_revoked" }` | Código inválido ou expirado |
| `subscription_inactive` | 200 | idem | Academia indisponível no momento |
| `payment_inactive` | 200 | idem | Academia indisponível |
| `no_seats` | 200 | idem | Não há vagas; fale com a academia |
| `already_linked` | 200 | `{ "ok": true, "already_linked": true }` | Você já está vinculado |
| `rate_limited` | 429 | `{ "ok": false, "error": "rate_limited" }` | Aguarde e tente novamente |
| `error_internal` | 500 | rollback; código genérico | Erro temporário |

**Regra anti-enumeração:** `invalid_code`, `code_revoked` e `subscription_inactive` usam **mesma** cópia no preview público.

### 1.4 Auditoria (sem PII desnecessária)

Tabela proposta `join_code_events`:

| Coluna | Conteúdo |
|--------|----------|
| `id` | uuid |
| `company_id` | uuid |
| `actor_user_id` | uuid (quem resgatou ou owner na rotação) |
| `event` | `redeem_ok`, `redeem_fail`, `rotate`, `revoke`, `preview_rate_limit` |
| `error_code` | enum nullable |
| `code_version` | int (incrementa em rotate) |
| `created_at` | timestamptz |

**Proibido:** e-mail, código completo, IP bruto (opcional: `ip_hash` truncado).

---

## 2. Segurança do `join_code`

### 2.1 Geração — algoritmo (decisão fechada)

| Parâmetro | Valor |
|-----------|--------|
| Fonte aleatória | `gen_random_bytes(10)` (PostgreSQL pgcrypto) |
| Codificação | Base32 sem ambiguidade (`A-Z2-7`), uppercase |
| Comprimento útil | 16 caracteres (após encoding ~80 bits de entropia) |
| Prefixo opcional | `FC-` apenas UX; não reduzir entropia abaixo de 80 bits |
| Unicidade | `UNIQUE (upper(trim(join_code)))` + retry em colisão |
| Distinção `master_code` legado | `ACADEMIA-XXX` (~17 bits efetivos no sufixo) — **não** reutilizar formato |

Função SQL futura: `generate_company_join_code()` SECURITY DEFINER, só `service_role` + chamada interna de `rotate_*`.

### 2.2 Armazenamento e “hash”

| Opção | Decisão |
|-------|---------|
| Plaintext em `companies.join_code` com REVOKE SELECT para `authenticated`/`anon` | **Adotada** — lookup por igualdade necessário para código compartilhado |
| Hash SHA-256 só no DB | **Rejeitada** para coluna primária (complica rotação sem expor plaintext na rotação) |
| Pepper + hash em **logs** e auditoria | **Adotada** — logar `sha256(app_pepper || code)` se necessário forense |
| Criptografia em repouso (TDE Supabase) | **Assumida** (infra Supabase) |

Colunas adicionais:

- `join_code_version INT NOT NULL DEFAULT 1`
- `join_code_rotated_at TIMESTAMPTZ`
- `join_code_revoked_at TIMESTAMPTZ` (nullable; quando set, resgate falha)

### 2.3 Rate limit e anti-brute force

| Camada | Mecanismo |
|--------|-----------|
| RPC `preview_*` | Máx. **30** tentativas / 15 min por `auth.uid()`; se anônimo for proibido, N/A |
| RPC `redeem_*` | Máx. **10** / 15 min por `auth.uid()` |
| Por empresa-alvo | Após **50** falhas `invalid_code` / empresa / hora → alerta owner (assíncrono) |
| Implementação | Tabela `join_code_attempts(actor_id, company_id nullable, outcome, created_at)` + índice TTL; limpeza job |

**ACL:** REVOKE EXECUTE em `validate_master_code` para `anon` no Hosted (divergência conhecida).

### 2.4 Rotação e revogação

| Ação | Quem | Comportamento |
|------|------|----------------|
| Rotação | `owner_id` ou admin com policy | Novo `join_code`, `join_code_version++`, `join_code_rotated_at=now()`; código anterior deixa de resolver |
| Revogação temporária | owner ou inadimplência automática | `join_code_revoked_at=now()`; webhook reativa ao pagar |
| Recuperação pós-rotacao | Alunos já em `company_licenses` | **Não** precisam do novo código |

RPC: `rotate_company_join_code(p_company_id)` valida `auth.uid() = companies.owner_id` ou membership admin.

### 2.5 Exposição — logs, RPC, e-mail, frontend

| Canal | Regra |
|-------|--------|
| Logs Edge (`cakto-webhook`) | **Remover** log de `invite_code` / `master_code` completo; logar só `company_id`, `code_version` |
| E-mail pós-Cakto | Enviar `join_code` **uma vez** ao comprador; link para painel, **não** `?invite=` |
| `ActivationSuccessPage` | **Proibir** SELECT `join_code` / `master_code` via cliente; usar `get_owner_join_code` RPC |
| RPC preview/redeem response | **Nunca** ecoar código; no máximo `masked: "****-WXYZ"` no RPC owner |
| Frontend aluno | Campo input local; não persistir em localStorage |
| Metadados `payments` | Remover `master_code` de JSON metadata em novos registros (legado arquivado) |

### 2.6 Permissões (alvo)

| Objeto | anon | authenticated | service_role |
|--------|------|-----------------|--------------|
| `companies.join_code` SELECT direto | negado | negado | permitido |
| `preview_company_join_code` | **negado** | permitido | n/a |
| `redeem_company_join_code` | negado | permitido | n/a |
| `get_owner_join_code` | negado | owner/admin | n/a |
| `rotate_company_join_code` | negado | owner | permitido (suporte) |

---

## 3. Modelo de licenças e papéis

### 3.1 Definição — quem consome vaga (`max_licenses`)

| Papel | Onde se representa | Consome vaga? | Entrada típica |
|-------|-------------------|---------------|----------------|
| **Aluno** | `company_licenses` (`seat_role='student'`, `status=active`) | **Sim** | `redeem_company_join_code` |
| **Owner** | `companies.owner_id` | **Não** | Claim pós-signup / primeiro login / webhook |
| **Administrador** | `company_memberships.role='admin'` ou `users.gym_role='admin'` | **Não** | Promoção pelo owner; **não** via join code |
| **Professor** | `company_memberships.role='instructor'` | **Não** | Convite staff (RPC futura) |
| **Personal trainer** | `company_memberships.role='personal_trainer'` | **Não** | Fluxo PT separado |

**Decisão:** `get_active_licenses_count(company_id)` passa a contar apenas linhas com `seat_role = 'student'` e `status = 'active'` (migration adiciona coluna com default `'student'`).

### 3.2 `company_licenses` é suficiente?

| Necessidade | `company_licenses` sozinha | Complemento |
|-------------|---------------------------|-------------|
| Aluno + vaga | **Sim** | — |
| Owner sem vaga | **Não** (owner não deve ter linha de licença aluno) | `companies.owner_id` |
| Múltiplos admins/staff | **Não** | **`company_memberships`** (novo) |
| PT sem vaga | **Não** | `company_memberships` |
| Autorização app | Insuficiente usar só `users.academy_id` | RPC `get_platform_authorization_context` lê memberships + licenças |

Estrutura proposta `company_memberships`:

```text
company_id, user_id, role enum, status, consumes_seat boolean default false, created_at
UNIQUE (company_id, user_id)
```

**Fase 024.6:** criar tabela; backfill owner/admin a partir de `companies` + `users.gym_role`.

### 3.3 Autorização — proibição de campos singulares

| Uso | Decisão |
|-----|---------|
| Guard de feature academia | `EXISTS` licença ativa **OU** membership staff ativa para `company_id` |
| Limite IA academia | `academiaLimitsService` por `company_id` resolvido da membership, não `users.academy_id` |
| `users.gym_id` / `academy_id` | Cache opcional do “tenant primário” para UI; **deprecar** em guards até remoção |

---

## 4. Migração dos usuários de cupons

### 4.1 Cenários mapeados (repositório + Hosted parcial)

| Cenário | Evidência | Plano preservação |
|---------|-----------|-------------------|
| **C1** — `user_coupon_links` ativo + `plan_type` via `coupon_apply` | Tabela Hosted; 020b insert link | Snapshot `users.plan_type`, `subscription_status`; opcional linha `user_subscriptions` espelhando plano se ausente; **não** remover link até D+30 |
| **C2** — Cupom aplicado só em `users` (apply legado 012 sem link) | Divergência contadores C4.2 | Tratar como C1 pelo estado em `users`; auditoria `coupons.code` por join query **offline** (script service_role) |
| **C3** — Cupom com `cakto_customer_id` / limite contas | Colunas em `coupons` | Após cutover, limite vira assinatura Cakto/Stripe nativa; congelar `linked_accounts_count` |
| **C4** — Trial sem cupom (`LoginPage`) | Fluxo trial | **Inalterado** |
| **C5** — Stripe `user_subscriptions` | stripe-webhook | **Inalterado**; independente de cupom |
| **C6** — Academia via `master_code` + licença | RPC 011 | **Inalterado**; eventual migração para join_code visual apenas |
| **C7** — Academia via `invites` sem licença | `acceptInvite` | **Backfill** script: criar `company_licenses` se dentro de vagas; senão fila manual |
| **C8** — `promotional_codes` trial | `ActivationScreen` | **Preservar** domínio; não migrar para cupom |

### 4.2 O que preservar em qualquer cenário

| Atributo | Fonte de verdade pós-migração |
|----------|--------------------------------|
| Plano atual | `users.plan_type` + `user_subscriptions` (se existir) |
| Status acesso | `subscription_status`, `ai_subscription_status` |
| Vencimento | `user_subscriptions.current_period_end`, trial fields |
| Histórico pagamento | `payments`, `invoices`, `cakto_webhooks` — **somente leitura** |
| Benefício promocional ativo | `promotional_codes` / trial — separado |
| Usuário ativo sem assinatura convencional | trial/demo flags — manter até conversão orgânica |

### 4.3 Estratégia de transição (sem exclusão antecipada)

1. **T0 — Inventário Hosted:** contagens C1/C2 (SQL READ-ONLY §8).
2. **T1 — Dual-write desligado no signup:** novos usuários **não** chamam `validate_and_apply_coupon`.
3. **T2 — Snapshot:** export agregado user_id → plan_type, subscription_status, coupon_id (interno).
4. **T3 — Para cada usuário cupom ativo:** se `plan_type` não é `free` e assinatura válida, **nenhuma ação** até renovação; na renovação, fluxo checkout normal.
5. **T4 — Cupons com plano vitalício/manual:** migrar para flag `users.subscription_status='active'` + registro interno `legacy_entitlement` (tabela opcional) — **não** deletar cupom.
6. **T5 — D+30 após métricas zero:** desativar RPC cupom; **arquivar** tabelas (`coupons_archive`).
7. **Proibido nesta fase:** DROP, DELETE em massa, aplicar 020a/b/021.

---

## 5. Integração Cakto e Stripe

### 5.1 Cakto — fluxo pós-pagamento academia (alvo)

```mermaid
sequenceDiagram
  participant C as Cakto
  participant W as cakto-webhook
  participant DB as Postgres
  participant E as E-mail comprador

  C->>W: pagamento aprovado
  W->>DB: generate join_code + INSERT companies
  W->>DB: owner pendente (email comprador)
  W->>DB: payments / invoices (sem invite)
  Note over W,DB: NÃO INSERT invites
  W->>E: join_code + link painel owner
  E->>DB: primeiro login owner claim ownership
```

| Etapa | Atual (repo) | Alvo |
|-------|--------------|------|
| Provisionamento empresa | `companies` + `master_code` | + `join_code` gerado na mesma transação |
| Convite aluno | `invites` 6 chars + e-mail `?invite=` | **Eliminar** |
| Código ao proprietário | `master_code` no e-mail | **`join_code`** + instruções painel |
| Identificação owner | `owner_id` NULL até redeem_master | RPC `claim_company_owner` com e-mail Auth = `companies.email` |
| Rotação | inexistente | Owner no painel → `rotate_company_join_code` |
| Renovação | Atualiza `expires_at`, `payment_status` | Mantém join; se inadimplente → `join_code_revoked_at` automático via webhook |
| Cancelamento | `status` empresa | Bloqueia redeem; licenças existentes: política gradual (revoke ou grace) — **definir em 024.6** |
| Inadimplência | Parcial | Webhook set `payment_status='overdue'` + revoga join |

### 5.2 Stripe

- **Confirmado (repo):** `stripe-webhook` atua em assinaturas B2C (`user_subscriptions`, `plan_type`); **sem** `companies`.
- **Preservar** integralmente; remoção de cupom **não** altera Stripe.
- Checkout futuro B2C **sem** campo cupom app; desconto gateway permanece no Stripe/Cakto externo.

### 5.3 Garantias comerciais

| Garantia | Como |
|----------|------|
| Contratação academia | Webhook Cakto intacto |
| Faturamento | `payments`, `invoices`, webhooks idempotentes |
| Não criar convites individuais | Remoção blocos L434–466 e e-mail `inviteCode` em `cakto-webhook` (fase 024.6) |

---

## 6. Estratégia de testes (sem pressupor staging Supabase)

### 6.1 Princípios

- **Nenhum** teste destrutivo em produção.
- Ambiente primário: **Supabase local** (`supabase start`) ou Postgres Docker + migrations aplicadas em cópia.
- Scripts SQL em `BEGIN … ROLLBACK` para concorrência.
- Hosted produção: apenas queries READ-ONLY de sanity **antes** do flag de cutover.

### 6.2 Camadas

| Camada | O quê | Onde | Ferramentas |
|--------|-------|------|-------------|
| **Unitário** | Serviços TS (mapeamento erros, normalização código) | CI Node | Jest, mocks `getSupabaseClient` |
| **RPC / integração** | `redeem_company_join_code`, preview, rotate | DB local | SQL files + `psql`; opcional pgTAP |
| **Concorrência** | Dois `redeem` última vaga | DB local | Script estilo `coupon_023b3_concurrent_last_slot.ps1` adaptado |
| **E2E** | Signup aluno + join | `npm run dev` + Supabase local | Playwright/manual script |
| **Regressão comercial** | Webhook Cakto mock | Edge Functions local | payloads fixture |
| **Pré-prod** | Contagens cupom/licenças | Hosted READ-ONLY | Pacote 024.3 Apêndice A + §8 abaixo |

### 6.3 Testes de aceitação (herdam 024.5 §J + extensões)

- Idempotência: passo 11 antes de vagas (dois resgates simultâneos mesmo usuário → um sucesso, um `already_linked`).
- Rotação: código antigo falha; licenças permanecem.
- Owner tenta `redeem_company_join_code` → `invalid_role` ou redirect para claim (não consome vaga).
- PT via membership: não incrementa `get_active_licenses_count`.

---

## 7. Promoções locais vs cupom de assinatura

### 7.1 `promotionService.ts`

| Aspecto | Conclusão |
|---------|-----------|
| Armazenamento | `databaseService` / IndexedDB (`promotion_coupons` setting) |
| Consumidores | **Nenhuma** página importa além da auto-inicialização do módulo |
| Domínio | Desconto % / fixo em “compra” fictícia, fidelidade, cashback — **e-commerce local**, não Supabase |
| Impacto remoção cupom assinatura | **Nenhum** |
| Decisão | **Manter**; renomear documentação interna para “promoção loja”; **não** remover código nesta fase |

### 7.2 `promotionalCodeService.ts`

| Aspecto | Conclusão |
|---------|-----------|
| Tabela | `promotional_codes` (Supabase) — **pode não existir** em todos ambientes |
| UI | `ActivationScreen.tsx` |
| Tipos | `trial`, `discount`, `free` |
| Sobreposição com cupom | Semântica parecida para usuário; implementação **diferente** de `coupons` |
| Decisão | **Preservar**; não unificar com `join_code`; eventual UI deixar claro “código promocional Premium” vs “código da academia” |

### 7.3 Separação clara (referência produto)

| Tipo | Mecanismo | Eliminar na 024? |
|------|-----------|------------------|
| Cupom assinatura / acesso (`coupons`) | RPC Supabase | **Sim** (aposentar) |
| Código academia aluno (`join_code`) | RPC nova | **Implementar** |
| Desconto loja local | `promotionService` | **Não** |
| Promo trial Premium | `promotional_codes` | **Não** |
| Desconto gateway Cakto/Stripe | Externo | **Não** (fora do app) |

---

## 8. Compatibilidade Hosted × repositório

| Item | Repositório | Hosted (evidência usuário) | Ação antes 024.6 |
|------|-------------|----------------------------|------------------|
| Cupom CRUD cliente | 021 revoga | CRUD **true** (C4.2) | Assumir prod sem 021 |
| `validate_master_code` anon | Só `authenticated` | **anon** reportado | REVOKE em migration join |
| `companies` / `join_code` | Não existe ainda | **NV** | Apêndice A.1 |
| `generate_master_code` entropia baixa | Sim | NV | Não usar para join |
| `invites` pendentes | Ativo no código | NV | Contagem A.3 |
| `schema_migrations` | CLI | Ausente | Inventário manual |

**Lacunas SQL READ-ONLY adicionais (executor humano):**

```sql
-- L1 — Usuários com plano não-free sem user_subscriptions
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS users_paid_like
FROM public.users u
WHERE u.plan_type IS NOT NULL
  AND u.plan_type NOT IN ('free', 'trial');
ROLLBACK;
```

```sql
-- L2 — Cupom ainda vinculado
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(DISTINCT user_id) AS users_with_coupon_link
FROM public.user_coupon_links;
ROLLBACK;
```

```sql
-- L3 — Alunos em invites sem company_licenses (agregado; requer invites + companies)
BEGIN TRANSACTION READ ONLY;
SELECT COUNT(*) AS accepted_invites
FROM public.invites
WHERE status = 'accepted';
ROLLBACK;
```

---

## 9. Pendências, riscos e critérios para autorizar FASE 024.6

### 9.1 Pendências bloqueantes

| ID | Pendência | Responsável |
|----|-----------|-------------|
| P1 | Resultados Apêndice A (024.3) no Hosted | Humano |
| P2 | Lista exata `payment_status` válidos em `companies` no Hosted | Humano + SQL A.2 |
| P3 | Volume C1/C2 cupons (L1, L2) | Humano |
| P4 | Política cancelamento: o que fazer com licenças ativas | Produto |
| P5 | Multi-academia: permitir N licenças ativas em empresas distintas | Produto (**recomendado: sim**) |
| P6 | Claim owner formal (RPC) vs `redeem_master_code` admin | Arquitetura (**fechar:** claim separado) |

### 9.2 Riscos

| Risco | Severidade | Mitigação |
|-------|------------|-----------|
| Backfill invite sem vaga | Alta | Script com cap `max_licenses` |
| Usuários órfãos plano cupom | Alta | Snapshot T2 + legacy_entitlement |
| Enumeração join pré-fix | Média | Entropia 80 bits + rate limit |
| Divergência ACL Hosted | Alta | Migration privileges na mesma release join |
| `promotional_codes` inexistente | Baixa | Feature flag ActivationScreen |

### 9.3 Critérios de autorização **FASE 024.6** (implementação)

Todas as condições devem ser **sim**:

1. Apêndice A executado e anexado (existência `companies`, contagens licenças).
2. P1–P3 respondidas com dados agregados.
3. Decisões D1–D12 aceitas por produto/engenharia (este documento).
4. Plano de rollback documentado: feature flag join off; manter cupom read-only até T5.
5. Ambiente local validado: suite RPC + concorrência verde.
6. Nenhum caminho crítico depende só de `users.academy_id` (checklist guards).
7. Especificação webhook Cakto revisada (sem `invites`).
8. **Não** aplicar 020a/b/021 como pré-requisito do join (paralelo ou posterior ao cutover cupom).

### 9.4 Entregáveis esperados na 024.6 (referência — ainda não autorizada)

- Migration `join_code` + `company_memberships` + RPCs §1.
- Hardening ACL (`anon` em preview legado).
- App: signup + gestão academia.
- Webhook Cakto ajustado §5.
- Testes §6 no CI.

---

## 10. Registro formal da fase

| Item | Valor |
|------|--------|
| Arquivo criado | `docs/FASE_024_5_1_FECHAMENTO_ARQUITETURAL_JOIN_CODE.md` |
| Outros arquivos alterados | **Nenhum** |
| Hosted consultado pelo agente | **Não** |
| Implementação autorizada | **Não** |
| Próxima fase | **024.6** somente após critérios §9.3 |

---

**Fim do relatório FASE 024.5.1.**