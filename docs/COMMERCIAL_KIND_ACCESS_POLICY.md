# Política de acesso por modalidade comercial (MASTER-03.3)

Documento **local** — descreve o comportamento do código/migrations **055–058**. Não altera dados no Hosted.

## Campo `platform_commercial_kind`

Armazenado em `companies.address.platform_commercial_kind`, definido no provisionamento Master (027/029/058).

| Valor | Origem típica | PIX manual Master | Liberação explícita | `status` no provision (058) |
|-------|---------------|-------------------|----------------------|-----------------------------|
| `pending_payment` | Painel Master | Registro → **confirmar** → liberar | **Obrigatória** | `inactive` até `release_*` |
| `paid_confirmed` | Painel Master | Opcional / histórico | Não exigida pela política Master | `active` |
| `pilot` | Painel Master | Não exigido | Não exigida | `active` |
| `trial` | Painel Master | Não exigido | Não exigida | `active` (`trialing`) |
| `courtesy` | Painel Master | Não exigido | Não exigida | `active` |
| **NULL** | Pré-027, Cakto/Stripe, inserts legados | Não exigido pelo gate Master | Não exigida | Variável (geralmente `active`) |

## NULL — legado vs integrações

**Não** classificar automaticamente NULL como `pending_payment`.

Heurísticas **somente para UI/auditoria** (não para UPDATE em massa):

- **Provável Master antigo:** tem `master_code` + `join_code` + sem `cakto_transaction_id` + criado após deploy do Painel Master.
- **Provável Cakto/Stripe:** `cakto_transaction_id` / `cakto_checkout_id` preenchidos ou criação via webhook (service_role).
- **Indeterminado:** exige classificação administrativa manual no Painel (fase futura).

Enquanto `platform_commercial_kind` permanecer NULL, o gate `check_company_operational_access` (058/059) aplica regras **genéricas** (status, pagamento permitido, vigência, `subscription_id` se existir quando preenchido), **sem** exigir PIX confirmado nem liberação Master. A **059** não altera essa distinção comercial; apenas exige **vínculo** para consultar e **omite** metadados no JSON de resposta.

## Autoridade

| Camada | Função |
|--------|--------|
| PostgreSQL | `check_company_operational_access` (059: exige vínculo + retorno mínimo), `redeem_company_join_code`, RPCs Master 056/057 |
| App | `subscriptionValidationMiddleware` chama a RPC — **fail-closed** se RPC ausente, `forbidden` ou `allowed≠true` |

## Assinatura vinculada (`companies.subscription_id`)

Aplica-se **somente** quando a coluna está preenchida (ex.: alguns fluxos Cakto/Stripe/legado). Modalidades Master (`pending_payment`, `pilot`, etc.) em geral **não** usam `subscription_id`.

Quando preenchida, a RPC 059 exige:

- registro em `user_subscriptions` com `status = active`;
- `current_period_end` **não nulo** e no futuro;
- se `current_period_end IS NULL` → código `subscription_period_unknown` (**fail-closed**).

## Autorização da RPC check (059)

Quem pode consultar `check_company_operational_access(company_id)`:

| Perfil | Critério SQL |
|--------|----------------|
| Super Admin | `current_user_has_platform_role('platform_super_admin')` |
| Owner da academia | `companies.owner_id = auth.uid()` |
| Aluno | `company_licenses` ativa, `seat_role` student |
| Staff | `company_memberships` ativa, `role` em owner/admin/instructor/personal_trainer/trainer/receptionist/personal |

Sem vínculo: `forbidden` (mesmo código para empresa inexistente, exceto Super Admin que recebe `not_found`).

## Cakto / Stripe

Webhooks **não** são alterados por MASTER-03.x. Empresas criadas por webhook costumam ter `commercial_kind` NULL e `payment_status=paid`; não entram no fluxo PIX manual salvo reclassificação futura explícita.