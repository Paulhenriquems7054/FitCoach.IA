# Fase 018 — Relatório de remediação (local)

## A. Arquivos criados

- `supabase/migrations/016_usage_consumption_security.sql`
- `supabase/functions/_shared/secret_compare.ts`
- `utils/caktoWebhookSecret.ts`
- `services/__tests__/usageConsumptionSecurity.test.ts`
- `services/__tests__/applyPaidRechargeSecurity.test.ts`
- `services/__tests__/caktoWebhookSecret.test.ts`
- `docs/FASE_018_SEND_EMAIL.md`
- `docs/FASE_018_RPC_AUTH_MATRIX.md`
- `docs/FASE_018_REMEDIATION_REPORT.md` (este arquivo)

## B. Arquivos modificados

- `services/academiaLimitsService.ts` — `consumirUso` via `academy_consume_usage`
- `services/usageLimitService.ts` — voz/texto/reset via RPCs
- `services/voiceUsageService.ts` — delega a `consumeVoiceSeconds`
- `supabase/functions/cakto-webhook/index.ts` — segredo timing-safe, logs, persistência
- `supabase/functions/send-email/index.ts` — auth interna + CORS restrito
- `docs/MIGRATIONS_BILLING_ORDER.md` — entrada 016

## C. Problemas corrigidos (design local)

- **R2 academias:** UPDATE cliente em `uso_*` / `saldo_voz_extra` bloqueado; débito atômico `academy_consume_usage`
- **R2 B2C voz/texto:** UPDATE cliente em colunas 012 bloqueado; RPCs `consume_b2c_*` com `FOR UPDATE`
- **R1 send-email:** inventário sem consumidores TS; função endurecida; doc descontinuação
- **R5 Cakto:** comparação resistente a timing; payload reduzido em log DB; falha de insert bloqueia grant pago
- **R3 apply_paid_recharge:** testes de contrato + invariantes documentados

## D. Problemas que permaneceram

- `checkVoiceUsage` ainda **fail-open** em erros técnicos (comportamento legado documentado na 017)
- `verificar_limite_antes_uso` ainda aceita `p_user_id` arbitrário para `service_role` (jobs)
- Prova de RLS `recharges.payment_status` e trigger ativo no Hosted (**pendente homologação**)
- `tsc` global do repo ainda com dívida pré-existente fora do escopo 018

## E. Novas migrations e dependências

- **016** depende de **010–015** (trigger 012 recriado com colunas academia + `usage_consume`)
- Sem novas dependências npm

## F. Matriz RPC

Ver `docs/FASE_018_RPC_AUTH_MATRIX.md`.

## G. Testes executados (resultados reais)

| Comando | Resultado |
|---------|-----------|
| `npx jest` (9 suítes `services/__tests__/*` billing/academia/consumo) | **54/54 passed** |
| `npm run build` | **OK** (vite build ~1m20s) |
| `npx tsc --noEmit` | **Falhou** — dívida pré-existente (ex.: `geminiService.ts`, `ErrorBoundary`, `@capacitor/cli`, testes UI) |
| `npm test` (suíte completa incl. componentes UI) | **24 falhas** em testes React (`React.act`) — pré-existente, fora do escopo 018 |

## H. Riscos dependentes do Hosted

- APPLY de 016 e validação do trigger em produção
- GRANT EXECUTE das RPCs no projeto remoto
- RLS `recharges` impedindo UPDATE `payment_status` pelo cliente
- Config `verify_jwt` / secrets Edge Functions
- Índice UNIQUE em `cakto_webhooks.cakto_transaction_id` para idempotência completa

## I. Parecer técnico

**APROVADO COM RESSALVAS PARA AUDITORIA STAGING**

Razão: correções coerentes no repositório; segurança efetiva exige apply da 016 + testes RLS/RPC no banco real.

## J. Confirmações explícitas

- Nenhuma migration aplicada remotamente
- Nenhum SQL remoto executado
- Nenhum deploy realizado
- Nenhum secret alterado
- Nenhum commit ou push realizado nesta fase
