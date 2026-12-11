# Caminhos de ativação e billing (auditoria pós-012)

| Caminho | Onde | Concessão de benefício | Proteção |
|---------|------|------------------------|----------|
| Cakto webhook | `supabase/functions/cakto-webhook` | Planos, empresas, recargas, B2B team | `service_role`, RPCs 012, `transactionId` obrigatório para grant |
| Stripe webhook | `supabase/functions/stripe-webhook` | `user_subscriptions`, `users` | HMAC + idempotência |
| Master code | `redeem_master_code` RPC | Vínculo academia / plano | DEFINER + trigger trusted uid |
| B2B code | `activate_b2b_code` RPC | Plano aluno | DEFINER + lock |
| Recarga nova | `register_and_apply_cakto_recharge` | Boost/voice | service_role apenas |
| Recarga cliente | `apply_paid_recharge` | Só se linha `paid` webhook | Titularidade `user_id` |
| Trial | `start_user_trial` RPC | `user_subscriptions` trialing | authenticated, uma vez |
| Cupom | `validate_and_apply_coupon` | Plano em `users` | auth.uid = user_id + trigger |
| Cancelamento | `request_subscription_cancel` | flags cancelamento | titularidade |
| Checkout | `paymentService` / Stripe session | Redireciona; não ativa | Sem ativação local |
| `paymentService.processPaymentConfirmation` | — | **Descontinuado** | throw / browser guard |
| `recargaService.processarRecargaPaga` | browser | **Bloqueado** | `assertNoClientPaidActivation` + RPC só service_role |
| Academia legacy | `activationCodeService` | Vínculo via RPC | 013/014 resgate + `get_student_academy_access`; **015** sem SELECT direto em links |
| Promo | `promotionalCodeService` | trial via `start_user_trial` | trial RPC |
| Cupom frontend | `couponService` | RPC | 012 hardened |

Pré-requisito staging: tabela `academy_subscriptions` deve existir antes da 013 (criada pelo webhook Cakto). Quotas em `usageLimitService` / `voiceUsageService` são consumo, não ativação.
