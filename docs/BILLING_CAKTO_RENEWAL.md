# Renovação de assinaturas Cakto — pendências (Fase 1 / opção C)

## Idempotência (atualização 012)

- Eventos pagos **sem `transactionId` estável** no payload não concedem benefícios (resposta 200, auditoria `cakto_missing_transaction_id`).
- Recargas usam RPC `register_and_apply_cakto_recharge` (transação única + UNIQUE em `recharges.cakto_transaction_id`).
- Códigos B2B `personal_team_*` usam `issue_b2b_code` com `p_cakto_transaction_id` e índice único em `b2b_codes.cakto_transaction_id`.

## Estado atual

- **Fonte da verdade:** eventos de pagamento nos webhooks `cakto-webhook` e `stripe-webhook`.
- **Job `check-subscription-renewals`:** não estende mais períodos Cakto sem confirmação de pagamento.
- **Não há** no repositório integração verificada com endpoint público/documentado da Cakto para “consultar se a renovação mensal foi paga” antes do vencimento.

## O que o job faz após a opção C

1. Assinaturas **marcadas para cancelar** ao fim do período → `expired` + usuário em `free`.
2. Assinaturas **Cakto** com `current_period_end` no dia → **não renova automaticamente**; incrementa contador `skipped_pending_cakto_api` e registra log.
3. Assinaturas **sem** `payment_provider` confiável ou **Stripe** sem renovação via webhook → tratamento de expiração conforme lógica existente (não simula pagamento).

## Dependências externas

| Item | Status |
|------|--------|
| Webhook Cakto `payment.completed` / `subscription.payment_succeeded` | Implementado — deve atualizar `user_subscriptions` e `users` |
| API Cakto para polling de assinatura/recorrência | **Não integrada** — requer documentação oficial, credenciais (`CAKTO_API_KEY` no **servidor**, não no cliente) e escopo da conta |
| Cron diário no Supabase | Configurado em scripts SQL locais; deploy manual |

## Próximos passos (quando autorizado)

1. Confirmar com suporte/docs Cakto o endpoint de consulta de assinatura/transações recorrentes.
2. Implementar chamada **somente na Edge Function** (service_role / secret).
3. No job: se API confirmar pagamento → estender `current_period_end`; se não → grace period e depois `expired`.
4. Manter idempotência (mesmo `transaction_id` não renova duas vezes).

## Variáveis

- `RENEWAL_CHECK_TOKEN` — obrigatório para invocar o job.
- `CAKTO_WEBHOOK_SECRET` — webhook.
- `CAKTO_API_KEY` — **pendente** para renovação consultiva (não usar `VITE_*` no browser).
